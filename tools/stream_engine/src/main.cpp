// RelayEngine: OBS's library without OBS's window, driven over obs-websocket.
#include "engine.h"

#include <cstdio>
#include <cstdlib>
#include <ctime>

#include <util/platform.h>

#ifdef _WIN32
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <objbase.h>
#include <shlobj.h>
#include <share.h>
#else
#include <csignal>
#endif

static FILE *log_file;
static std::mutex log_mutex;
static bool to_console;

static void write_log(int level, const char *format, va_list args, void *)
{
	if (level > LOG_INFO)
		return;
	char text[4096];
	vsnprintf(text, sizeof text, format, args);
	time_t now = time(nullptr);
	char stamp[32];
	strftime(stamp, sizeof stamp, "%H:%M:%S", localtime(&now));
	std::lock_guard<std::mutex> l(log_mutex);
	for (FILE *f : {log_file, to_console ? stdout : nullptr})
		if (f) {
			fprintf(f, "%s %s%s\n", stamp, level <= LOG_WARNING ? "! " : "", text);
			fflush(f);
		}
}

static std::string slashes(std::string s)
{
	for (char &c : s)
		if (c == '\\')
			c = '/';
	while (s.size() > 3 && s.back() == '/')
		s.pop_back();
	return s;
}

#ifdef _WIN32
static std::string folder(REFKNOWNFOLDERID id)
{
	PWSTR wide = nullptr;
	std::string out;
	if (SHGetKnownFolderPath(id, 0, nullptr, &wide) == S_OK) {
		char *utf8 = nullptr;
		os_wcs_to_utf8_ptr(wide, 0, &utf8);
		out = slashes(utf8);
		bfree(utf8);
	}
	CoTaskMemFree(wide);
	return out;
}
#else
static Engine *running;
#endif

static const char *HELP = "RelayEngine [--data folder] [--recordings folder] [--remote file] [--port 4466] [--parent pid]\n"
			  "            [--import folder] [--no-import] [--software] [--verbose]\n";

static int usage(const std::string &problem)
{
	fprintf(stderr, "%s\n%s", problem.c_str(), HELP);
	return 1;
}

int main(int argc, char **argv)
{
	Options o;
#ifdef _WIN32
	// Webcams and sound devices are reached through COM, from many threads.
	CoInitializeEx(nullptr, COINIT_MULTITHREADED);
	o.data = folder(FOLDERID_LocalAppData) + "/RelayEngineData";
	o.recordings = folder(FOLDERID_Videos);
	o.import = folder(FOLDERID_RoamingAppData) + "/obs-studio/basic/scenes";
#else
	std::string home = getenv("HOME") ? getenv("HOME") : ".";
	o.data = home + "/.local/share/RelayEngine";
	o.recordings = home;
#endif
	for (int i = 1; i < argc; i++) {
		std::string a = argv[i];
		if (a == "--software")
			o.software = true;
		else if (a == "--verbose")
			o.verbose = true;
		else if (a == "--no-import")
			o.import.clear();
		else if (i + 1 >= argc)
			return usage("Unknown option, or a value is missing: " + a);
		else if (a == "--data")
			o.data = slashes(argv[++i]);
		else if (a == "--recordings")
			o.recordings = slashes(argv[++i]);
		else if (a == "--remote")
			o.remote = slashes(argv[++i]);
		else if (a == "--import")
			o.import = slashes(argv[++i]);
		else if (a == "--port")
			o.port = atoi(argv[++i]);
		else if (a == "--parent")
			o.parent = atol(argv[++i]);
		else
			return usage("Unknown option: " + a);
	}
	if (o.port < 1 || o.port > 65500)
		return usage("--port is a number from 1 to 65500");
	if (o.remote.empty())
		o.remote = o.data + "/remote.json";
	to_console = o.verbose;
	os_mkdirs(o.data.c_str());

#ifdef _WIN32
	// The library finds its parts from the folder the program is in.
	wchar_t exe[32768];
	DWORD n = GetModuleFileNameW(nullptr, exe, 32767);
	while (n && exe[n] != L'\\')
		n--;
	exe[n] = 0;
	SetCurrentDirectoryW(exe);
	SetErrorMode(SEM_FAILCRITICALERRORS | SEM_NOGPFAULTERRORBOX);
#endif

	int code = 0;
	{
		Engine engine(o);
		// The log starts once this copy knows that it is the only one, so what
		// went wrong before that is told in the exit code and on stderr.
		base_set_log_handler(
			[](int level, const char *format, va_list args, void *param) {
				auto o = (Options *)param;
				if (!log_file) {
					std::string path = o->data + "/engine.log";
					os_unlink((path + ".old").c_str());
					os_rename(path.c_str(), (path + ".old").c_str());
#ifdef _WIN32
					// Not os_fopen: the library may use another C runtime.
					wchar_t *wide = nullptr;
					os_utf8_to_wcs_ptr(path.c_str(), 0, &wide);
					log_file = _wfsopen(wide, L"wb", _SH_DENYWR);
					bfree(wide);
#else
					log_file = fopen(path.c_str(), "wb");
#endif
				}
				write_log(level, format, args, nullptr);
			},
			&o);
		std::string problem = engine.start(code);
		if (problem.empty()) {
#ifndef _WIN32
			running = &engine;
			signal(SIGPIPE, SIG_IGN);
			for (int s : {SIGINT, SIGTERM})
				signal(s, [](int) { running->quit(); });
#endif
			engine.run();
		} else {
			if (code != 3)
				blog(LOG_ERROR, "[engine] %s", problem.c_str());
			fprintf(stderr, "%s\n", problem.c_str());
		}
	}
	base_set_log_handler(nullptr, nullptr);
	if (log_file)
		fclose(log_file);
	return code;
}
