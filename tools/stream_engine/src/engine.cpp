#include "engine.h"

#include "util.h"

#include <algorithm>
#include <cmath>
#include <cstdio>

#include <util/platform.h>

#ifdef _WIN32
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#else
#include <csignal>
#include <fcntl.h>
#include <sys/file.h>
#include <unistd.h>
#endif

using namespace std::chrono_literals;

// What a scene collection starts with, as in OBS.
static const char *FIRST_COLLECTION = "Untitled";
static const char *FIRST_SCENE = "Scene";

Data to_data(const json &j)
{
	return Data(obs_data_create_from_json((j.is_object() ? j : json::object()).dump(-1, ' ', false, json::error_handler_t::replace).c_str()));
}

json from_data(obs_data_t *d)
{
	const char *text = d ? obs_data_get_json(d) : nullptr;
	json j = json::parse(text ? text : "{}", nullptr, false);
	return j.is_object() ? j : json::object();
}

// ------------------------------------------------------------ the main thread

static std::mutex main_mutex;
static std::condition_variable main_wake;
static std::deque<std::function<void()>> main_queue;
static std::thread::id main_id;
static bool main_running = false;
#ifdef _WIN32
static HANDLE main_event;
#endif

static void wake_main()
{
#ifdef _WIN32
	SetEvent(main_event);
#endif
	main_wake.notify_all();
}

// OBS's library hands work for "the window" here.
void Engine::run_on_main(obs_task_t task, void *param, bool wait)
{
	if (std::this_thread::get_id() == main_id) {
		task(param);
		return;
	}
	std::mutex m;
	std::condition_variable cv;
	bool done = false;
	{
		std::lock_guard<std::mutex> l(main_mutex);
		if (!main_running && wait) // nobody will get to it any more
			return;
		main_queue.push_back([&, task, param, wait] {
			task(param);
			if (wait) {
				std::lock_guard<std::mutex> l2(m);
				done = true;
				cv.notify_all();
			}
		});
	}
	wake_main();
	if (wait) {
		std::unique_lock<std::mutex> l(m);
		cv.wait(l, [&] { return done; });
	}
}

static void run_main_queue()
{
	for (;;) {
		std::function<void()> f;
		{
			std::lock_guard<std::mutex> l(main_mutex);
			if (main_queue.empty())
				return;
			f = std::move(main_queue.front());
			main_queue.pop_front();
		}
		f();
	}
}

void Engine::run()
{
	while (!stopping) {
		run_main_queue();
#ifdef _WIN32
		MsgWaitForMultipleObjectsEx(1, &main_event, 500, QS_ALLINPUT, MWMO_INPUTAVAILABLE);
		MSG m;
		while (PeekMessageW(&m, nullptr, 0, 0, PM_REMOVE)) {
			if (m.message == WM_QUIT)
				stopping = true;
			TranslateMessage(&m);
			DispatchMessageW(&m);
		}
#else
		std::unique_lock<std::mutex> l(main_mutex);
		main_wake.wait_for(l, 500ms, [&] { return stopping || !main_queue.empty(); });
#endif
	}
}

void Engine::quit()
{
	stopping = true;
	wake_main();
}

// --------------------------------------------------------- starting and closing

Engine::Engine(Options o) : opt(std::move(o))
{
	main_id = std::this_thread::get_id();
	main_running = true;
#ifdef _WIN32
	main_event = CreateEventW(nullptr, FALSE, FALSE, nullptr);
#endif
}

#ifdef _WIN32
static const char *MODULE_BIN = "../../core/%s/%s.dll", *MODULE_DATA = "../../core/%s/data";
static const char *MODULES[] = {"image-source", "obs-ffmpeg", "obs-filters", "obs-nvenc", "obs-outputs", "obs-text", "obs-transitions",
				"obs-x264", "rtmp-services", "win-capture", "win-dshow", "win-wasapi", "obs-browser"};
