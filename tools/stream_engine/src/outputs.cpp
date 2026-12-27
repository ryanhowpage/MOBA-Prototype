// Going live, recording and clips.
#include "engine.h"

#include <util/platform.h>

using namespace std::chrono_literals;

// OBS's library reconnects by itself first, keeping the encoders running. It
// waits longer each time, so after these tries the engine takes over with a try
// every few seconds, for as long as an outage may last.
static const int QUICK_TRIES = 6;
static const auto RETRY_EVERY = 5s;
static const auto OUTAGE_LIMIT = 30min;
// A stream that never lasted this long was refused, most likely for its key.
static const auto PROVEN = 30s;
static const int REFUSALS = 3;

static const char *NVIDIA = "obs_nvenc_h264_tex";

static bool has_encoder(const char *id)
{
	const char *have;
	for (size_t i = 0; obs_enum_encoder_types(i, &have); i++)
		if (std::string(have) == id)
			return true;
	return false;
}

bool Engine::nvidia() const { return !software && has_encoder(NVIDIA); }

// recording_quality keeps the picture's quality steady instead of its size.
Encoder Engine::make_video_encoder(const char *name, bool recording_quality)
{
	bool card = nvidia();
	json s;
	if (card)
		s = {{"preset", "p5"}, {"tune", "hq"}, {"multipass", "qres"}, {"profile", "high"}, {"bf", 2}, {"adaptive_quantization", true}, {"lookahead", false}};
	else
		s = {{"preset", "veryfast"}, {"profile", "high"}};
	if (recording_quality) {
		s["rate_control"] = card ? "CQP" : "CRF";
		s[card ? "cqp" : "crf"] = 20;
	} else {
		s["rate_control"] = "CBR";
		s["bitrate"] = profile_int("SimpleOutput", "VBitrate", 6000);
	}
	s["keyint_sec"] = 2; // Twitch asks for it, and clips start cleanly
	return Encoder(obs_video_encoder_create(card ? NVIDIA : "obs_x264", name, to_data(s), nullptr));
}

static Encoder make_sound_encoder(const char *name, int64_t bitrate)
{
	return Encoder(obs_audio_encoder_create("ffmpeg_aac", name, to_data({{"bitrate", bitrate}, {"rate_control", "CBR"}}), 0, nullptr));
}

void Engine::hook(obs_output_t *o, const char *output, std::initializer_list<const char *> signals)
{
	for (const char *what : signals) {
		hooks.push_back(std::unique_ptr<Hook>(new Hook{this, output, what}));
		signal_handler_connect(obs_output_get_signal_handler(o), what, on_signal, hooks.back().get());
	}
}

// Runs on one of the library's threads: only pass it on.
void Engine::on_signal(void *param, calldata_t *data)
{
	auto h = (Hook *)param;
	Engine *e = h->engine;
	int code = (int)calldata_int(data, "code");
	const char *text = calldata_string(data, "last_error");
	std::string error = text ? text : "", what = h->what, output = h->output;
	e->later([=] {
		if (output == "stream")
			e->on_stream(what, code, error);
		else
			e->on_file(output == "replay", what, code, error);
	});
}

void Engine::make_stream()
{
	if (stream)
		return;
	stream_video = make_video_encoder("stream_video", false);
	stream_audio = make_sound_encoder("stream_audio", profile_int("SimpleOutput", "ABitrate", 160));
	stream = Output(obs_output_create("rtmp_output", "stream", nullptr, nullptr));
	if (!stream_video || !stream_audio || !stream) {
		stream = Output();
		return;
	}
	hook(stream, "stream", {"start", "stop", "reconnect", "reconnect_success"});
}

void Engine::make_recording()
{
	if (record && replay)
		return;
	if (nvidia()) {
		record_video = make_video_encoder("record_video", true);
	} else {
		// Encoding twice in software would slow the game down.
		make_stream();
		record_video = Encoder(obs_encoder_get_ref(stream_video));
	}
	record_audio = make_sound_encoder("record_audio", 192);
	// This kind of MP4 survives a crash or power cut in the middle.
	record = Output(obs_output_create("mp4_output", "record", nullptr, nullptr));
	replay = Output(obs_output_create("replay_buffer", "replay", nullptr, nullptr));
	if (!record_video || !record_audio || !record || !replay) {
		record = Output(), replay = Output();
		return;
	}
	hook(record, "record", {"start", "stop"});
	hook(replay, "replay", {"start", "stop", "saved"});
}

