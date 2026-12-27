#pragma once
// The engine itself: OBS's library with scenes, sound, streaming and recording,
// and no window of its own.
#include <atomic>
#include <chrono>
#include <condition_variable>
#include <deque>
#include <functional>
#include <map>
#include <memory>
#include <mutex>
#include <shared_mutex>
#include <string>
#include <thread>
#include <vector>

#include <obs.h>
#include <util/platform.h>

#include "preview.h"
#include "server.h"

struct Options {
	std::string data;       // scenes, settings, browser cache, log
	std::string recordings; // where recordings and clips go
	std::string remote;     // the file that says how to reach the engine
	std::string import;     // OBS Studio's scene collections, copied on the first start
	int port = 4466;
	long parent = 0; // close with this program, unless live or recording
	bool software = false; // never use the graphics card's encoder
	bool verbose = false;
};

// Frees OBS's objects when they go out of use.
template<typename T, void (*Release)(T *)> struct Ref {
	T *p = nullptr;
	Ref() = default;
	Ref(T *p) : p(p) {}
	Ref(Ref &&o) noexcept : p(o.p) { o.p = nullptr; }
	Ref &operator=(Ref &&o) noexcept
	{
		std::swap(p, o.p);
		return *this;
	}
	Ref(const Ref &) = delete;
	~Ref()
	{
		if (p)
			Release(p);
	}
	operator T *() const { return p; }
};
using Data = Ref<obs_data_t, obs_data_release>;
using DataArray = Ref<obs_data_array_t, obs_data_array_release>;
using Source = Ref<obs_source_t, obs_source_release>;
using Weak = Ref<obs_weak_source_t, obs_weak_source_release>;
using Encoder = Ref<obs_encoder_t, obs_encoder_release>;
using Output = Ref<obs_output_t, obs_output_release>;
using Service = Ref<obs_service_t, obs_service_release>;

Data to_data(const json &j);
json from_data(obs_data_t *d);

class Engine {
public:
	explicit Engine(Options o);
	~Engine();

	// Starts everything. Returns what went wrong, "" for nothing.
	std::string start(int &exit_code);
	// Runs until Shutdown. On the main thread, as Windows sends messages there.
	void run();
	void quit();

	Result request(const std::shared_ptr<Link> &from, const std::string &name, const json &data);
	static bool slow(const std::string &name);

	static void run_on_main(obs_task_t task, void *param, bool wait);

private:
	using Clock = std::chrono::steady_clock;
	struct Meter;
	struct Handler {
		Result (Engine::*run)(const json &);
		bool alone; // may run beside other requests, without the state lock
	};
	static const std::map<std::string, Handler> &handlers();

	// ---- engine.cpp
	std::string load_modules();
	bool reset_video();
	void load_profile();
	void save_profile();
	void keep(); // the keeper thread: output news, saving, reconnecting
	void later(std::function<void()> f);
	void changed();
	void meters();
	bool parent_gone();

	// ---- scenes
	std::string scenes_folder() const { return opt.data + "/scenes"; }
	void find_collections();
	std::string new_file_name(const std::string &name);
	void import_collections();
	void clear_scenes();
	void open_collection(const std::string &name); // makes it when it is new
	void save_collection();
	void show(obs_source_t *scene);
	void scene_list_changed();
	json scene_list();
	Source scene(const json &d);
	Source source(const json &d, const char *name, const char *uuid);
	Source input(const json &d) { return source(d, "inputName", "inputUuid"); }
	void remove_scene_ref(obs_source_t *s);

	// ---- outputs.cpp
	void make_stream();
	void make_recording();
	void drop_outputs();
	bool busy() const { return live || recording || replaying; }
	Encoder make_video_encoder(const char *name, bool recording_quality);
	bool nvidia() const;
	void apply_stream_settings();
	Result start_stream();
	bool begin_stream();
	void stop_stream();
	void on_stream(const std::string &what, int code, const std::string &error);
	void on_file(bool clip, const std::string &what, int code, const std::string &error);
	void tick_stream();
	void stream_state(const char *state);
	void record_state(const char *state);
	Result start_record();
	Result stop_record();
	std::string recordings();
	int64_t profile_int(const char *category, const char *name, int64_t otherwise);
	static void on_signal(void *param, calldata_t *data);
	struct Hook {
		Engine *engine;
		std::string output, what;
	};
	void hook(obs_output_t *o, const char *output, std::initializer_list<const char *> signals);

	// ---- requests.cpp
#define REQUEST(name) Result name(const json &d);
#include "requests.inc"
#undef REQUEST

	Options opt;
	std::unique_ptr<Previews> previews; // outlives the server, whose links use it
	std::unique_ptr<Server> server;
	static thread_local std::shared_ptr<Link> asking; // who sent the request at hand
	std::atomic<bool> stopping{false};

	// state guards everything below. A request holds it while it works, except
	// the slow ones, which only hold scenes_alive so that nobody closes the
	// scene collection under them.
	std::recursive_mutex state;
	std::shared_mutex scenes_alive;
	std::atomic<bool> switching{false};

	json profile = json::object(); // {category: {name: value}}, as OBS has it
	uint32_t width = 1920, height = 1080, out_width = 1920, out_height = 1080, fps_num = 60, fps_den = 1;

	std::map<std::string, std::string> collections; // name: file
	std::string collection;
	Data kept; // what the open collection's file holds besides scenes
	std::vector<Source> scenes; // in the order they were made
	Source program, transition;
	int transition_ms = 300;
	std::atomic<bool> dirty{false};
	Clock::time_point save_at;

	std::string service_type = "rtmp_common";
	json service_settings = json::object(); // with the stream key: memory only
	Service service;
	Encoder stream_video, stream_audio, record_video, record_audio;
	Output stream, record, replay;
	std::vector<std::unique_ptr<Hook>> hooks;
	bool software = false; // the graphics card's encoder failed
	bool live = false, want_live = false, retrying = false, reconnecting = false;
	bool recording = false, record_stopping = false, replaying = false;
	std::string stream_error, record_path;
	Clock::time_point live_since, up_since, outage_since, retry_at, stop_by, record_since;
	std::chrono::milliseconds up_time{0}; // how long this stream has been connected
	int reconnects = 0;

	std::mutex news_mutex;
	std::condition_variable news_wake;
	std::deque<std::function<void()>> news;
	std::thread keeper, meter_thread;
	std::map<std::string, std::unique_ptr<Meter>> meter_list;
	long long parent_handle = 0;
	void *lock_file = nullptr;
	int lock_fd = -1;
	os_cpu_usage_info_t *cpu = nullptr;
};
