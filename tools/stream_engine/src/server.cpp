#include "server.h"

#include "util.h"

#include <algorithm>
#include <chrono>

#ifdef _WIN32
#define WIN32_LEAN_AND_MEAN
#include <winsock2.h>
#include <ws2tcpip.h>
typedef int socklen_t;
#else
#include <arpa/inet.h>
#include <poll.h>
#include <netinet/in.h>
#include <netinet/tcp.h>
#include <sys/socket.h>
#include <unistd.h>
#define closesocket close
#define WSAPoll poll
#define WSAPOLLFD pollfd
#define SD_BOTH SHUT_RDWR
#endif

using namespace std::chrono_literals;

namespace {

const size_t MAX_MESSAGE = 16 << 20;
const size_t MAX_QUEUE = 512;      // messages waiting for one program
const size_t MAX_METER_QUEUE = 8;  // sound levels are stale after a moment
const int RPC_VERSION = 1;

// obs-websocket's reasons to hang up.
enum { CLOSE_NOT_IDENTIFIED = 4007, CLOSE_ALREADY = 4008, CLOSE_PASSWORD = 4009, CLOSE_VERSION = 4010, CLOSE_BAD_JSON = 4002,
       CLOSE_OPCODE = 4006, CLOSE_LAGGING = 1008, CLOSE_TOO_BIG = 1009, CLOSE_NOT_TEXT = 1003, CLOSE_PROTOCOL = 1002 };

std::string frame(int opcode, const std::string &data)
{
	std::string f(1, (char)(0x80 | opcode));
	size_t n = data.size();
	if (n < 126) {
		f += (char)n;
	} else {
		int size = n < 65536 ? 2 : 8;
		f += (char)(size == 2 ? 126 : 127);
		for (int i = size - 1; i >= 0; i--)
			f += (char)((uint64_t)n >> (i * 8));
	}
	return f + data;
}

std::string message_text(int op, const json &d)
{
	return json{{"op", op}, {"d", d}}.dump(-1, ' ', false, json::error_handler_t::replace);
}

} // namespace

struct Server::Client : Link {
	intptr_t socket;
	std::thread reader, writer;
	std::mutex mutex;
	std::condition_variable wake;
	std::deque<std::string> queue; // whole frames
	std::string next_picture;      // a whole frame, sent when the queue is empty
	bool sending_picture = false, has_pictures = false;
	bool closing = false;          // the writer empties the queue, then hangs up
	std::atomic<bool> done{false};
	std::atomic<bool> ready{false}; // the password was right
	std::atomic<uint32_t> events{0};
	std::string buffer, challenge, salt;

	void push(int opcode, const std::string &data, size_t limit = MAX_QUEUE)
	{
		std::lock_guard<std::mutex> l(mutex);
		if (closing)
			return;
		if (queue.size() >= limit) {
			if (limit == MAX_QUEUE) { // it stopped reading
				closing = true;
				queue.clear();
				shutdown(socket, SD_BOTH);
				wake.notify_all();
			}
			return;
		}
		queue.push_back(opcode < 0 ? data : frame(opcode, data));
		wake.notify_all();
	}

	bool hungry() override
	{
		std::lock_guard<std::mutex> l(mutex);
		return !closing && !sending_picture && next_picture.empty();
	}

	void picture(const std::string &file) override
	{
		std::string f = frame(2, file);
		std::lock_guard<std::mutex> l(mutex);
		if (closing)
			return;
		if (!has_pictures) {
			// Pictures that wait in a deep buffer would arrive late.
			int size = 1 << 16;
			setsockopt(socket, SOL_SOCKET, SO_SNDBUF, (const char *)&size, sizeof size);
			has_pictures = true;
		}
		next_picture = std::move(f);
		wake.notify_all();
	}

	void hang_up(int code, const std::string &why)
	{
		std::string d;
		d += (char)(code >> 8);
		d += (char)code;
		push(8, d + why);
		std::lock_guard<std::mutex> l(mutex);
		closing = true;
		if (sending_picture) // to a program that may have stopped reading
			shutdown(socket, SD_BOTH);
		wake.notify_all();
	}

