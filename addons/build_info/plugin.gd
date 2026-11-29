@tool
extends EditorPlugin
## Registers the export plugin that writes res://build_info.cfg into every
## export with the commit it was built from (see core/build_info.gd).

var _export: EditorExportPlugin


func _enter_tree() -> void:
	_export = preload("res://addons/build_info/export_plugin.gd").new()
	add_export_plugin(_export)


func _exit_tree() -> void:
	remove_export_plugin(_export)
	_export = null