static const char *NEEDED[] = {"window_capture", "browser_source", "dshow_input", "wasapi_input_capture", "ffmpeg_source"};
#else
static const char *MODULE_BIN = RELAY_OBS_ROOT "/lib/obs-modules/core/%s.so", *MODULE_DATA = RELAY_OBS_ROOT "/share/obs/obs-modules/core/%s";
static const char *MODULES[] = {"image-source", "obs-ffmpeg", "obs-filters", "obs-outputs", "obs-transitions", "obs-x264", "rtmp-services",
				"text-freetype2", "linux-capture", "linux-pulseaudio"};
static const char *NEEDED[] = {"image_source", "ffmpeg_source"};
#endif

static std::string filled(const char *pattern, const std::string &name)
{
	std::string s = pattern;
	for (size_t at; (at = s.find("%s")) != std::string::npos;)
		s.replace(at, 2, name);
	return s;
}

// Only the parts of OBS this engine uses. One that fails is only trouble when
// a source everybody needs is missing: a PC without an Nvidia card has no
// obs-nvenc, for example.
std::string Engine::load_modules()
{
	for (const char *name : MODULES) {
		obs_module_t *m = nullptr;
		std::string bin = filled(MODULE_BIN, name), dat = filled(MODULE_DATA, name);
		int code = obs_open_module(&m, bin.c_str(), dat.c_str());
		if (code != MODULE_SUCCESS || !obs_init_module(m))
			blog(LOG_WARNING, "[engine] %s did not load (%d)", name, code);
	}
	obs_post_load_modules();
	for (const char *id : NEEDED)
		if (!obs_source_get_display_name(id))
			return std::string("This copy of the engine is incomplete: it has no ") + id;
	return "";
}

std::string Engine::start(int &exit_code)
{
	exit_code = 2;
	if (os_mkdirs(opt.data.c_str()) == MKDIR_ERROR || os_mkdirs(scenes_folder().c_str()) == MKDIR_ERROR)
		return "Can't write to " + opt.data;
	// Two engines on the same scenes would overwrite each other's.
	std::string lock = opt.data + "/engine.lock";
#ifdef _WIN32
	wchar_t *wide = nullptr;
	os_utf8_to_wcs_ptr(lock.c_str(), 0, &wide);
	auto take = [&] {
		lock_file = CreateFileW(wide, GENERIC_WRITE, 0, nullptr, CREATE_ALWAYS, FILE_ATTRIBUTE_TEMPORARY | FILE_FLAG_DELETE_ON_CLOSE, nullptr);
		return lock_file != INVALID_HANDLE_VALUE;
	};
	if (opt.parent)
		parent_handle = (long long)(intptr_t)OpenProcess(SYNCHRONIZE, FALSE, (DWORD)opt.parent);
#else
	lock_fd = open(lock.c_str(), O_CREAT | O_RDWR | O_CLOEXEC, 0600);
	auto take = [&] { return lock_fd >= 0 && flock(lock_fd, LOCK_EX | LOCK_NB) == 0; };
#endif
	// One that is just closing has already taken its address file away.
	bool ours = take();
	for (int i = 0; i < 150 && !ours && !os_file_exists(opt.remote.c_str()); i++) {
		os_sleep_ms(100);
		ours = take();
	}
#ifdef _WIN32
	bfree(wide);
#endif
	if (!ours) {
		exit_code = 3;
		return "The streaming engine is already running";
	}
	os_unlink(opt.remote.c_str()); // a crash leaves the last one behind

	exit_code = 4;
	os_mkdirs((opt.data + "/plugins").c_str());
	if (!obs_startup("en-US", (opt.data + "/plugins").c_str(), nullptr))
		return "OBS's library did not start";
	obs_set_ui_task_handler(run_on_main);
	Data hidden = to_data({{"BrowserHWAccel", true}});
	obs_apply_private_data(hidden);
	load_profile();
	software = opt.software;
	if (!reset_video())
		return "The graphics card can't be used. Update its driver, or restart the PC";
	obs_audio_info2 sound = {};
	sound.samples_per_sec = 48000;
	sound.speakers = SPEAKERS_STEREO;
	if (!obs_reset_audio2(&sound))
		return "Windows' sound can't be used";

	exit_code = 5;
	std::string missing = load_modules();
	if (!missing.empty())
		return missing;
	blog(LOG_INFO, "[engine] encoder: %s", nvidia() ? "Nvidia" : "software (x264)");

	transition = Source(obs_source_create_private("fade_transition", "Fade", nullptr));
	find_collections();
	if (collections.empty())
		import_collections();
	std::string last = profile.value("Basic", json::object()).value("SceneCollection", "");
	open_collection(collections.count(last) ? last : collections.empty() ? FIRST_COLLECTION : collections.begin()->first);
	cpu = os_cpu_usage_info_start();

	exit_code = 6;
	std::string password = random_text(32);
	previews = std::make_unique<Previews>();
	server = std::make_unique<Server>([this](const std::shared_ptr<Link> &from, const std::string &n, const json &d) { return request(from, n, d); }, slow,
					  [this](const Link *link) { previews->stop(link); });
	int port = server->start(opt.port, password);
	if (!port)
		return "No free port for the engine's remote control";
	keeper = std::thread([this] { keep(); });
	meter_thread = std::thread([this] { meters(); });
	// The same file as OBS's own, written last: once it is there, the engine answers.
	json remote = {{"server_enabled", true}, {"server_port", port}, {"server_password", password}, {"auth_required", true}};
	std::string text = remote.dump(1);
	if (!os_quick_write_utf8_file_safe(opt.remote.c_str(), text.c_str(), text.size(), false, "tmp", nullptr))
		return "Can't write " + opt.remote;
	blog(LOG_INFO, "[engine] ready on 127.0.0.1:%d", port);
	exit_code = 0;
	return "";
}

