#pragma once
// Live pictures for the app: what goes out, or one source such as a webcam, as
// JPEGs at a steady pace. Made to run beside a match and a stream: a picture is
// drawn with the scene it shows, fetched from the graphics card two frames
// later so that nothing waits for it, and packed on a thread of its own.
#include <atomic>
#include <condition_variable>
#include <memory>
#include <mutex>
#include <string>
#include <thread>
#include <vector>

#include <obs.h>

#include "server.h"

std::string jpeg(const uint8_t *rgba, uint32_t line, uint32_t width, uint32_t height, int quality); // "" when it fails

class Previews {
public:
	~Previews();

	// Sends pictures over the link until stop(), in place of what it got
	// before. No source means the program: what viewers see, fades included.
	void start(const std::shared_ptr<Link> &link, obs_source_t *source, uint32_t width, uint32_t fps, int quality);
	void stop(const Link *link);

private:
	struct View;
	static void drawn(void *param); // on OBS's graphics thread, after each frame
	void draw(View &v, uint64_t now);
	void fetch(View &v);
	void pack();
	std::shared_ptr<View> take_out(const Link *link);
	void drop(std::shared_ptr<View> v);

	std::mutex control; // held by start and stop, never by OBS's threads
	bool hooked = false;
	std::thread packer;

	std::mutex mutex; // guards the rest
	std::vector<std::shared_ptr<View>> views;
	uint64_t frame = 0, last_time = 0;
	std::condition_variable wake;
	bool closing = false;
};
