#include "lane_kernel.h"
#include "sight_kernel.h"
#include "walk_kernel.h"
#include "wall_kernel.h"

#include <gdextension_interface.h>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/godot.hpp>

using namespace godot;

static void initialize(ModuleInitializationLevel level) {
	if (level == MODULE_INITIALIZATION_LEVEL_SCENE) {
		GDREGISTER_CLASS(WallKernel);
		GDREGISTER_CLASS(WalkKernel);
		GDREGISTER_CLASS(LaneKernel);
		GDREGISTER_CLASS(SightKernel);
		GDREGISTER_CLASS(VisionKernel);
	}
}

static void terminate(ModuleInitializationLevel level) {}

extern "C" GDExtensionBool GDE_EXPORT relay_native_init(GDExtensionInterfaceGetProcAddress get_proc_address,
		GDExtensionClassLibraryPtr library, GDExtensionInitialization *init) {
	GDExtensionBinding::InitObject binding(get_proc_address, library, init);
	binding.register_initializer(initialize);
	binding.register_terminator(terminate);
	binding.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE);
	return binding.init();
}