// Lets go of encoders and outputs, so that they are made anew with other
// settings. Only while none is in use.
void Engine::drop_outputs()
{
	stream = Output(), record = Output(), replay = Output();
	stream_video = Encoder(), stream_audio = Encoder(), record_video = Encoder(), record_audio = Encoder();
	// Keep the hooks: a late signal may still be on its way through one.
}

static void feed(obs_encoder_t *video, obs_encoder_t *audio)
{
	if (!obs_encoder_active(video) && obs_encoder_video(video) != obs_get_video())
		obs_encoder_set_video(video, obs_get_video());
	if (!obs_encoder_active(audio) && obs_encoder_audio(audio) != obs_get_audio())
		obs_encoder_set_audio(audio, obs_get_audio());
}

// ------------------------------------------------------------------------ live

void Engine::stream_state(const char *state)
{
	std::string s = state;
	json d = {{"outputActive", live}, {"outputState", "OBS_WEBSOCKET_OUTPUT_" + s}};
	if (s == "STOPPED" && !stream_error.empty())
		d["outputError"] = stream_error;
	server->send_event("StreamStateChanged", EVENT_OUTPUTS, d);
}

// The service may cap what it takes, as Twitch does.
void Engine::apply_stream_settings()
{
	Data video = to_data({{"rate_control", "CBR"}, {"bitrate", profile_int("SimpleOutput", "VBitrate", 6000)}, {"keyint_sec", 2}});
	Data audio = to_data({{"bitrate", profile_int("SimpleOutput", "ABitrate", 160)}});
	obs_service_apply_encoder_settings(service, video, audio);
	obs_encoder_update(stream_video, video);
	obs_encoder_update(stream_audio, audio);
}

bool Engine::begin_stream()
{
	make_stream();
	if (!stream) {
		stream_error = "The video encoder can't be used";
		return false;
	}
	if (!obs_encoder_active(stream_video))
		apply_stream_settings();
	feed(stream_video, stream_audio);
	obs_output_set_video_encoder(stream, stream_video);
	obs_output_set_audio_encoder(stream, stream_audio, 0);
	obs_output_set_service(stream, service);
	obs_output_set_reconnect_settings(stream, QUICK_TRIES, 2);
	if (obs_output_start(stream))
		return true;
	const char *why = obs_output_get_last_error(stream);
	stream_error = why && *why ? why : "The stream did not start";
	blog(LOG_WARNING, "[engine] the stream did not start: %s", stream_error.c_str());
	return false;
}

Result Engine::start_stream()
{
	if (want_live || (stream && obs_output_active(stream)))
		return {OUTPUT_RUNNING, "Already live", {}};
	if (service_settings.value("key", "").empty() && service_type == "rtmp_common")
		return {BAD_STATE, "There is no stream key yet", {}};
	Data settings = to_data(service_settings);
	service = Service(obs_service_create(service_type.c_str(), "service", settings, nullptr));
	if (!service)
		return {BAD_STATE, "This streaming service is unknown", {}};
	stream_error.clear();
	reconnects = 0;
	up_time = 0ms;
	up_since = live_since = {};
	retrying = reconnecting = false;
	bool ok = begin_stream();
	if (!ok && nvidia() && !recording && !replaying) {
		blog(LOG_WARNING, "[engine] trying again without the graphics card's encoder");
		software = true;
		drop_outputs();
		stream_error.clear();
		ok = begin_stream();
	}
	if (!ok)
		return {ACTION_FAILED, stream_error, {}};
	want_live = true;
	stream_state("STARTING");
	return {};
}

void Engine::stop_stream()
{
	want_live = false;
	stream_state("STOPPING");
	if (retrying) { // nothing is running just now
		retrying = live = false;
		stream_state("STOPPED");
		return;
	}
	stop_by = Clock::now() + 8s;
	obs_output_stop(stream);
}

