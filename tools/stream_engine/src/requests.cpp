// What a program can ask of the engine. Names, fields and answers are those of
// obs-websocket 5; the README lists what is added.
#include "engine.h"

#include "util.h"

#include <algorithm>
#include <cmath>

#include <graphics/graphics.h>
#include <graphics/vec4.h>
#include <util/platform.h>

#define STB_IMAGE_WRITE_IMPLEMENTATION
#define STB_IMAGE_WRITE_STATIC
#define STBI_WRITE_NO_STDIO
#include <stb_image_write.h>

static const char *ENGINE_VERSION = "0.1.3";

static Result missing(const std::string &what) { return {NOT_FOUND, "No " + what + " was found by that name", {}}; }

const std::map<std::string, Engine::Handler> &Engine::handlers()
{
	static const std::map<std::string, Handler> all = {
#define REQUEST(name) {#name, {&Engine::name, slow(#name)}},
#include "requests.inc"
#undef REQUEST
	};
	return all;
}

bool Engine::slow(const std::string &name) { return name == "GetInputPropertiesListPropertyItems" || name == "GetSourceScreenshot"; }

thread_local std::shared_ptr<Link> Engine::asking;

Result Engine::request(const std::shared_ptr<Link> &from, const std::string &name, const json &data)
{
	auto h = handlers().find(name);
	if (h == handlers().end())
		return {UNKNOWN_REQUEST, "This engine does not know " + name, {}};
	if (switching || stopping)
		return {NOT_READY, "The engine is changing its scenes", {}};
	if (h->second.alone) {
		std::shared_lock<std::shared_mutex> alive(scenes_alive, std::try_to_lock);
		if (!alive || switching)
			return {NOT_READY, "The engine is changing its scenes", {}};
		return (this->*h->second.run)(data);
	}
	std::lock_guard<std::recursive_mutex> l(state);
	asking = from;
	Result r = (this->*h->second.run)(data);
	asking.reset();
	return r;
}

// --------------------------------------------------------------- finding things

Source Engine::source(const json &d, const char *name, const char *uuid)
{
	if (d.contains(uuid) && d[uuid].is_string())
		return Source(obs_get_source_by_uuid(d[uuid].get<std::string>().c_str()));
	return Source(obs_get_source_by_name(d.at(name).get<std::string>().c_str()));
}

Source Engine::scene(const json &d)
{
	Source s = source(d, "sceneName", "sceneUuid");
	return s && obs_source_get_type(s) == OBS_SOURCE_TYPE_SCENE ? std::move(s) : Source();
}

static bool is_input(obs_source_t *s) { return s && obs_source_get_type(s) == OBS_SOURCE_TYPE_INPUT; }
static bool has_sound(obs_source_t *s) { return is_input(s) && (obs_source_get_output_flags(s) & OBS_SOURCE_AUDIO); }

static obs_sceneitem_t *item_in(obs_source_t *scene, const json &d)
{
	return scene ? obs_scene_find_sceneitem_by_id(obs_scene_from_source(scene) ? obs_scene_from_source(scene) : obs_group_from_source(scene),
						      d.at("sceneItemId").get<int64_t>())
		     : nullptr;
}

// ---------------------------------------------------------------- the engine

Result Engine::GetVersion(const json &)
{
	json names = json::array();
	for (auto &h : handlers())
		names.push_back(h.first);
	return {OK_, "", {{"obsVersion", obs_get_version_string()}, {"obsWebSocketVersion", "5.6.0"}, {"rpcVersion", 1}, {"availableRequests", names},
			  {"supportedImageFormats", {"jpg", "jpeg", "png"}}, {"platform", "windows"}, {"platformDescription", "The Relay streaming engine"},
			  {"relayEngine", true}, {"relayEngineVersion", ENGINE_VERSION}}};
}

Result Engine::GetStats(const json &)
{
	video_t *v = obs_get_video();
	return {OK_, "", {{"cpuUsage", cpu ? os_cpu_usage_info_query(cpu) : 0.0}, {"memoryUsage", os_get_proc_resident_size() / 1048576.0},
			  {"availableDiskSpace", os_get_free_disk_space(recordings().c_str()) / 1048576.0}, {"activeFps", obs_get_active_fps()},
			  {"averageFrameRenderTime", obs_get_average_frame_time_ns() / 1e6}, {"renderSkippedFrames", obs_get_lagged_frames()},
			  {"renderTotalFrames", obs_get_total_frames()}, {"outputSkippedFrames", video_output_get_skipped_frames(v)},
			  {"outputTotalFrames", video_output_get_total_frames(v)}}};
}