Engine::~Engine()
{
	stopping = true;
	if (server) {
		server->send_event("ExitStarted", EVENT_GENERAL);
		server->stop();
		os_unlink(opt.remote.c_str());
		previews.reset();
	}
	news_wake.notify_all();
	if (keeper.joinable())
		keeper.join();
	if (meter_thread.joinable())
		meter_thread.join();
	{
		std::lock_guard<std::mutex> l(main_mutex);
		main_running = false;
	}
	run_main_queue();
	if (obs_initialized()) {
		if (!collection.empty()) {
			save_collection();
			for (obs_output_t *o : {(obs_output_t *)stream, (obs_output_t *)record, (obs_output_t *)replay})
				if (o && obs_output_active(o)) {
					obs_output_stop(o);
					// A recording needs a moment to write its end.
					for (int i = 0; i < 100 && obs_output_active(o); i++)
						os_sleep_ms(50);
				}
			drop_outputs();
			clear_scenes();
			obs_set_output_source(0, nullptr);
		}
		transition = Source();
		service = Service();
		kept = Data();
		if (cpu)
			os_cpu_usage_info_destroy(cpu);
		blog(LOG_INFO, "[engine] everything is saved, closing OBS's library");
#ifdef _WIN32
		// Nothing is left to lose by now, and a plugin may take its time: window
		// capture first waits for what it measures at each start.
		std::thread([] {
			os_sleep_ms(5000);
			TerminateProcess(GetCurrentProcess(), 0);
		}).detach();
#endif
		obs_shutdown();
	}
#ifdef _WIN32
	if (lock_file && lock_file != INVALID_HANDLE_VALUE)
		CloseHandle(lock_file);
#else
	if (lock_fd >= 0)
		close(lock_fd);
#endif
}

bool Engine::parent_gone()
{
	if (!opt.parent)
		return false;
#ifdef _WIN32
	return !parent_handle || WaitForSingleObject((HANDLE)(intptr_t)parent_handle, 0) == WAIT_OBJECT_0;
#else
	return kill((pid_t)opt.parent, 0) != 0;
#endif
}

// ----------------------------------------------------------- settings and video

