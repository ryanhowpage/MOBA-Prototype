#pragma once
// The remote control: obs-websocket 5 on 127.0.0.1, so programs made for OBS
// Studio can drive this engine without knowing the difference.
#include <atomic>
#include <condition_variable>
#include <deque>
#include <functional>
#include <memory>
#include <mutex>
#include <string>
#include <thread>
#include <vector>

#include <nlohmann/json.hpp>

using json = nlohmann::json;

// obs-websocket's groups of events. A program asks for the ones it wants.
enum : uint32_t {
	EVENT_GENERAL = 1 << 0,
	EVENT_CONFIG = 1 << 1,
	EVENT_SCENES = 1 << 2,
	EVENT_INPUTS = 1 << 3,
	EVENT_OUTPUTS = 1 << 6,
	EVENT_SCENE_ITEMS = 1 << 7,
	EVENT_ALL = (1 << 12) - 1,
	EVENT_METERS = 1 << 16,
};

// The numbers obs-websocket answers with.
enum {
	OK_ = 100,
	UNKNOWN_REQUEST = 204,
	GENERIC_ERROR = 205,
	NOT_READY = 207,
	MISSING_FIELD = 300,
	BAD_FIELD = 400,
	OUTPUT_RUNNING = 500,
	OUTPUT_NOT_RUNNING = 501,
	NOT_FOUND = 600,
	ALREADY_EXISTS = 601,
	WRONG_KIND = 602,
	NOT_ENOUGH = 603,
	BAD_STATE = 604,
	BAD_INPUT_KIND = 605,
	CREATE_FAILED = 700,
	ACTION_FAILED = 701,
	PROCESSING_FAILED = 702,
};

struct Result {
	int code = OK_;
	std::string comment;
	json data;
};

// A linked program, as far as live pictures go.
struct Link {
	virtual ~Link() = default;
	virtual bool hungry() = 0;                         // has sent the last picture on, and can take another
	virtual void picture(const std::string &file) = 0; // a binary message; events and answers go before it
};

class Server {
public:
	using Handler = std::function<Result(const std::shared_ptr<Link> &from, const std::string &request, const json &data)>;
	// Says whether a request may take long. Those get a thread of their own, so
	// that Hide Screen never waits for a list of webcams.
	using IsSlow = std::function<bool(const std::string &request)>;

	using Gone = std::function<void(const Link *link)>; // a program hung up

	Server(Handler handler, IsSlow slow, Gone gone) : handler(std::move(handler)), slow(std::move(slow)), gone(std::move(gone)) {}
	~Server() { stop(); }

	// Listens on the first free port from `port` on. Returns it, or 0.
	int start(int port, const std::string &password);
	void stop();
	void send_event(const char *type, uint32_t group, const json &data = nullptr);
	bool wanted(uint32_t group) const; // whether anyone listens to such events
	int clients() const { return identified; }

private:
	struct Client;

	void accept_loop();
	void read_loop(std::shared_ptr<Client> c);
	void write_loop(std::shared_ptr<Client> c);
	void serve(const std::shared_ptr<Client> &c);
	bool handshake(Client &c);
	bool message(const std::shared_ptr<Client> &c, const std::string &text);
	void answer(const std::shared_ptr<Client> &c, const json &request);
	void reap(bool all);

	Handler handler;
	IsSlow slow;
	Gone gone;
	std::string password;
	std::atomic<bool> stopping{false};
	std::atomic<int> identified{0};
	std::atomic<int> workers{0};
	intptr_t listener = -1;
	std::thread acceptor;
	mutable std::mutex mutex;
	std::vector<std::shared_ptr<Client>> list;
};
