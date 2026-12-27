#include "util.h"

#include <cstdlib>
#include <stdexcept>

#ifdef _WIN32
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <bcrypt.h>
#else
#include <sys/random.h>
#endif

static uint32_t rol(uint32_t v, int n) { return v << n | v >> (32 - n); }
static uint32_t ror(uint32_t v, int n) { return v >> n | v << (32 - n); }

// Both hashes take the message in 64-byte blocks with its length at the end.
static std::string padded(const std::string &data)
{
	std::string m = data + '\x80';
	while (m.size() % 64 != 56)
		m += '\0';
	uint64_t bits = (uint64_t)data.size() * 8;
	for (int i = 7; i >= 0; i--)
		m += (char)(bits >> (i * 8));
	return m;
}

static uint32_t word(const std::string &m, size_t at)
{
	auto b = [&](size_t i) { return (uint32_t)(uint8_t)m[at + i]; };
	return b(0) << 24 | b(1) << 16 | b(2) << 8 | b(3);
}

static std::string bytes(const uint32_t *h, int n)
{
	std::string out;
	for (int i = 0; i < n * 4; i++)
		out += (char)(h[i / 4] >> (24 - i % 4 * 8));
	return out;
}

std::string sha1(const std::string &data)
{
	uint32_t h[5] = {0x67452301, 0xEFCDAB89, 0x98BADCFE, 0x10325476, 0xC3D2E1F0};
	std::string m = padded(data);
	for (size_t at = 0; at < m.size(); at += 64) {
		uint32_t w[80];
		for (int i = 0; i < 80; i++)
			w[i] = i < 16 ? word(m, at + i * 4) : rol(w[i - 3] ^ w[i - 8] ^ w[i - 14] ^ w[i - 16], 1);
		uint32_t a = h[0], b = h[1], c = h[2], d = h[3], e = h[4];
		for (int i = 0; i < 80; i++) {
			uint32_t f, k;
			if (i < 20)
				f = (b & c) | (~b & d), k = 0x5A827999;
			else if (i < 40)
				f = b ^ c ^ d, k = 0x6ED9EBA1;
			else if (i < 60)
				f = (b & c) | (b & d) | (c & d), k = 0x8F1BBCDC;
			else
				f = b ^ c ^ d, k = 0xCA62C1D6;
			uint32_t t = rol(a, 5) + f + e + k + w[i];
			e = d, d = c, c = rol(b, 30), b = a, a = t;
		}
		h[0] += a, h[1] += b, h[2] += c, h[3] += d, h[4] += e;
	}
	return bytes(h, 5);
}

std::string sha256(const std::string &data)
{
	static const uint32_t k[64] = {
		0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
		0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
		0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
		0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
		0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
		0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
		0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
		0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2};
	uint32_t h[8] = {0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19};
	std::string m = padded(data);
	for (size_t at = 0; at < m.size(); at += 64) {
		uint32_t w[64], v[8];
		for (int i = 0; i < 64; i++) {
			if (i < 16) {
				w[i] = word(m, at + i * 4);
				continue;
			}
			uint32_t a = w[i - 15], b = w[i - 2];
			w[i] = w[i - 16] + (ror(a, 7) ^ ror(a, 18) ^ a >> 3) + w[i - 7] + (ror(b, 17) ^ ror(b, 19) ^ b >> 10);
		}
		memcpy(v, h, sizeof v);
		for (int i = 0; i < 64; i++) {
			uint32_t t1 = v[7] + (ror(v[4], 6) ^ ror(v[4], 11) ^ ror(v[4], 25)) + ((v[4] & v[5]) ^ (~v[4] & v[6])) + k[i] + w[i];
			uint32_t t2 = (ror(v[0], 2) ^ ror(v[0], 13) ^ ror(v[0], 22)) + ((v[0] & v[1]) ^ (v[0] & v[2]) ^ (v[1] & v[2]));
			memmove(v + 1, v, 7 * sizeof v[0]);
			v[4] += t1;
			v[0] = t1 + t2;
		}
		for (int i = 0; i < 8; i++)
			h[i] += v[i];
	}
	return bytes(h, 8);
}

std::string base64(const std::string &data)
{
	static const char set[] = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
	std::string out;
	out.reserve(data.size() * 4 / 3 + 4);
	for (size_t i = 0; i < data.size(); i += 3) {
		uint32_t v = 0;
		for (size_t j = 0; j < 3; j++)
			v = v << 8 | (i + j < data.size() ? (uint8_t)data[i + j] : 0);
		for (size_t j = 0; j < 4; j++)
			out += i + j <= data.size() ? set[v >> (18 - j * 6) & 63] : '=';
	}
	return out;
}

std::string random_bytes(size_t n)
{
	std::string out(n, '\0');
#ifdef _WIN32
	bool ok = BCryptGenRandom(nullptr, (PUCHAR)&out[0], (ULONG)n, BCRYPT_USE_SYSTEM_PREFERRED_RNG) == 0;
#else
	bool ok = getrandom(&out[0], n, 0) == (ssize_t)n;
#endif
	if (!ok)
		throw std::runtime_error("no random numbers from the system");
	return out;
}

std::string random_text(size_t n)
{
	static const char set[] = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_";
	std::string out = random_bytes(n);
	for (char &c : out)
		c = set[(uint8_t)c % 64];
	return out;
}

bool same_text(const std::string &a, const std::string &b)
{
	if (a.size() != b.size())
		return false;
	for (size_t i = 0; i < a.size(); i++)
		if (tolower((unsigned char)a[i]) != tolower((unsigned char)b[i]))
			return false;
	return true;
}