void Engine::load_profile()
{
	char *text = os_quick_read_utf8_file((opt.data + "/profile.json").c_str());
	json j = json::parse(text ? text : "{}", nullptr, false);
	bfree(text);
	if (j.is_object())
		profile = j;
	for (auto &[k, v] : profile.items())
		if (!v.is_object())
			v = json::object();
	auto number = [&](const char *name, uint32_t &v, int64_t low, int64_t high) {
		int64_t n = profile_int("Video", name, v);
		if (n >= low && n <= high)
			v = (uint32_t)n;
	};
	number("BaseCX", width, 32, 8192);
	number("BaseCY", height, 32, 8192);
	number("OutputCX", out_width, 32, 8192);
	number("OutputCY", out_height, 32, 8192);
	number("FPSNum", fps_num, 1, 240000);
	number("FPSDen", fps_den, 1, 1001);
}

void Engine::save_profile()
{
	std::string text = profile.dump(1, '\t', false, json::error_handler_t::replace);
	if (!os_quick_write_utf8_file_safe((opt.data + "/profile.json").c_str(), text.c_str(), text.size(), false, "tmp", "bak"))
		blog(LOG_WARNING, "[engine] can't save the settings");
}

int64_t Engine::profile_int(const char *category, const char *name, int64_t otherwise)
{
	auto c = profile.find(category);
	if (c == profile.end() || !c->contains(name))
		return otherwise;
	const json &v = (*c)[name];
	if (v.is_number())
		return v.get<int64_t>();
	if (!v.is_string())
		return otherwise;
	char *end = nullptr;
	std::string s = v;
	long long n = strtoll(s.c_str(), &end, 10);
	return end != s.c_str() ? n : otherwise;
}

bool Engine::reset_video()
{
	obs_video_info v = {};
#ifdef _WIN32
	v.graphics_module = "libobs-d3d11";
#else
	v.graphics_module = RELAY_OBS_ROOT "/lib/libobs-opengl.so";
#endif
	v.fps_num = fps_num;
	v.fps_den = fps_den;
	v.base_width = width;
	v.base_height = height;
	v.output_width = out_width;
	v.output_height = out_height;
	v.output_format = VIDEO_FORMAT_NV12;
	v.colorspace = VIDEO_CS_709;
	v.range = VIDEO_RANGE_PARTIAL;
	v.gpu_conversion = true;
	v.scale_type = OBS_SCALE_BICUBIC;
	int code = obs_reset_video(&v);
	if (code != OBS_VIDEO_SUCCESS)
		blog(LOG_ERROR, "[engine] video did not start (%d)", code);
	return code == OBS_VIDEO_SUCCESS;
}

// ------------------------------------------------------------- the scenes' files

void Engine::find_collections()
{
	os_glob_t *found = nullptr;
	if (os_glob((scenes_folder() + "/*.json").c_str(), 0, &found) != 0)
		return;
	for (size_t i = 0; i < found->gl_pathc; i++) {
		Data d(obs_data_create_from_json_file_safe(found->gl_pathv[i].path, "bak"));
		std::string name = d ? obs_data_get_string(d, "name") : "";
		if (!name.empty() && !collections.count(name))
			collections[name] = found->gl_pathv[i].path;
	}
	os_globfree(found);
}

std::string Engine::new_file_name(const std::string &name)
{
	std::string base;
	for (char c : name)
		base += isalnum((unsigned char)c) ? c : '_';
	base = scenes_folder() + "/" + base.substr(0, 80);
	std::string path = base + ".json";
	for (int i = 2; os_file_exists(path.c_str()); i++)
		path = base + std::to_string(i) + ".json";
	return path;
}