static std::string explain(int code, const std::string &error)
{
	switch (code) {
	case OBS_OUTPUT_BAD_PATH:
		return "The address of the streaming server is wrong";
	case OBS_OUTPUT_CONNECT_FAILED:
		return "The streaming server can't be reached. Check the internet connection";
	case OBS_OUTPUT_INVALID_STREAM:
		return "The streaming service refused the stream key";
	case OBS_OUTPUT_DISCONNECTED:
		return "The connection to the streaming server broke";
	case OBS_OUTPUT_NO_SPACE:
		return "The disk is full";
	case OBS_OUTPUT_ENCODE_ERROR:
		return "The video encoder stopped working";
	}
	return error.empty() ? "Something went wrong" : error;
}

void Engine::on_stream(const std::string &what, int code, const std::string &error)
{
	auto now = Clock::now();
	auto connected = [&] {
		up_since = now;
		bool back = reconnecting;
		reconnecting = false;
		if (live_since == Clock::time_point())
			live_since = now;
		live = true;
		stream_state(back ? "RECONNECTED" : "STARTED");
	};
	auto lost = [&] {
		if (!reconnecting) {
			outage_since = now;
			if (up_since != Clock::time_point())
				up_time += std::chrono::duration_cast<std::chrono::milliseconds>(now - up_since);
			reconnecting = true;
			stream_state("RECONNECTING");
		}
		up_since = {};
	};
	if (what == "start" || what == "reconnect_success") {
		blog(LOG_INFO, "[engine] connected to the streaming server");
		if (want_live)
			connected();
		return;
	}
	if (what == "reconnect") {
		lost();
		if (up_time < PROVEN && ++reconnects >= REFUSALS && want_live) {
			stream_error = "The streaming service closed the connection right away. Check the stream key";
			want_live = false;
			stop_by = now + 8s;
			obs_output_stop(stream);
		}
		return;
	}
	// It stopped.
	if (want_live && code != OBS_OUTPUT_SUCCESS) {
		bool encoder = code == OBS_OUTPUT_ENCODE_ERROR && nvidia() && !recording && !replaying;
		lost();
		if (encoder) {
			blog(LOG_WARNING, "[engine] the graphics card's encoder failed, going on without it");
			software = true;
			drop_outputs();
		}
		if (encoder || (up_time >= PROVEN && now - outage_since < OUTAGE_LIMIT)) {
			retrying = true;
			retry_at = now + (encoder ? 0s : RETRY_EVERY);
			return;
		}
		stream_error = explain(code, error);
	}
	want_live = retrying = reconnecting = live = false;
	blog(LOG_INFO, "[engine] the stream ended%s%s", stream_error.empty() ? "" : ": ", stream_error.c_str());
	stream_state("STOPPED");
}

void Engine::tick_stream()
{
	auto now = Clock::now();
	if (retrying && now >= retry_at) {
		retrying = false;
		if (!begin_stream()) {
			if (now - outage_since < OUTAGE_LIMIT) {
				retrying = true;
				retry_at = now + RETRY_EVERY;
			} else {
				want_live = reconnecting = live = false;
				stream_state("STOPPED");
			}
		}
	}
	// A connection that hangs may never say goodbye.
	if (stop_by != Clock::time_point() && now >= stop_by) {
		stop_by = {};
		if (!want_live && stream && obs_output_active(stream))
			obs_output_force_stop(stream);
	}
}

// -------------------------------------------------------- recordings and clips

std::string Engine::recordings()
{
	std::string dir = profile.value("SimpleOutput", json::object()).value("FilePath", opt.recordings);
	return dir.empty() ? opt.recordings : dir;
}

static std::string file_time(const char *before)
{
	char *name = os_generate_formatted_filename("mp4", true, (std::string(before) + "%CCYY-%MM-%DD %hh-%mm-%ss").c_str());
	std::string out = name;
	bfree(name);
	return out;
}

void Engine::record_state(const char *state)
{
	std::string s = state;
	json path = s == "STARTED" || s == "STOPPED" ? json(record_path) : json();
	server->send_event("RecordStateChanged", EVENT_OUTPUTS, {{"outputActive", recording}, {"outputState", "OBS_WEBSOCKET_OUTPUT_" + s}, {"outputPath", path}});
}