// Programs leave each other word with it: the app and the game share the casters'
// names. As in OBS, the one that sends it hears it too.
Result Engine::BroadcastCustomEvent(const json &d)
{
	const json &data = d.at("eventData");
	if (!data.is_object())
		return {401, "The field `eventData` must be an object", {}};
	server->send_event("CustomEvent", EVENT_GENERAL, data);
	return {};
}

Result Engine::Shutdown(const json &)
{
	if (want_live || live || recording)
		return {OUTPUT_RUNNING, live || want_live ? "The stream is live. End it first" : "A recording is running. Stop it first", {}};
	// A moment later, so that this answer still gets out.
	std::thread([this] {
		os_sleep_ms(200);
		quit();
	}).detach();
	return {};
}

Result Engine::GetVideoSettings(const json &)
{
	return {OK_, "", {{"baseWidth", width}, {"baseHeight", height}, {"outputWidth", out_width}, {"outputHeight", out_height}, {"fpsNumerator", fps_num}, {"fpsDenominator", fps_den}}};
}

Result Engine::SetVideoSettings(const json &d)
{
	if (busy() || want_live)
		return {OUTPUT_RUNNING, "End the stream, the recording and clips first", {}};
	uint32_t *values[] = {&width, &height, &out_width, &out_height, &fps_num, &fps_den}, old[6];
	const char *names[] = {"baseWidth", "baseHeight", "outputWidth", "outputHeight", "fpsNumerator", "fpsDenominator"};
	const char *saved[] = {"BaseCX", "BaseCY", "OutputCX", "OutputCY", "FPSNum", "FPSDen"};
	json wanted = json::object();
	for (int i = 0; i < 6; i++) {
		old[i] = *values[i];
		if (!d.contains(names[i]))
			continue;
		int64_t v = d[names[i]];
		if (v < (i < 4 ? 32 : 1) || v > (i < 4 ? 8192 : 240000))
			return {BAD_FIELD, std::string(names[i]) + " is out of range", {}};
		wanted[saved[i]] = v;
	}
	for (int i = 0; i < 6; i++)
		if (wanted.contains(saved[i]))
			*values[i] = wanted[saved[i]];
	drop_outputs();
	if (!reset_video()) {
		for (int i = 0; i < 6; i++)
			*values[i] = old[i];
		reset_video();
		return {ACTION_FAILED, "The graphics card refused these settings", {}};
	}
	profile["Video"].update(wanted);
	save_profile();
	changed();
	return {};
}

Result Engine::GetProfileParameter(const json &d)
{
	json v = profile.value(d.at("parameterCategory").get<std::string>(), json::object()).value(d.at("parameterName").get<std::string>(), json());
	return {OK_, "", {{"parameterValue", v}, {"defaultParameterValue", nullptr}}};
}

Result Engine::SetProfileParameter(const json &d)
{
	std::string category = d.at("parameterCategory"), name = d.at("parameterName");
	json value = d.contains("parameterValue") ? d["parameterValue"] : json();
	json &c = profile[category];
	if (!c.is_object())
		c = json::object();
	if (c.value(name, json()) == value)
		return {};
	if (value.is_null())
		c.erase(name);
	else
		c[name] = value;
	save_profile();
	// The encoders take their new settings the next time they start.
	if (!busy() && !want_live)
		drop_outputs();
	return {};
}

Result Engine::GetRecordDirectory(const json &) { return {OK_, "", {{"recordDirectory", recordings()}}}; }

Result Engine::SetRecordDirectory(const json &d)
{
	std::string dir = d.at("recordDirectory");
	if (recording || replaying)
		return {OUTPUT_RUNNING, "Stop the recording and clips first", {}};
	if (dir.empty() || os_mkdirs(dir.c_str()) == MKDIR_ERROR)
		return {BAD_FIELD, "This folder can't be used", {}};
	profile["SimpleOutput"]["FilePath"] = dir;
	save_profile();
	return {};
}

// ---------------------------------------------------------- scene collections

Result Engine::GetSceneCollectionList(const json &)
{
	json names = json::array();
	for (auto &c : collections)
		names.push_back(c.first);
	return {OK_, "", {{"currentSceneCollectionName", collection}, {"sceneCollections", names}}};
}

Result Engine::SetCurrentSceneCollection(const json &d)
{
	std::string name = d.at("sceneCollectionName");
	if (!collections.count(name))
		return missing("scene collection");
	if (name == collection)
		return {};
	server->send_event("CurrentSceneCollectionChanging", EVENT_CONFIG, {{"sceneCollectionName", collection}});
	open_collection(name);
	server->send_event("CurrentSceneCollectionChanged", EVENT_CONFIG, {{"sceneCollectionName", collection}});
	return {};
}