// The scenes someone already set up in OBS Studio come along, as copies.
// OBS's own files are only read.
void Engine::import_collections()
{
	if (opt.import.empty())
		return;
	os_glob_t *found = nullptr;
	if (os_glob((opt.import + "/*.json").c_str(), 0, &found) != 0)
		return;
	for (size_t i = 0; i < found->gl_pathc; i++) {
		Data d(obs_data_create_from_json_file(found->gl_pathv[i].path));
		std::string name = d ? obs_data_get_string(d, "name") : "";
		if (name.empty() || collections.count(name))
			continue;
		std::string path = new_file_name(name);
		if (obs_data_save_json_safe(d, path.c_str(), "tmp", nullptr)) {
			collections[name] = path;
			blog(LOG_INFO, "[engine] copied the scenes \"%s\" from OBS Studio", name.c_str());
		}
	}
	os_globfree(found);
}

void Engine::clear_scenes()
{
	// Held until all are removed: OBS walks its own list, which must not lose
	// the source it is at.
	std::vector<Source> all;
	auto hold = [](void *param, obs_source_t *s) {
		((std::vector<Source> *)param)->push_back(Source(obs_source_get_ref(s)));
		return true;
	};
	obs_enum_scenes(hold, &all);
	obs_enum_sources(hold, &all);
	obs_transition_clear(transition);
	program = Source();
	scenes.clear();
	for (auto &s : all)
		obs_source_remove(s);
	// Sources go in the background, once the frame being drawn lets go of them.
	// Until then they keep their names, and maybe a webcam the next scenes want.
	std::vector<Weak> going;
	for (auto &s : all)
		going.push_back(Weak(obs_source_get_weak_source(s)));
	all.clear();
	auto start = Clock::now();
	for (auto &w : going)
		while (!obs_weak_source_expired(w) && Clock::now() - start < 3s)
			os_sleep_ms(2);
	while (obs_wait_for_destroy_queue())
		;
	for (auto &w : going)
		if (Source s = Source(obs_weak_source_get_source(w)))
			blog(LOG_WARNING, "[engine] \"%s\" is still in use", obs_source_get_name(s));
}

void Engine::open_collection(const std::string &name)
{
	switching = true;
	std::unique_lock<std::shared_mutex> alone(scenes_alive);
	if (!collection.empty()) {
		save_collection();
		clear_scenes();
	}
	Data d;
	auto file = collections.find(name);
	if (file != collections.end())
		d = Data(obs_data_create_from_json_file_safe(file->second.c_str(), "bak"));
	else
		collections[name] = new_file_name(name);
	if (!d)
		d = Data(obs_data_create());
	collection = name;

	DataArray sources(obs_data_get_array(d, "sources")), groups(obs_data_get_array(d, "groups"));
	if (!sources)
		sources = DataArray(obs_data_array_create());
	if (groups)
		obs_data_array_push_back_array(sources, groups);
	auto loaded = [](void *param, obs_source_t *s) {
		if (obs_scene_from_source(s))
			((Engine *)param)->scenes.push_back(Source(obs_source_get_ref(s)));
	};
	obs_load_sources(sources, loaded, this);

	DataArray order(obs_data_get_array(d, "scene_order"));
	std::map<std::string, size_t> place;
	for (size_t i = 0; order && i < obs_data_array_count(order); i++) {
		Data o(obs_data_array_item(order, i));
		place[obs_data_get_string(o, "name")] = i;
	}
	std::stable_sort(scenes.begin(), scenes.end(), [&](const Source &a, const Source &b) {
		auto at = [&](obs_source_t *s) {
			auto p = place.find(obs_source_get_name(s));
			return p == place.end() ? place.size() : p->second;
		};
		return at(a) < at(b);
	});
	if (scenes.empty()) {
		obs_scene_t *s = obs_scene_create(FIRST_SCENE);
		scenes.push_back(Source(obs_scene_get_source(s))); // takes over its reference
	}
	transition_ms = (int)obs_data_get_int(d, "transition_duration");
	if (transition_ms <= 0 || transition_ms > 20000)
		transition_ms = 300;
	if (std::string(obs_data_get_string(d, "current_transition")) == "Cut")
		transition_ms = 0;

	std::string now = obs_data_get_string(d, "current_program_scene");
	if (now.empty())
		now = obs_data_get_string(d, "current_scene");
	size_t at = 0;
	for (size_t i = 0; i < scenes.size(); i++)
		if (now == obs_source_get_name(scenes[i]))
			at = i;
	program = Source(obs_source_get_ref(scenes[at]));
	obs_transition_set(transition, program);
	obs_set_output_source(0, transition);

	for (const char *k : {"sources", "groups", "scene_order"})
		obs_data_erase(d, k);
	kept = std::move(d);
	profile["Basic"]["SceneCollection"] = name;
	save_profile();
	save_collection();
	blog(LOG_INFO, "[engine] scenes \"%s\": %d", name.c_str(), (int)scenes.size());
	switching = false;
}