	// Exactly n bytes, or false when the other side is gone.
	// Windows doesn't wake a thread that waits in recv when its connection is
	// closed here, so it looks up now and then.
	bool receive()
	{
		for (;;) {
			WSAPOLLFD p = {};
			p.fd = socket;
			p.events = POLLIN;
			int ready = WSAPoll(&p, 1, 200);
			if (ready > 0)
				break;
			std::lock_guard<std::mutex> l(mutex);
			if (closing)
				return false;
		}
		char part[65536];
		int got = (int)recv(socket, part, sizeof part, 0);
		if (got > 0)
			buffer.append(part, got);
		return got > 0;
	}

	bool read(std::string &out, size_t n)
	{
		while (buffer.size() < n)
			if (!receive())
				return false;
		out = buffer.substr(0, n);
		buffer.erase(0, n);
		return true;
	}
};

int Server::start(int port, const std::string &pass)
{
#ifdef _WIN32
	WSADATA wsa;
	WSAStartup(MAKEWORD(2, 2), &wsa);
#endif
	password = pass;
	for (int p = port; p < port + 20; p++) {
		intptr_t s = (intptr_t)socket(AF_INET, SOCK_STREAM, IPPROTO_TCP);
		int yes = 1;
#ifdef _WIN32
		// No other program may take over the port.
		setsockopt(s, SOL_SOCKET, SO_EXCLUSIVEADDRUSE, (const char *)&yes, sizeof yes);
#else
		setsockopt(s, SOL_SOCKET, SO_REUSEADDR, &yes, sizeof yes);
#endif
		sockaddr_in at = {};
		at.sin_family = AF_INET;
		at.sin_port = htons((uint16_t)p);
		at.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
		if (bind(s, (sockaddr *)&at, sizeof at) == 0 && listen(s, 8) == 0) {
			listener = s;
			acceptor = std::thread([this] { accept_loop(); });
			return p;
		}
		closesocket(s);
	}
	return 0;
}

void Server::stop()
{
	if (stopping.exchange(true))
		return;
	if (listener != -1) {
		shutdown(listener, SD_BOTH);
		closesocket(listener);
	}
	if (acceptor.joinable())
		acceptor.join();
	{
		std::lock_guard<std::mutex> l(mutex);
		for (auto &c : list)
			c->hang_up(1001, "The engine is closing");
	}
	reap(true);
	while (workers > 0)
		std::this_thread::sleep_for(10ms);
}

// Clears away programs that hung up.
void Server::reap(bool all)
{
	std::vector<std::shared_ptr<Client>> gone;
	{
		std::lock_guard<std::mutex> l(mutex);
		auto keep = std::stable_partition(list.begin(), list.end(), [&](auto &c) { return !all && !c->done; });
		gone.assign(keep, list.end());
		list.erase(keep, list.end());
	}
	for (auto &c : gone) {
		c->reader.join();
		closesocket(c->socket);
	}
}

void Server::accept_loop()
{
	while (!stopping) {
		intptr_t s = (intptr_t)accept(listener, nullptr, nullptr);
		if (s < 0) {
			if (!stopping)
				std::this_thread::sleep_for(100ms);
			continue;
		}
		reap(false);
		int yes = 1;
		setsockopt(s, IPPROTO_TCP, TCP_NODELAY, (const char *)&yes, sizeof yes);
#ifdef _WIN32
		DWORD wait = 5000;
#else
		timeval wait = {5, 0};
#endif
		setsockopt(s, SOL_SOCKET, SO_SNDTIMEO, (const char *)&wait, sizeof wait);
		auto c = std::make_shared<Client>();
		c->socket = s;
		std::lock_guard<std::mutex> l(mutex);
		c->reader = std::thread([this, c] { read_loop(c); });
		list.push_back(c);
	}
}

void Server::read_loop(std::shared_ptr<Client> c)
{
	c->writer = std::thread([this, c] { write_loop(c); });
	if (handshake(*c))
		serve(c);
	if (c->ready.exchange(false))
		identified--;
	gone(c.get());
	{
		std::lock_guard<std::mutex> l(c->mutex);
		c->closing = true;
		c->wake.notify_all();
	}
	c->writer.join();
	c->done = true;
}