Result Engine::CreateSceneCollection(const json &d)
{
	std::string name = d.at("sceneCollectionName");
	if (name.empty())
		return {BAD_FIELD, "A scene collection needs a name", {}};
	if (collections.count(name))
		return {ALREADY_EXISTS, "There is already a scene collection by that name", {}};
	server->send_event("CurrentSceneCollectionChanging", EVENT_CONFIG, {{"sceneCollectionName", collection}});
	open_collection(name);
	json names = json::array();
	for (auto &c : collections)
		names.push_back(c.first);
	server->send_event("SceneCollectionListChanged", EVENT_CONFIG, {{"sceneCollections", names}});
	server->send_event("CurrentSceneCollectionChanged", EVENT_CONFIG, {{"sceneCollectionName", collection}});
	return {};
}

// --------------------------------------------------------------------- scenes

// The newest scene comes first, as in OBS.
json Engine::scene_list()
{
	json rows = json::array();
	int n = (int)scenes.size();
	for (int i = n - 1; i >= 0; i--)
		rows.push_back({{"sceneName", obs_source_get_name(scenes[i])}, {"sceneUuid", obs_source_get_uuid(scenes[i])}, {"sceneIndex", n - 1 - i}});
	return rows;
}

void Engine::scene_list_changed() { server->send_event("SceneListChanged", EVENT_SCENES, {{"scenes", scene_list()}}); }

Result Engine::GetSceneList(const json &)
{
	return {OK_, "", {{"currentProgramSceneName", obs_source_get_name(program)}, {"currentProgramSceneUuid", obs_source_get_uuid(program)},
			  {"currentPreviewSceneName", nullptr}, {"currentPreviewSceneUuid", nullptr}, {"scenes", scene_list()}}};
}

Result Engine::CreateScene(const json &d)
{
	std::string name = d.at("sceneName");
	if (name.empty())
		return {BAD_FIELD, "A scene needs a name", {}};
	if (Source(obs_get_source_by_name(name.c_str())))
		return {ALREADY_EXISTS, "A source already exists by that scene name.", {}};
	obs_scene_t *made = obs_scene_create(name.c_str());
	if (!made)
		return {CREATE_FAILED, "The scene could not be made", {}};
	scenes.push_back(Source(obs_scene_get_source(made)));
	std::string uuid = obs_source_get_uuid(scenes.back());
	changed();
	server->send_event("SceneCreated", EVENT_SCENES, {{"sceneName", name}, {"sceneUuid", uuid}, {"isGroup", false}});
	scene_list_changed();
	return {OK_, "", {{"sceneUuid", uuid}}};
}

Result Engine::RemoveScene(const json &d)
{
	Source s = scene(d);
	if (!s || !obs_scene_from_source(s))
		return missing("scene");
	if (scenes.size() < 2)
		return {NOT_ENOUGH, "You cannot remove the last scene in the collection.", {}};
	std::string name = obs_source_get_name(s), uuid = obs_source_get_uuid(s);
	remove_scene_ref(s);
	if (s.p == program.p)
		show(scenes.front());
	obs_source_remove(s);
	changed();
	server->send_event("SceneRemoved", EVENT_SCENES, {{"sceneName", name}, {"sceneUuid", uuid}, {"isGroup", false}});
	scene_list_changed();
	return {};
}

Result Engine::SetSceneName(const json &d)
{
	Source s = scene(d);
	if (!s)
		return missing("scene");
	std::string name = d.at("newSceneName"), old = obs_source_get_name(s);
	if (name.empty() || Source(obs_get_source_by_name(name.c_str())))
		return {ALREADY_EXISTS, "A source already exists by that new scene name.", {}};
	obs_source_set_name(s, name.c_str());
	changed();
	server->send_event("SceneNameChanged", EVENT_SCENES, {{"sceneUuid", obs_source_get_uuid(s)}, {"oldSceneName", old}, {"sceneName", name}});
	return {};
}

Result Engine::GetCurrentProgramScene(const json &)
{
	std::string name = obs_source_get_name(program), uuid = obs_source_get_uuid(program);
	return {OK_, "", {{"sceneName", name}, {"sceneUuid", uuid}, {"currentProgramSceneName", name}, {"currentProgramSceneUuid", uuid}}};
}

Result Engine::SetCurrentProgramScene(const json &d)
{
	Source s = scene(d);
	if (!s || !obs_scene_from_source(s))
		return missing("scene");
	show(s);
	return {};
}

// --------------------------------------------------------------------- inputs

