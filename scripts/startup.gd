extends Control

const MOVEMENT_MAP := preload("res://scenes/movement_map.tscn")


func _ready() -> void:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var content := VBoxContainer.new()
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 12)
	center.add_child(content)

	var title := Label.new()
	title.text = str(ProjectSettings.get_setting("application/config/name", "OPE PocketGD"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	content.add_child(title)

	var version := Label.new()
	version.text = "v%s" % ProjectSettings.get_setting("application/config/version", "0.1.0")
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	version.add_theme_font_size_override("font_size", 22)
	content.add_child(version)

	var credit := Label.new()
	credit.text = "Powered by Godot"
	credit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	credit.add_theme_font_size_override("font_size", 14)
	content.add_child(credit)

	await get_tree().create_timer(1.25).timeout
	get_tree().change_scene_to_packed(MOVEMENT_MAP)