void Server::write_loop(std::shared_ptr<Client> c)
{
	for (;;) {
		std::string next;
		{
			std::unique_lock<std::mutex> l(c->mutex);
			c->sending_picture = false;
			c->wake.wait(l, [&] { return c->closing || !c->queue.empty() || !c->next_picture.empty(); });
			if (!c->queue.empty()) {
				next = std::move(c->queue.front());
				c->queue.pop_front();
			} else if (c->closing) {
				break;
			} else {
				next = std::move(c->next_picture);
				c->next_picture.clear();
				c->sending_picture = true;
			}
		}
		for (size_t at = 0; at < next.size();) {
#ifdef MSG_NOSIGNAL
			int n = (int)send(c->socket, next.data() + at, next.size() - at, MSG_NOSIGNAL);
#else
			int n = (int)send(c->socket, next.data() + at, (int)(next.size() - at), 0);
#endif
			if (n <= 0) {
				std::lock_guard<std::mutex> l(c->mutex);
				c->closing = true;
				c->queue.clear();
				break;
			}
			at += n;
		}
	}
	shutdown(c->socket, SD_BOTH); // the reader stops too
}

bool Server::handshake(Client &c)
{
	size_t end;
	while ((end = c.buffer.find("\r\n\r\n")) == std::string::npos)
		if (c.buffer.size() > 16384 || !c.receive())
			return false;
	std::string head = c.buffer.substr(0, end + 2);
	c.buffer.erase(0, end + 4);
	auto header = [&](const std::string &name) -> std::string {
		for (size_t at = head.find("\r\n"); at != std::string::npos && at + 2 < head.size(); at = head.find("\r\n", at + 2)) {
			size_t colon = head.find(':', at), line = head.find("\r\n", at + 2);
			if (colon == std::string::npos || colon > line || !same_text(head.substr(at + 2, colon - at - 2), name))
				continue;
			std::string v = head.substr(colon + 1, line - colon - 1);
			size_t from = v.find_first_not_of(' '), to = v.find_last_not_of(' ');
			return from == std::string::npos ? "" : v.substr(from, to - from + 1);
		}
		return "";
	};
	std::string key = header("Sec-WebSocket-Key");
	if (key.empty()) {
		c.push(-1, "HTTP/1.1 426 Upgrade Required\r\nConnection: close\r\nContent-Length: 0\r\n\r\n");
		return false;
	}
	std::string reply = "HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: " +
			    base64(sha1(key + "258EAFA5-E914-47DA-95CA-C5AB0DC85B11")) + "\r\n";
	if (header("Sec-WebSocket-Protocol").find("obswebsocket.json") != std::string::npos)
		reply += "Sec-WebSocket-Protocol: obswebsocket.json\r\n";
	c.push(-1, reply + "\r\n");
	c.challenge = base64(random_bytes(32));
	c.salt = base64(random_bytes(32));
	c.push(1, message_text(0, {{"obsWebSocketVersion", "5.6.0"},
				   {"rpcVersion", RPC_VERSION},
				   {"authentication", {{"challenge", c.challenge}, {"salt", c.salt}}}}));
	return true;
}

void Server::serve(const std::shared_ptr<Client> &c)
{
	std::string whole, part;
	int kind = 0;
	for (;;) {
		if (!c->read(part, 2))
			return;
		bool last = part[0] & 0x80;
		int opcode = part[0] & 15;
		uint64_t size = part[1] & 127;
		if (!(part[1] & 0x80))
			return c->hang_up(CLOSE_PROTOCOL, "Unmasked");
		if (size > 125) {
			std::string more;
			if (!c->read(more, size == 126 ? 2 : 8))
				return;
			size = 0;
			for (char b : more)
				size = size << 8 | (uint8_t)b;
		}
		if (size > MAX_MESSAGE || whole.size() + size > MAX_MESSAGE)
			return c->hang_up(CLOSE_TOO_BIG, "Too big");
		std::string mask;
		if (!c->read(mask, 4) || !c->read(part, (size_t)size))
			return;
		for (size_t i = 0; i < part.size(); i++)
			part[i] ^= mask[i % 4];
		if (opcode == 8) {
			c->push(8, part.substr(0, 2));
			return;
		}
		if (opcode == 9)
			c->push(10, part);
		if (opcode > 7)
			continue;
		if (opcode)
			kind = opcode;
		whole += part;
		if (!last)
			continue;
		if (kind != 1)
			return c->hang_up(CLOSE_NOT_TEXT, "Send JSON as text");
		if (!message(c, whole))
			return;
		whole.clear();
	}
}