Result Engine::GetInputKindList(const json &d)
{
	bool plain = d.value("unversioned", false);
	json kinds = json::array();
	const char *id, *unversioned;
	for (size_t i = 0; obs_enum_input_types2(i, &id, &unversioned); i++)
		if (!(obs_get_source_output_flags(id) & OBS_SOURCE_CAP_DISABLED))
			kinds.push_back(plain ? unversioned : id);
	return {OK_, "", {{"inputKinds", kinds}}};
}

Result Engine::GetInputList(const json &d)
{
	struct Want {
		std::string kind;
		json rows = json::array();
	} want;
	if (d.contains("inputKind"))
		want.kind = d["inputKind"];
	auto add = [](void *param, obs_source_t *s) {
		auto w = (Want *)param;
		std::string kind = obs_source_get_id(s);
		if (is_input(s) && !obs_source_removed(s) && (w->kind.empty() || w->kind == kind))
			w->rows.push_back({{"inputName", obs_source_get_name(s)}, {"inputUuid", obs_source_get_uuid(s)}, {"inputKind", kind},
					   {"unversionedInputKind", obs_source_get_unversioned_id(s)}, {"inputKindCaps", obs_source_get_output_flags(s)}});
		return true;
	};
	obs_enum_sources(add, &want);
	return {OK_, "", {{"inputs", want.rows}}};
}

// OBS's own microphone and desktop sound, set outside the scenes. The engine
// has none: every sound is a source in a scene.
Result Engine::GetSpecialInputs(const json &)
{
	return {OK_, "", {{"desktop1", nullptr}, {"desktop2", nullptr}, {"mic1", nullptr}, {"mic2", nullptr}, {"mic3", nullptr}, {"mic4", nullptr}}};
}

struct NewItem {
	obs_source_t *source;
	obs_sceneitem_t *item;
	bool on;
};

static void add_item(void *param, obs_scene_t *scene)
{
	auto n = (NewItem *)param;
	n->item = obs_scene_add(scene, n->source);
	if (n->item)
		obs_sceneitem_set_visible(n->item, n->on);
}

static int64_t add_to(obs_source_t *scene, obs_source_t *s, bool on)
{
	NewItem n = {s, nullptr, on};
	// In one go, so that a hidden source never shows for a frame.
	obs_scene_atomic_update(obs_scene_from_source(scene), add_item, &n);
	return n.item ? obs_sceneitem_get_id(n.item) : -1;
}

Result Engine::CreateInput(const json &d)
{
	Source sc = scene(d);
	if (!sc || !obs_scene_from_source(sc))
		return missing("scene");
	std::string name = d.at("inputName"), kind = d.at("inputKind");
	if (name.empty())
		return {BAD_FIELD, "A source needs a name", {}};
	if (Source(obs_get_source_by_name(name.c_str())))
		return {ALREADY_EXISTS, "A source already exists by that input name.", {}};
	bool known = false;
	const char *id, *unversioned;
	for (size_t i = 0; obs_enum_input_types2(i, &id, &unversioned); i++)
		known |= kind == id;
	if (!known)
		return {BAD_INPUT_KIND, "Your specified input kind is not supported by OBS.", {}};
	Source s(obs_source_create(kind.c_str(), name.c_str(), to_data(d.value("inputSettings", json::object())), nullptr));
	int64_t item = s ? add_to(sc, s, d.value("sceneItemEnabled", true)) : -1;
	if (item < 0)
		return {CREATE_FAILED, "Creation of the input or scene item failed.", {}};
	changed();
	return {OK_, "", {{"inputUuid", obs_source_get_uuid(s)}, {"sceneItemId", item}}};
}

Result Engine::RemoveInput(const json &d)
{
	Source s = input(d);
	if (!is_input(s))
		return missing("source");
	obs_source_remove(s);
	changed();
	return {};
}

Result Engine::GetInputSettings(const json &d)
{
	Source s = input(d);
	if (!is_input(s))
		return missing("source");
	Data settings(obs_source_get_settings(s));
	return {OK_, "", {{"inputSettings", from_data(settings)}, {"inputKind", obs_source_get_id(s)}}};
}

Result Engine::SetInputSettings(const json &d)
{
	Source s = input(d);
	if (!is_input(s))
		return missing("source");
	Data settings = to_data(d.at("inputSettings"));
	if (d.value("overlay", true))
		obs_source_update(s, settings);
	else
		obs_source_reset_settings(s, settings);
	obs_source_update_properties(s);
	changed();
	Data now(obs_source_get_settings(s));
	server->send_event("InputSettingsChanged", EVENT_INPUTS,
			   {{"inputName", obs_source_get_name(s)}, {"inputUuid", obs_source_get_uuid(s)}, {"inputSettings", from_data(now)}});
	return {};
}