// The same layout as OBS Studio's files, so either can open the other's.
void Engine::save_collection()
{
	dirty = false;
	auto plain = [](void *, obs_source_t *s) { return !obs_source_is_group(s) && !obs_scene_from_source(s) && !obs_source_removed(s); };
	DataArray sources(obs_save_sources_filtered(plain, nullptr)), groups(obs_data_array_create()), order(obs_data_array_create());
	struct Lists {
		obs_data_array_t *sources, *groups;
	} lists = {sources, groups};
	auto add = [](void *param, obs_source_t *s) {
		auto l = (Lists *)param;
		if (obs_source_removed(s))
			return true;
		Data d(obs_save_source(s));
		obs_data_array_push_back(obs_source_is_group(s) ? l->groups : l->sources, d);
		return true;
	};
	obs_enum_scenes(add, &lists);
	for (auto &s : scenes) {
		Data o(obs_data_create());
		obs_data_set_string(o, "name", obs_source_get_name(s));
		obs_data_array_push_back(order, o);
	}
	Data d(obs_data_create()), size(obs_data_create());
	if (kept)
		obs_data_apply(d, kept);
	obs_data_set_string(d, "name", collection.c_str());
	obs_data_set_array(d, "sources", sources);
	obs_data_set_array(d, "groups", groups);
	obs_data_set_array(d, "scene_order", order);
	obs_data_set_string(d, "current_scene", obs_source_get_name(program));
	obs_data_set_string(d, "current_program_scene", obs_source_get_name(program));
	obs_data_set_int(size, "x", width);
	obs_data_set_int(size, "y", height);
	obs_data_set_obj(d, "resolution", size);
	obs_data_set_int(d, "version", 2);
	if (!obs_data_save_json_safe(d, collections[collection].c_str(), "tmp", "bak"))
		blog(LOG_WARNING, "[engine] can't save the scenes");
}

// The scenes are saved a moment after a change.
void Engine::changed()
{
	std::lock_guard<std::mutex> l(news_mutex);
	if (!dirty)
		save_at = Clock::now() + 2s;
	dirty = true;
}

void Engine::show(obs_source_t *s)
{
	if (s == program)
		return;
	// A fade that can't start must not keep Hide Screen from hiding.
	if (!transition_ms || !obs_transition_start(transition, OBS_TRANSITION_MODE_AUTO, transition_ms, s))
		obs_transition_set(transition, s);
	program = Source(obs_source_get_ref(s));
	changed();
	server->send_event("CurrentProgramSceneChanged", EVENT_SCENES, {{"sceneName", obs_source_get_name(s)}, {"sceneUuid", obs_source_get_uuid(s)}});
}

void Engine::remove_scene_ref(obs_source_t *s)
{
	scenes.erase(std::remove_if(scenes.begin(), scenes.end(), [&](const Source &x) { return x.p == s; }), scenes.end());
}

// ------------------------------------------------------------- the keeper thread

void Engine::later(std::function<void()> f)
{
	std::lock_guard<std::mutex> l(news_mutex);
	news.push_back(std::move(f));
	news_wake.notify_all();
}

