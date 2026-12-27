#!/bin/sh
# Builds the Windows engine and packs it with the parts of OBS Studio it needs
# into build/RelayEngine/ and build/RelayEngine.zip.
# Needs MinGW-w64 13 or newer, CMake, NASM, curl, unzip, zip and git.
set -e
cd "$(dirname "$0")"
OBS=33.0.3
OBS_SUM=18a68c325adbda6f6082d5281021a8d1e35a6432842800618e8690b71925c107
JSON=v3.11.3
JSON_SUM=9bea4c8066ef4a1c206b2be5a36302f8926f7fdc6087af5d20b417d0cf103ea6
STB=21866938dc8288aec83f31bb02e655a0d3847cd7
STB_SUM=5d89edc8bffd848f3e138b2a1dbec67aadbed591894bde16ade7c83dc233af9b
JPEG=3.2.2
JPEG_SUM=6d47c2b56790451c118a7a5d6a905c7a0f0ca51ba7adeaf5321f576d95ed385a
CROSS=x86_64-w64-mingw32
mkdir -p build/get
get() { # file, sum, address
	[ -f "build/get/$1" ] || curl -fsSL --retry 5 --retry-all-errors -o "build/get/$1" "$3"
	echo "$2  build/get/$1" | sha256sum -c --quiet || { rm "build/get/$1"; exit 1; }
}
get obs.zip $OBS_SUM https://github.com/obsproject/obs-studio/releases/download/$OBS/OBS-Studio-$OBS-Windows-x64.zip
mkdir -p build/include/nlohmann
get json.hpp $JSON_SUM https://raw.githubusercontent.com/nlohmann/json/$JSON/single_include/nlohmann/json.hpp
get stb_image_write.h $STB_SUM https://raw.githubusercontent.com/nothings/stb/$STB/stb_image_write.h
cp build/get/json.hpp build/include/nlohmann/
cp build/get/stb_image_write.h build/include/
: > build/include/obsconfig.h # OBS's own build makes this one; the engine needs nothing from it
[ -d build/obs-src ] || git -c advice.detachedHead=false clone -q --depth 1 -b $OBS https://github.com/obsproject/obs-studio.git build/obs-src

# A library for the linker, made from the DLL's own list of functions.
if [ ! -f build/libobs.dll.a ]; then
	unzip -q -o -j build/get/obs.zip bin/64bit/obs.dll -d build
	{ echo "LIBRARY obs.dll"; echo EXPORTS; $CROSS-objdump -p build/obs.dll | awk '/\[Ordinal\/Name Pointer\] Table/{on=1;next} on&&/\[ *[0-9]+\]/{print "\t" $NF}'; } > build/obs.def
	$CROSS-dlltool -d build/obs.def -l build/libobs.dll.a
fi
windows="-DCMAKE_BUILD_TYPE=Release -DCMAKE_SYSTEM_NAME=Windows -DCMAKE_SYSTEM_PROCESSOR=x86_64 -DCMAKE_C_COMPILER=$CROSS-gcc -DCMAKE_CXX_COMPILER=$CROSS-g++ -DCMAKE_RC_COMPILER=$CROSS-windres"

# Packs live pictures several times faster than plain C does.
get jpeg.tar.gz $JPEG_SUM https://github.com/libjpeg-turbo/libjpeg-turbo/releases/download/$JPEG/libjpeg-turbo-$JPEG.tar.gz
if [ ! -f build/include/turbojpeg.h ]; then
	tar -xzf build/get/jpeg.tar.gz -C build
	cmake -S build/libjpeg-turbo-$JPEG -B build/jpeg $windows -DCMAKE_INSTALL_PREFIX="$PWD/build/jpeg/out" -DENABLE_SHARED=OFF -DREQUIRE_SIMD=ON -DWITH_TOOLS=OFF -DWITH_TESTS=OFF >/dev/null
	cmake --build build/jpeg --parallel --target turbojpeg-static
	cp build/libjpeg-turbo-$JPEG/src/turbojpeg.h build/include/
fi
cmake -S . -B build/windows $windows -DJPEG_LIBRARY="$PWD/build/jpeg/libturbojpeg.a" \
	-DOBS_INCLUDE="$PWD/build/obs-src/libobs" -DOBS_LIBRARY="$PWD/build/libobs.dll.a" -DLIBRARIES_INCLUDE="$PWD/build/include" >/dev/null
cmake --build build/windows --parallel

# OBS's own files, without its window, its debug files, other languages and the
# plugins the engine leaves out. Web pages need Qt6Core, Qt6Gui and Qt6Widgets.
rm -rf build/RelayEngine build/RelayEngine.zip
mkdir -p build/RelayEngine
unzip -q build/get/obs.zip 'data/libobs/*' 'bin/64bit/*.dll' bin/64bit/obs-ffmpeg-mux.exe bin/64bit/obs-nvenc-test.exe \
	'core/image-source/*' 'core/obs-browser/*' 'core/obs-ffmpeg/*' 'core/obs-filters/*' 'core/obs-nvenc/*' 'core/obs-outputs/*' 'core/obs-text/*' \
	'core/obs-transitions/*' 'core/obs-x264/*' 'core/rtmp-services/*' 'core/win-capture/*' 'core/win-dshow/*' 'core/win-wasapi/*' \
	-x '*.pdb' '*/locale/[a-df-z]*' '*/locale/e[a-mo-z]*' '*/locales/[a-df-z]*' '*/locales/e[a-mo-z]*' '*/locales/en-GB*' \
	'bin/64bit/iconengines/*' 'bin/64bit/imageformats/*' 'bin/64bit/platforms/*' 'bin/64bit/styles/*' bin/64bit/Qt6Network.dll bin/64bit/Qt6Svg.dll \
	bin/64bit/Qt6Xml.dll bin/64bit/datachannel.dll bin/64bit/obs-scripting.dll bin/64bit/lua51.dll bin/64bit/libobs-opengl.dll -d build/RelayEngine
cp build/windows/RelayEngine.exe build/RelayEngine/bin/64bit/
$CROSS-strip build/RelayEngine/bin/64bit/RelayEngine.exe
# The license wants the source to be found: the engine's, and OBS's at its version.
cp LICENSE build/RelayEngine/LICENSE.txt
printf 'The Relay Streaming Engine %s\r\n\r\nBuilt on OBS Studio %s, https://github.com/obsproject/obs-studio/tree/%s\r\nEngine source: https://github.com/ryanhowpage/MOBA-Prototype, tools/stream_engine\r\nBoth are under the GNU General Public License, version 2 or later (LICENSE.txt).\r\nThis software is based in part on the work of the Independent JPEG Group (libjpeg-turbo %s, https://libjpeg-turbo.org).\r\n' \
	"$(sed -n 's/.*ENGINE_VERSION = "\(.*\)";/\1/p' src/requests.cpp)" $OBS $OBS $JPEG > build/RelayEngine/ABOUT.txt
(cd build && zip -q -r RelayEngine.zip RelayEngine)
du -sh build/RelayEngine build/RelayEngine.zip