Result Engine::GetInputMute(const json &d)
{
	Source s = input(d);
	if (!is_input(s))
		return missing("source");
	if (!has_sound(s))
		return {BAD_STATE, "The specified input does not support audio.", {}};
	return {OK_, "", {{"inputMuted", obs_source_muted(s)}}};
}

Result Engine::SetInputMute(const json &d)
{
	Source s = input(d);
	if (!is_input(s))
		return missing("source");
	if (!has_sound(s))
		return {BAD_STATE, "The specified input does not support audio.", {}};
	bool off = d.at("inputMuted");
	obs_source_set_muted(s, off);
	changed();
	server->send_event("InputMuteStateChanged", EVENT_INPUTS, {{"inputName", obs_source_get_name(s)}, {"inputUuid", obs_source_get_uuid(s)}, {"inputMuted", off}});
	return {OK_, "", {{"inputMuted", off}}};
}

Result Engine::ToggleInputMute(const json &d)
{
	Result r = GetInputMute(d);
	if (r.code != OK_)
		return r;
	json next = d;
	next["inputMuted"] = !r.data["inputMuted"].get<bool>();
	return SetInputMute(next);
}

Result Engine::GetInputVolume(const json &d)
{
	Source s = input(d);
	if (!has_sound(s))
		return missing("sound source");
	float mul = obs_source_get_volume(s);
	return {OK_, "", {{"inputVolumeMul", mul}, {"inputVolumeDb", mul > 0.f ? std::max(20.f * std::log10(mul), -100.f) : -100.f}}};
}

Result Engine::SetInputVolume(const json &d)
{
	Source s = input(d);
	if (!has_sound(s))
		return missing("sound source");
	if (!d.contains("inputVolumeMul") && !d.contains("inputVolumeDb"))
		return {MISSING_FIELD, "Give inputVolumeMul or inputVolumeDb", {}};
	double mul = d.contains("inputVolumeMul") ? d["inputVolumeMul"].get<double>() : std::pow(10.0, d["inputVolumeDb"].get<double>() / 20);
	if (!(mul >= 0 && mul <= 20))
		return {402, "The volume is out of range", {}};
	obs_source_set_volume(s, (float)mul);
	changed();
	return {};
}

Result Engine::GetInputAudioSyncOffset(const json &d)
{
	Source s = input(d);
	if (!has_sound(s))
		return missing("sound source");
	return {OK_, "", {{"inputAudioSyncOffset", obs_source_get_sync_offset(s) / 1000000}}};
}

Result Engine::SetInputAudioSyncOffset(const json &d)
{
	Source s = input(d);
	if (!has_sound(s))
		return missing("sound source");
	int64_t ms = d.at("inputAudioSyncOffset");
	if (ms < -950 || ms > 20000)
		return {402, "inputAudioSyncOffset is between -950 and 20000", {}};
	obs_source_set_sync_offset(s, ms * 1000000);
	changed();
	return {};
}

Result Engine::GetMediaInputStatus(const json &d)
{
	Source s = input(d);
	if (!is_input(s))
		return missing("source");
	static const char *names[] = {"NONE", "PLAYING", "OPENING", "BUFFERING", "PAUSED", "STOPPED", "ENDED", "ERROR"};
	int state = obs_source_media_get_state(s);
	json out = {{"mediaState", std::string("OBS_MEDIA_STATE_") + names[state >= 0 && state < 8 ? state : 0]}, {"mediaDuration", nullptr}, {"mediaCursor", nullptr}};
	if (state == OBS_MEDIA_STATE_PLAYING || state == OBS_MEDIA_STATE_PAUSED) {
		out["mediaDuration"] = obs_source_media_get_duration(s);
		out["mediaCursor"] = obs_source_media_get_time(s);
	}
	return {OK_, "", out};
}