void Engine::keep()
{
	auto alone_since = Clock::now();
	while (!stopping) {
		std::deque<std::function<void()>> todo;
		{
			std::unique_lock<std::mutex> l(news_mutex);
			news_wake.wait_for(l, 250ms, [&] { return stopping || !news.empty(); });
			todo.swap(news);
		}
		std::lock_guard<std::recursive_mutex> l(state);
		for (auto &f : todo)
			f();
		tick_stream();
		bool due;
		{
			std::lock_guard<std::mutex> l2(news_mutex);
			due = dirty && Clock::now() >= save_at;
		}
		if (due)
			save_collection();
		if (live || recording || server->clients() || !parent_gone())
			alone_since = Clock::now();
		else if (Clock::now() - alone_since > 10s) {
			blog(LOG_INFO, "[engine] the app is gone, closing");
			quit();
		}
	}
}

// ------------------------------------------------------------------ sound levels

struct Engine::Meter {
	obs_volmeter_t *meter = obs_volmeter_create(OBS_FADER_LOG);
	std::mutex mutex;
	Weak source;
	float average[MAX_AUDIO_CHANNELS] = {}, peak[MAX_AUDIO_CHANNELS] = {}, raw[MAX_AUDIO_CHANNELS] = {};
	Clock::time_point at;

	explicit Meter(obs_source_t *s) : source(obs_source_get_weak_source(s))
	{
		obs_volmeter_add_callback(meter, heard, this);
		obs_volmeter_attach_source(meter, s);
	}
	~Meter()
	{
		obs_volmeter_remove_callback(meter, heard, this);
		obs_volmeter_destroy(meter);
	}
	static float share(float db) { return std::isfinite(db) ? std::pow(10.f, db / 20.f) : 0.f; }
	static void heard(void *param, const float average[MAX_AUDIO_CHANNELS], const float peak[MAX_AUDIO_CHANNELS], const float raw[MAX_AUDIO_CHANNELS])
	{
		auto m = (Meter *)param;
		std::lock_guard<std::mutex> l(m->mutex);
		for (int i = 0; i < MAX_AUDIO_CHANNELS; i++)
			m->average[i] = share(average[i]), m->peak[i] = share(peak[i]), m->raw[i] = share(raw[i]);
		m->at = Clock::now();
	}
	json levels()
	{
		json out = json::array();
		std::lock_guard<std::mutex> l(mutex);
		bool fresh = Clock::now() - at < 300ms;
		for (int i = 0, n = std::max(1, obs_volmeter_get_nr_channels(meter)); i < n && i < MAX_AUDIO_CHANNELS; i++)
			out.push_back(fresh ? json{average[i], peak[i], raw[i]} : json{0, 0, 0});
		return out;
	}
};

// Sends the level of every sound source on air, 20 times a second, while a
// program listens.
void Engine::meters()
{
	while (!stopping) {
		std::this_thread::sleep_for(50ms);
		if (!server->wanted(EVENT_METERS)) {
			meter_list.clear();
			continue;
		}
		if (switching)
			continue;
		std::shared_lock<std::shared_mutex> alive(scenes_alive);
		for (auto i = meter_list.begin(); i != meter_list.end();)
			i = obs_weak_source_expired(i->second->source) ? meter_list.erase(i) : std::next(i);
		std::vector<Source> on;
		auto add = [](void *param, obs_source_t *s) {
			if (obs_source_active(s) && (obs_source_get_output_flags(s) & OBS_SOURCE_AUDIO))
				if (obs_source_t *held = obs_source_get_ref(s))
					((std::vector<Source> *)param)->push_back(Source(held));
			return true;
		};
		obs_enum_sources(add, &on);
		json rows = json::array();
		for (auto &s : on) {
			auto &m = meter_list[obs_source_get_uuid(s)];
			if (!m)
				m = std::make_unique<Meter>(s);
			rows.push_back({{"inputName", obs_source_get_name(s)}, {"inputUuid", obs_source_get_uuid(s)}, {"inputLevelsMul", m->levels()}});
		}
		server->send_event("InputVolumeMeters", EVENT_METERS, {{"inputs", rows}});
	}
	meter_list.clear();
}