Result Engine::start_record()
{
	if (recording)
		return {OUTPUT_RUNNING, "Already recording", {}};
	make_recording();
	if (!record)
		return {ACTION_FAILED, "The video encoder can't be used", {}};
	std::string dir = recordings();
	os_mkdirs(dir.c_str());
	record_path = dir + "/" + file_time("");
	for (int i = 2; os_file_exists(record_path.c_str()); i++)
		record_path = dir + "/" + file_time("").substr(0, 19) + " (" + std::to_string(i) + ").mp4";
	feed(record_video, record_audio);
	obs_output_update(record, to_data({{"path", record_path}}));
	obs_output_set_video_encoder(record, record_video);
	obs_output_set_audio_encoder(record, record_audio, 0);
	if (!obs_output_start(record)) {
		const char *why = obs_output_get_last_error(record);
		return {ACTION_FAILED, why && *why ? why : "The recording did not start. Check that there is room in " + dir, {}};
	}
	recording = true;
	record_since = Clock::now();
	return {};
}

Result Engine::stop_record()
{
	if (!recording)
		return {OUTPUT_NOT_RUNNING, "Not recording", {}};
	if (!record_stopping) {
		record_stopping = true;
		record_state("STOPPING");
		obs_output_stop(record);
	}
	return {OK_, "", {{"outputPath", record_path}}};
}

void Engine::on_file(bool clip, const std::string &what, int code, const std::string &error)
{
	if (what == "saved") {
		calldata_t d = {};
		proc_handler_call(obs_output_get_proc_handler(replay), "get_last_replay", &d);
		const char *path = calldata_string(&d, "path");
		server->send_event("ReplayBufferSaved", EVENT_OUTPUTS, {{"savedReplayPath", path ? path : ""}});
		calldata_free(&d);
		return;
	}
	if (what == "stop" && code != OBS_OUTPUT_SUCCESS)
		blog(LOG_WARNING, "[engine] %s stopped: %s", clip ? "clips" : "the recording", explain(code, error).c_str());
	if (clip) {
		replaying = what == "start";
		server->send_event("ReplayBufferStateChanged", EVENT_OUTPUTS,
				   {{"outputActive", replaying}, {"outputState", replaying ? "OBS_WEBSOCKET_OUTPUT_STARTED" : "OBS_WEBSOCKET_OUTPUT_STOPPED"}});
	} else if (what == "start") {
		record_state("STARTED");
	} else {
		recording = record_stopping = false;
		record_state("STOPPED");
	}
}

Result Engine::GetRecordStatus(const json &)
{
	auto ms = recording ? std::chrono::duration_cast<std::chrono::milliseconds>(Clock::now() - record_since).count() : 0;
	char code[32];
	snprintf(code, sizeof code, "%02d:%02d:%02d.%03d", (int)(ms / 3600000), (int)(ms / 60000 % 60), (int)(ms / 1000 % 60), (int)(ms % 1000));
	return {OK_, "", {{"outputActive", recording}, {"outputPaused", false}, {"outputTimecode", code}, {"outputDuration", ms},
			  {"outputBytes", recording && record ? obs_output_get_total_bytes(record) : 0}}};
}

Result Engine::StartRecord(const json &) { return start_record(); }
Result Engine::StopRecord(const json &) { return stop_record(); }

Result Engine::ToggleRecord(const json &)
{
	bool on = !recording;
	Result r = on ? start_record() : stop_record();
	if (r.code == OK_)
		r.data = {{"outputActive", on}};
	return r;
}

Result Engine::GetReplayBufferStatus(const json &) { return {OK_, "", {{"outputActive", replaying}}}; }

Result Engine::StartReplayBuffer(const json &)
{
	if (replaying)
		return {OUTPUT_RUNNING, "Clips are already running", {}};
	make_recording();
	if (!replay)
		return {ACTION_FAILED, "The video encoder can't be used", {}};
	std::string dir = recordings();
	os_mkdirs(dir.c_str());
	feed(record_video, record_audio);
	obs_output_update(replay, to_data({{"directory", dir}, {"format", "Replay %CCYY-%MM-%DD %hh-%mm-%ss"}, {"extension", "mp4"}, {"allow_spaces", true},
					   {"max_time_sec", profile_int("SimpleOutput", "RecRBTime", 30)}, {"max_size_mb", 1024}}));
	obs_output_set_video_encoder(replay, record_video);
	obs_output_set_audio_encoder(replay, record_audio, 0);
	if (!obs_output_start(replay)) {
		const char *why = obs_output_get_last_error(replay);
		return {ACTION_FAILED, why && *why ? why : "Clips did not start", {}};
	}
	replaying = true;
	return {};
}