// The open windows, webcams or microphones a source can pick. Windows takes its
// time with webcams, so this runs beside other requests.
Result Engine::GetInputPropertiesListPropertyItems(const json &d)
{
	Source s = input(d);
	if (!is_input(s))
		return missing("source");
	std::string name = d.at("propertyName");
	std::unique_ptr<obs_properties_t, void (*)(obs_properties_t *)> all(obs_source_properties(s), obs_properties_destroy);
	obs_property_t *p = all ? obs_properties_get(all.get(), name.c_str()) : nullptr;
	if (!p)
		return {NOT_FOUND, "Unable to find a property by that name.", {}};
	if (obs_property_get_type(p) != OBS_PROPERTY_LIST)
		return {WRONG_KIND, "The property found is not a list.", {}};
	json rows = json::array();
	auto format = obs_property_list_format(p);
	for (size_t i = 0; i < obs_property_list_item_count(p); i++) {
		auto text = [](const char *t) { return t ? json(t) : json(); };
		json value;
		if (format == OBS_COMBO_FORMAT_INT)
			value = obs_property_list_item_int(p, i);
		else if (format == OBS_COMBO_FORMAT_FLOAT)
			value = obs_property_list_item_float(p, i);
		else if (format == OBS_COMBO_FORMAT_STRING)
			value = text(obs_property_list_item_string(p, i));
		rows.push_back({{"itemName", text(obs_property_list_item_name(p, i))}, {"itemEnabled", !obs_property_list_item_disabled(p, i)}, {"itemValue", value}});
	}
	return {OK_, "", {{"propertyItems", rows}}};
}

// ------------------------------------------------------------------- pictures

Result Engine::GetSourceScreenshot(const json &d)
{
	Source s = source(d, "sourceName", "sourceUuid");
	if (!s)
		return missing("source");
	std::string format = d.at("imageFormat");
	bool png = format == "png";
	if (!png && format != "jpg" && format != "jpeg")
		return {BAD_FIELD, "imageFormat is jpg or png", {}};
	uint32_t cx = obs_source_get_width(s), cy = obs_source_get_height(s);
	if (!cx || !cy)
		return {PROCESSING_FAILED, "Failed to render screenshot.", {}};
	int64_t w = d.value("imageWidth", (int64_t)0), h = d.value("imageHeight", (int64_t)0);
	if (!w && !h)
		w = cx, h = cy;
	else if (!h)
		h = std::max<int64_t>(1, w * cy / cx);
	else if (!w)
		w = std::max<int64_t>(1, h * cx / cy);
	if (w < 1 || w > 8192 || h < 1 || h > 8192)
		return {402, "The picture is too big or too small", {}};
	int quality = d.value("imageCompressionQuality", -1);

	std::vector<uint8_t> pixels((size_t)w * h * 4);
	bool ok = false;
	obs_enter_graphics();
	gs_texrender_t *render = gs_texrender_create(GS_RGBA, GS_ZS_NONE);
	gs_stagesurf_t *stage = gs_stagesurface_create((uint32_t)w, (uint32_t)h, GS_RGBA);
	if (render && stage && gs_texrender_begin(render, (uint32_t)w, (uint32_t)h)) {
		vec4 clear;
		vec4_zero(&clear);
		gs_clear(GS_CLEAR_COLOR, &clear, 0.f, 0);
		gs_ortho(0.f, (float)cx, 0.f, (float)cy, -100.f, 100.f);
		gs_blend_state_push();
		gs_blend_function(GS_BLEND_ONE, GS_BLEND_ZERO);
		obs_source_inc_showing(s);
		obs_source_video_render(s);
		obs_source_dec_showing(s);
		gs_blend_state_pop();
		gs_texrender_end(render);
		gs_stage_texture(stage, gs_texrender_get_texture(render));
		uint8_t *data;
		uint32_t line;
		if (gs_stagesurface_map(stage, &data, &line)) {
			for (int64_t y = 0; y < h; y++)
				memcpy(&pixels[y * w * 4], data + y * line, w * 4);
			gs_stagesurface_unmap(stage);
			ok = true;
		}
	}
	gs_stagesurface_destroy(stage);
	gs_texrender_destroy(render);
	obs_leave_graphics();

	std::string file;
	auto write = [](void *to, void *data, int size) { ((std::string *)to)->append((char *)data, size); };
	if (ok && png) {
		for (int64_t i = 0; i < w * h; i++)
			memmove(&pixels[i * 3], &pixels[i * 4], 3); // no see-through parts
		stbi_write_png_to_func(write, &file, (int)w, (int)h, 3, pixels.data(), (int)w * 3);
	} else if (ok) {
		file = jpeg(pixels.data(), (uint32_t)w * 4, (uint32_t)w, (uint32_t)h, quality < 0 ? 80 : std::clamp(quality, 1, 100));
	}
	if (file.empty())
		return {PROCESSING_FAILED, "Failed to render screenshot.", {}};
	return {OK_, "", {{"imageData", "data:image/" + format + ";base64," + base64(file)}}};
}

