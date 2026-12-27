#include "preview.h"

#include <algorithm>
#include <cstring>

#include <graphics/vec4.h>
#include <turbojpeg.h>

std::string jpeg(const uint8_t *rgba, uint32_t line, uint32_t width, uint32_t height, int quality)
{
	static thread_local std::unique_ptr<void, int (*)(tjhandle)> tool(tjInitCompress(), tjDestroy);
	std::string file(tjBufSize((int)width, (int)height, TJSAMP_420), 0);
	auto to = (unsigned char *)&file[0];
	unsigned long size = (unsigned long)file.size();
	if (!tool || tjCompress2(tool.get(), rgba, (int)width, (int)line, (int)height, TJPF_RGBX, &to, &size, TJSAMP_420, quality, TJFLAG_NOREALLOC) != 0)
		return "";
	file.resize(size);
	return file;
}

struct Previews::View {
	std::weak_ptr<Link> link;
	const Link *key;
	obs_weak_source_t *source; // null for the program
	uint32_t width, fps;
	int quality;

	// Only touched on the graphics thread, or once nothing else knows the view.
	gs_texrender_t *render = nullptr;
	struct Stage {
		gs_stagesurf_t *surface = nullptr;
		uint64_t since = 0; // the frame it was drawn in, 0 when free
	} stages[3];
	uint32_t cx = 0, cy = 0;
	uint64_t due = 0;

	// Guarded by the owner's mutex: a picture on its way to the packer.
	std::vector<uint8_t> pixels;
	uint32_t pixels_cx = 0, pixels_cy = 0;
	bool full = false, packing = false;

	void free_surfaces()
	{
		for (auto &s : stages) {
			gs_stagesurface_destroy(s.surface);
			s = {};
		}
	}
	~View()
	{
		obs_enter_graphics();
		free_surfaces();
		gs_texrender_destroy(render);
		obs_leave_graphics();
		obs_weak_source_release(source);
	}
};

Previews::~Previews()
{
	std::unique_lock<std::mutex> c(control);
	if (hooked)
		obs_remove_main_rendered_callback(drawn, this);
	std::vector<std::shared_ptr<View>> last;
	{
		std::lock_guard<std::mutex> l(mutex);
		closing = true;
		last.swap(views);
	}
	wake.notify_all();
	if (packer.joinable())
		packer.join();
	for (auto &v : last)
		drop(std::move(v));
}

void Previews::start(const std::shared_ptr<Link> &link, obs_source_t *source, uint32_t width, uint32_t fps, int quality)
{
	auto v = std::make_shared<View>();
	v->link = link;
	v->key = link.get();
	v->source = source ? obs_source_get_weak_source(source) : nullptr;
	v->width = width;
	v->fps = fps;
	v->quality = quality;
	if (source)
		obs_source_inc_showing(source); // a webcam may only run while it shows

	std::lock_guard<std::mutex> c(control);
	std::shared_ptr<View> before;
	{
		std::lock_guard<std::mutex> l(mutex);
		before = take_out(link.get());
		views.push_back(v);
	}
	drop(std::move(before));
	if (!packer.joinable())
		packer = std::thread([this] { pack(); });
	if (!hooked)
		obs_add_main_rendered_callback(drawn, this);
	hooked = true;
}

void Previews::stop(const Link *link)
{
	std::lock_guard<std::mutex> c(control);
	std::shared_ptr<View> v;
	bool none;
	{
		std::lock_guard<std::mutex> l(mutex);
		v = take_out(link);
		none = views.empty();
	}
	if (hooked && none) {
		obs_remove_main_rendered_callback(drawn, this);
		hooked = false;
	}
	drop(std::move(v));
}

std::shared_ptr<Previews::View> Previews::take_out(const Link *link)
{
	auto at = std::find_if(views.begin(), views.end(), [&](auto &v) { return v->key == link; });
	if (at == views.end())
		return nullptr;
	auto v = *at;
	views.erase(at);
	return v;
}

// Not under the mutex, which OBS's graphics thread waits for.
void Previews::drop(std::shared_ptr<View> v)
{
	if (!v || !v->source)
		return;
	if (obs_source_t *s = obs_weak_source_get_source(v->source)) {
		obs_source_dec_showing(s);
		obs_source_release(s);
	}
}

void Previews::drawn(void *param)
{
	auto p = (Previews *)param;
	std::lock_guard<std::mutex> l(p->mutex);
	uint64_t now = obs_get_video_frame_time();
	if (now == p->last_time)
		return;
	p->last_time = now;
	p->frame++;
	for (auto &v : p->views) {
		p->fetch(*v);
		p->draw(*v, now);
	}
}