Result Engine::StopReplayBuffer(const json &)
{
	if (!replaying)
		return {OUTPUT_NOT_RUNNING, "Clips are not running", {}};
	obs_output_stop(replay);
	return {};
}

Result Engine::ToggleReplayBuffer(const json &d)
{
	bool on = !replaying;
	Result r = on ? StartReplayBuffer(d) : StopReplayBuffer(d);
	if (r.code == OK_)
		r.data = {{"outputActive", on}};
	return r;
}

Result Engine::SaveReplayBuffer(const json &)
{
	if (!replaying)
		return {OUTPUT_NOT_RUNNING, "Clips are not running", {}};
	calldata_t d = {};
	proc_handler_call(obs_output_get_proc_handler(replay), "save", &d);
	calldata_free(&d);
	return {};
}

Result Engine::GetLastReplayBufferReplay(const json &)
{
	if (!replaying)
		return {OUTPUT_NOT_RUNNING, "Clips are not running", {}};
	calldata_t d = {};
	proc_handler_call(obs_output_get_proc_handler(replay), "get_last_replay", &d);
	const char *path = calldata_string(&d, "path");
	Result r = {OK_, "", {{"savedReplayPath", path ? path : ""}}};
	calldata_free(&d);
	return r;
}

Result Engine::GetStreamStatus(const json &)
{
	auto ms = live ? std::chrono::duration_cast<std::chrono::milliseconds>(Clock::now() - live_since).count() : 0;
	char code[32];
	snprintf(code, sizeof code, "%02d:%02d:%02d.%03d", (int)(ms / 3600000), (int)(ms / 60000 % 60), (int)(ms / 1000 % 60), (int)(ms % 1000));
	float full = stream ? obs_output_get_congestion(stream) : 0.f;
	json d = {{"outputActive", live}, {"outputReconnecting", live && reconnecting}, {"outputTimecode", code}, {"outputDuration", ms},
		  {"outputCongestion", full == full ? full : 0.f}, {"outputBytes", stream ? obs_output_get_total_bytes(stream) : 0},
		  {"outputSkippedFrames", stream ? obs_output_get_frames_dropped(stream) : 0}, {"outputTotalFrames", stream ? obs_output_get_total_frames(stream) : 0},
		  {"outputStarting", want_live && !live}, {"outputEncoder", nvidia() ? "nvidia" : "software"}};
	if (!stream_error.empty())
		d["outputError"] = stream_error;
	return {OK_, "", d};
}

Result Engine::StartStream(const json &) { return start_stream(); }

Result Engine::StopStream(const json &)
{
	if (!want_live)
		return {OUTPUT_NOT_RUNNING, "Not live", {}};
	stop_stream();
	return {};
}

Result Engine::ToggleStream(const json &d)
{
	bool on = !want_live;
	Result r = on ? start_stream() : StopStream(d);
	if (r.code == OK_)
		r.data = {{"outputActive", on}};
	return r;
}

// Says only whether there is a key. The key itself never leaves the engine
// except to the streaming service, and is never written down.
Result Engine::GetStreamServiceSettings(const json &)
{
	json s = service_settings;
	s["key"] = s.value("key", "").empty() ? "" : "saved";
	return {OK_, "", {{"streamServiceType", service_type}, {"streamServiceSettings", s}}};
}

Result Engine::SetStreamServiceSettings(const json &d)
{
	if (want_live || (stream && obs_output_active(stream)))
		return {OUTPUT_RUNNING, "End the stream first", {}};
	std::string type = d.at("streamServiceType");
	if (type != "rtmp_common" && type != "rtmp_custom")
		return {BAD_FIELD, "streamServiceType is rtmp_common or rtmp_custom", {}};
	json s = d.at("streamServiceSettings");
	if (!s.is_object())
		return {BAD_FIELD, "streamServiceSettings is an object", {}};
	if (type == "rtmp_common") {
		if (s.value("service", "").empty())
			s["service"] = "Twitch";
		if (s.value("server", "").empty())
			s["server"] = "auto";
	}
	service_type = type;
	service_settings = s;
	return {};
}