// Not in OBS Studio: the link that asks gets JPEGs as binary messages, up to fps
// a second and only as fast as it takes them, until StopPreview or the end.
Result Engine::StartPreview(const json &d)
{
	Source s;
	if (!d.value("sourceName", "").empty()) {
		s = source(d, "sourceName", "sourceUuid");
		if (!s)
			return missing("source");
	}
	int64_t w = d.value("imageWidth", (int64_t)960), fps = d.value("fps", (int64_t)30), quality = d.value("imageCompressionQuality", (int64_t)75);
	if (w < 16 || w > 4096 || fps < 1 || fps > 120)
		return {402, "imageWidth is between 16 and 4096, fps between 1 and 120", {}};
	previews->start(asking, s, (uint32_t)w, (uint32_t)fps, quality < 0 ? 75 : (int)std::clamp<int64_t>(quality, 1, 100));
	return {};
}

Result Engine::StopPreview(const json &)
{
	previews->stop(asking.get());
	return {};
}

// ---------------------------------------------------------------- scene items

static const char *BOUNDS[] = {"OBS_BOUNDS_NONE", "OBS_BOUNDS_STRETCH", "OBS_BOUNDS_SCALE_INNER", "OBS_BOUNDS_SCALE_OUTER",
			       "OBS_BOUNDS_SCALE_TO_WIDTH", "OBS_BOUNDS_SCALE_TO_HEIGHT", "OBS_BOUNDS_MAX_ONLY"};

static json transform_of(obs_sceneitem_t *item)
{
	obs_transform_info t;
	obs_sceneitem_crop c;
	obs_sceneitem_get_info2(item, &t);
	obs_sceneitem_get_crop(item, &c);
	obs_source_t *s = obs_sceneitem_get_source(item);
	float w = (float)obs_source_get_width(s), h = (float)obs_source_get_height(s);
	return {{"sourceWidth", w}, {"sourceHeight", h}, {"positionX", t.pos.x}, {"positionY", t.pos.y}, {"rotation", t.rot}, {"scaleX", t.scale.x},
		{"scaleY", t.scale.y}, {"width", t.scale.x * w}, {"height", t.scale.y * h}, {"alignment", t.alignment},
		{"boundsType", BOUNDS[t.bounds_type <= OBS_BOUNDS_MAX_ONLY ? t.bounds_type : 0]}, {"boundsAlignment", t.bounds_alignment},
		{"boundsWidth", t.bounds.x}, {"boundsHeight", t.bounds.y}, {"cropLeft", c.left}, {"cropRight", c.right}, {"cropTop", c.top},
		{"cropBottom", c.bottom}, {"cropToBounds", t.crop_to_bounds}};
}

Result Engine::GetSceneItemList(const json &d)
{
	Source sc = scene(d);
	obs_scene_t *in = sc ? obs_scene_from_source(sc) : nullptr;
	if (!in)
		return missing("scene");
	json rows = json::array();
	auto add = [](obs_scene_t *, obs_sceneitem_t *item, void *param) {
		auto rows = (json *)param;
		obs_source_t *s = obs_sceneitem_get_source(item);
		bool plain = obs_source_get_type(s) == OBS_SOURCE_TYPE_INPUT;
		rows->push_back({{"sceneItemId", obs_sceneitem_get_id(item)}, {"sceneItemIndex", rows->size()}, {"sceneItemEnabled", obs_sceneitem_visible(item)},
				 {"sceneItemLocked", obs_sceneitem_locked(item)}, {"sceneItemTransform", transform_of(item)}, {"sourceName", obs_source_get_name(s)},
				 {"sourceUuid", obs_source_get_uuid(s)}, {"sourceType", plain ? "OBS_SOURCE_TYPE_INPUT" : "OBS_SOURCE_TYPE_SCENE"},
				 {"inputKind", plain ? json(obs_source_get_id(s)) : json()}, {"isGroup", plain ? json() : json(obs_source_is_group(s))}});
		return true;
	};
	obs_scene_enum_items(in, add, &rows);
	return {OK_, "", {{"sceneItems", rows}}};
}

Result Engine::GetSceneItemId(const json &d)
{
	Source sc = scene(d);
	obs_scene_t *in = sc ? obs_scene_from_source(sc) : nullptr;
	if (!in)
		return missing("scene");
	obs_sceneitem_t *item = obs_scene_find_source(in, d.at("sourceName").get<std::string>().c_str());
	if (!item)
		return missing("scene item");
	return {OK_, "", {{"sceneItemId", obs_sceneitem_get_id(item)}}};
}

Result Engine::CreateSceneItem(const json &d)
{
	Source sc = scene(d);
	if (!sc || !obs_scene_from_source(sc))
		return missing("scene");
	Source s = source(d, "sourceName", "sourceUuid");
	if (!s || obs_source_removed(s))
		return missing("source");
	if (s.p == sc.p)
		return {BAD_STATE, "You cannot create scene item of a scene within itself.", {}};
	int64_t item = add_to(sc, s, d.value("sceneItemEnabled", true));
	if (item < 0)
		return {CREATE_FAILED, "Failed to create the scene item.", {}};
	changed();
	return {OK_, "", {{"sceneItemId", item}}};
}