void Previews::draw(View &v, uint64_t now)
{
	uint64_t every = 1000000000ull / v.fps, tick = obs_get_frame_interval_ns();
	if (now + tick / 2 < v.due)
		return;
	auto link = v.link.lock();
	auto stage = std::find_if(std::begin(v.stages), std::end(v.stages), [](auto &s) { return !s.since; });
	if (!link || !link->hungry() || stage == std::end(v.stages))
		return; // the program at the other end is behind: a later frame will do

	obs_source_t *s = v.source ? obs_weak_source_get_source(v.source) : nullptr;
	gs_texture_t *whole = v.source ? nullptr : obs_get_main_texture();
	if (s && obs_source_removed(s)) { // a scene off the air may hold it a while longer
		obs_source_release(s);
		return;
	}
	uint32_t from_cx = s ? obs_source_get_width(s) : whole ? gs_texture_get_width(whole) : 0;
	uint32_t from_cy = s ? obs_source_get_height(s) : whole ? gs_texture_get_height(whole) : 0;
	if (from_cx && from_cy) {
		uint32_t cx = std::min(v.width, from_cx), cy = std::max(1u, (uint32_t)((uint64_t)cx * from_cy / from_cx));
		if (cx != v.cx || cy != v.cy) {
			v.free_surfaces();
			v.cx = cx, v.cy = cy;
			stage = std::begin(v.stages);
		}
		if (!v.render)
			v.render = gs_texrender_create(GS_RGBA, GS_ZS_NONE);
		if (!stage->surface)
			stage->surface = gs_stagesurface_create(cx, cy, GS_RGBA);
		gs_texrender_reset(v.render);
		if (stage->surface && gs_texrender_begin(v.render, cx, cy)) {
			vec4 clear;
			vec4_zero(&clear);
			gs_clear(GS_CLEAR_COLOR, &clear, 0.f, 0);
			gs_ortho(0.f, (float)from_cx, 0.f, (float)from_cy, -100.f, 100.f);
			if (s) {
				gs_blend_state_push();
				gs_blend_function(GS_BLEND_ONE, GS_BLEND_ZERO);
				obs_source_video_render(s);
				gs_blend_state_pop();
			} else {
				obs_render_main_texture_src_color_only();
			}
			gs_texrender_end(v.render);
			gs_stage_texture(stage->surface, gs_texrender_get_texture(v.render));
			stage->since = frame;
		}
		v.due = v.due + every > now ? v.due + every : now + every;
	}
	obs_source_release(s);
}

void Previews::fetch(View &v)
{
	for (auto &s : v.stages) {
		if (!s.since || frame - s.since < 2)
			continue;
		uint8_t *data;
		uint32_t line;
		if (!v.packing && gs_stagesurface_map(s.surface, &data, &line)) {
			v.pixels.resize((size_t)v.cx * v.cy * 4);
			for (uint32_t y = 0; y < v.cy; y++)
				memcpy(&v.pixels[(size_t)y * v.cx * 4], data + (size_t)y * line, (size_t)v.cx * 4);
			gs_stagesurface_unmap(s.surface);
			v.pixels_cx = v.cx, v.pixels_cy = v.cy;
			v.full = true;
			wake.notify_one();
		}
		s.since = 0;
	}
}

// Turns pictures into JPEGs and hands them to the links.
void Previews::pack()
{
	std::unique_lock<std::mutex> l(mutex);
	size_t next = 0; // takes turns
	while (!closing) {
		std::shared_ptr<View> v;
		for (size_t i = 0; i < views.size() && !v; i++)
			if (views[(next + i) % views.size()]->full) {
				v = views[(next + i) % views.size()];
				next = (next + i + 1) % views.size();
			}
		if (!v) {
			wake.wait(l);
			continue;
		}
		v->full = false, v->packing = true;
		l.unlock();
		std::string file = jpeg(v->pixels.data(), v->pixels_cx * 4, v->pixels_cx, v->pixels_cy, v->quality);
		l.lock();
		v->packing = false;
		bool wanted = std::find(views.begin(), views.end(), v) != views.end();
		if (wanted && !file.empty())
			if (auto link = v->link.lock())
				link->picture(file);
		// Frees the view when it was the last to know it, which needs the graphics.
		l.unlock();
		v.reset();
		l.lock();
	}
}
