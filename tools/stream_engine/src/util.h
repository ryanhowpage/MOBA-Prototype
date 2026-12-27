#pragma once
// Small helpers: hashing for the WebSocket handshake and password, random text.
#include <cstdint>
#include <cstring>
#include <string>
#include <vector>

std::string sha1(const std::string &data);
std::string sha256(const std::string &data);
std::string base64(const std::string &data);
// n random bytes from the operating system.
std::string random_bytes(size_t n);
// n letters and digits that are safe in a file and on a command line.
std::string random_text(size_t n);
// ASCII only, for names of encoders and the like.
bool same_text(const std::string &a, const std::string &b);