#define ITEM(d)                                      \
	Source sc = scene(d);                        \
	if (!sc)                                     \
		return missing("scene");             \
	obs_sceneitem_t *item = item_in(sc, d);      \
	if (!item)                                   \
	return missing("scene item")

Result Engine::RemoveSceneItem(const json &d)
{
	ITEM(d);
	obs_sceneitem_remove(item);
	changed();
	return {};
}

Result Engine::GetSceneItemTransform(const json &d)
{
	ITEM(d);
	return {OK_, "", {{"sceneItemTransform", transform_of(item)}}};
}

Result Engine::SetSceneItemTransform(const json &d)
{
	ITEM(d);
	const json &want = d.at("sceneItemTransform");
	obs_transform_info t;
	obs_sceneitem_crop c;
	obs_sceneitem_get_info2(item, &t);
	obs_sceneitem_get_crop(item, &c);
	auto number = [&](const char *name, auto &to, double low, double high) {
		if (!want.contains(name))
			return;
		double v = want[name];
		if (!(v >= low && v <= high))
			throw std::runtime_error(std::string(name) + " is out of range");
		to = (std::remove_reference_t<decltype(to)>)v;
	};
	number("positionX", t.pos.x, -90001, 90001);
	number("positionY", t.pos.y, -90001, 90001);
	number("rotation", t.rot, -360, 360);
	number("scaleX", t.scale.x, -90001, 90001);
	number("scaleY", t.scale.y, -90001, 90001);
	number("alignment", t.alignment, 0, 15);
	number("boundsAlignment", t.bounds_alignment, 0, 15);
	number("boundsWidth", t.bounds.x, 0, 90001);
	number("boundsHeight", t.bounds.y, 0, 90001);
	number("cropLeft", c.left, 0, 100000);
	number("cropRight", c.right, 0, 100000);
	number("cropTop", c.top, 0, 100000);
	number("cropBottom", c.bottom, 0, 100000);
	if (want.contains("cropToBounds"))
		t.crop_to_bounds = want["cropToBounds"];
	if (want.contains("boundsType")) {
		std::string type = want["boundsType"];
		auto found = std::find(std::begin(BOUNDS), std::end(BOUNDS), type);
		if (found == std::end(BOUNDS))
			return {BAD_FIELD, "The field `boundsType` has an invalid value.", {}};
		t.bounds_type = (obs_bounds_type)(found - std::begin(BOUNDS));
	}
	obs_sceneitem_defer_update_begin(item);
	obs_sceneitem_set_info2(item, &t);
	obs_sceneitem_set_crop(item, &c);
	obs_sceneitem_defer_update_end(item);
	changed();
	return {};
}

Result Engine::GetSceneItemEnabled(const json &d)
{
	ITEM(d);
	return {OK_, "", {{"sceneItemEnabled", obs_sceneitem_visible(item)}}};
}

Result Engine::SetSceneItemEnabled(const json &d)
{
	ITEM(d);
	bool on = d.at("sceneItemEnabled");
	obs_sceneitem_set_visible(item, on);
	changed();
	server->send_event("SceneItemEnableStateChanged", EVENT_SCENE_ITEMS,
			   {{"sceneName", obs_source_get_name(sc)}, {"sceneUuid", obs_source_get_uuid(sc)}, {"sceneItemId", obs_sceneitem_get_id(item)}, {"sceneItemEnabled", on}});
	return {};
}

Result Engine::GetSceneItemLocked(const json &d)
{
	ITEM(d);
	return {OK_, "", {{"sceneItemLocked", obs_sceneitem_locked(item)}}};
}

Result Engine::SetSceneItemLocked(const json &d)
{
	ITEM(d);
	obs_sceneitem_set_locked(item, d.at("sceneItemLocked").get<bool>());
	changed();
	return {};
}

Result Engine::GetSceneItemIndex(const json &d)
{
	ITEM(d);
	return {OK_, "", {{"sceneItemIndex", obs_sceneitem_get_order_position(item)}}};
}

Result Engine::SetSceneItemIndex(const json &d)
{
	ITEM(d);
	int at = d.at("sceneItemIndex");
	if (at < 0 || at > 8192)
		return {402, "sceneItemIndex is out of range", {}};
	obs_sceneitem_set_order_position(item, at);
	changed();
	return {};
}