bool Server::message(const std::shared_ptr<Client> &c, const std::string &text)
{
	auto refuse = [&](int code, const char *why) {
		c->hang_up(code, why);
		return false;
	};
	json m = json::parse(text, nullptr, false);
	if (!m.is_object() || !m.contains("op") || !m["op"].is_number_integer() || !m.contains("d") || !m["d"].is_object())
		return refuse(CLOSE_BAD_JSON, "Not a message");
	const json &d = m["d"];
	auto groups = [&] {
		auto e = d.find("eventSubscriptions");
		return e != d.end() && e->is_number_unsigned() ? e->get<uint32_t>() : (uint32_t)EVENT_ALL;
	};
	int op = m["op"];
	if (!c->ready) {
		if (op != 1)
			return refuse(CLOSE_NOT_IDENTIFIED, "Identify first");
		auto auth = d.find("authentication");
		std::string want = base64(sha256(base64(sha256(password + c->salt)) + c->challenge));
		if (auth == d.end() || !auth->is_string() || auth->get<std::string>() != want)
			return refuse(CLOSE_PASSWORD, "Authentication failed.");
		auto rpc = d.find("rpcVersion");
		if (rpc == d.end() || *rpc != RPC_VERSION)
			return refuse(CLOSE_VERSION, "Unknown rpcVersion");
		c->events = groups();
		c->push(1, message_text(2, {{"negotiatedRpcVersion", RPC_VERSION}}));
		c->ready = true;
		identified++;
		return true;
	}
	if (op == 1)
		return refuse(CLOSE_ALREADY, "Already identified");
	if (op == 3) {
		c->events = groups();
		c->push(1, message_text(2, {{"negotiatedRpcVersion", RPC_VERSION}}));
		return true;
	}
	if (op != 6)
		return refuse(CLOSE_OPCODE, "Unknown message");
	if (slow(d.value("requestType", json()).is_string() ? d["requestType"].get<std::string>() : "")) {
		workers++;
		std::thread([this, c, d] {
			answer(c, d);
			workers--;
		}).detach();
	} else {
		answer(c, d);
	}
	return true;
}

void Server::answer(const std::shared_ptr<Client> &c, const json &request)
{
	Result r;
	auto type = request.find("requestType");
	auto data = request.find("requestData");
	json none = json::object();
	try {
		if (type == request.end() || !type->is_string())
			r = {203, "Missing requestType", {}};
		else
			r = handler(c, *type, data != request.end() && data->is_object() ? *data : none);
	} catch (const json::exception &e) {
		r = {401, "A field has the wrong type", {}};
	} catch (const std::exception &e) {
		r = {GENERIC_ERROR, e.what(), {}};
	}
	json status = {{"result", r.code == OK_}, {"code", r.code}};
	if (!r.comment.empty())
		status["comment"] = r.comment;
	json d = {{"requestType", type != request.end() ? *type : json("")},
		  {"requestId", request.value("requestId", json(""))},
		  {"requestStatus", status}};
	if (r.data.is_object())
		d["responseData"] = r.data;
	c->push(1, message_text(7, d));
}

bool Server::wanted(uint32_t group) const
{
	std::lock_guard<std::mutex> l(mutex);
	return std::any_of(list.begin(), list.end(), [&](auto &c) { return c->ready && (c->events & group); });
}

void Server::send_event(const char *type, uint32_t group, const json &data)
{
	json d = {{"eventType", type}, {"eventIntent", group}};
	if (!data.is_null())
		d["eventData"] = data;
	std::string text = message_text(5, d);
	std::lock_guard<std::mutex> l(mutex);
	for (auto &c : list)
		if (c->ready && (c->events & group))
			c->push(1, text, group == EVENT_METERS ? MAX_METER_QUEUE : MAX_QUEUE);
}
