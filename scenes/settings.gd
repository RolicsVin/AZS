
extends Control


var anti_alasing: int = 0

@onready var mode: int = $Control/graphics/ScrollContainer/MarginContainer2/VBoxContainer/Control/OptionButton.get_selected_id()

var resolution1: int = 0
var resolution2: int = 0
var graphics: float = 0.0


func _ready() -> void:
	$Control/graphics/ScrollContainer/MarginContainer2/VBoxContainer/Control/OptionButton.select(Data.settings[0])
	$Control/graphics/ScrollContainer/MarginContainer2/VBoxContainer/Control2/OptionButton.select(Data.settings[1])
	$Control/graphics/ScrollContainer/MarginContainer2/VBoxContainer/Control3/OptionButton.select(Data.settings[2])
	$Control/graphics/ScrollContainer/MarginContainer2/VBoxContainer/Control4/OptionButton.select(Data.settings[3])


func _process(delta: float) -> void:
	$Control/audio/MarginContainer2/Control/VBoxContainer/Control/Label2.text = str($Control/audio/MarginContainer2/Control/VBoxContainer/Control/HSlider.value)
	$Control/audio/MarginContainer2/Control/VBoxContainer/Control2/Label2.text = str($Control/audio/MarginContainer2/Control/VBoxContainer/Control2/HSlider.value)

	Data.globalVolume = $Control/audio/MarginContainer2/Control/VBoxContainer/Control/HSlider.value

	mode = $Control/graphics/ScrollContainer/MarginContainer2/VBoxContainer/Control/OptionButton.get_selected_id()

	match $Control/graphics/ScrollContainer/MarginContainer2/VBoxContainer/Control2/OptionButton.get_selected_id():
		0:
			resolution1 = 2560
			resolution2 = 1440
		1:
			resolution1 = 1920
			resolution2 = 1080
		2:
			resolution1 = 1600
			resolution2 = 900
		3:
			resolution1 = 1280
			resolution2 = 720

	match $Control/graphics/ScrollContainer/MarginContainer2/VBoxContainer/Control3/OptionButton.get_selected_id():
		0: # Высокое
			graphics = 1.0
			get_viewport().scaling_3d_scale = 1.0

		1: # Среднее
			graphics = 0.8
			get_viewport().scaling_3d_scale = 0.8

		2: # Низкое
			graphics = 0.6
			get_viewport().scaling_3d_scale = 0.6

	anti_alasing = $Control/graphics/ScrollContainer/MarginContainer2/VBoxContainer/Control4/OptionButton.get_selected_id()


func _on_back_pressed() -> void:
	var tween = create_tween().set_trans(Tween.TRANS_CIRC)
	tween.tween_property($Control, "global_position", Vector2(8, 8), 0.5)


func _on_back_2_pressed() -> void:
	var tween = create_tween().set_trans(Tween.TRANS_CIRC)
	tween.tween_property($Control, "global_position", Vector2(-1155, 0), 0.5)


func _on_about_pressed() -> void:
	var tween = create_tween().set_trans(Tween.TRANS_CIRC)
	tween.tween_property($Control, "global_position", Vector2(-2310, 0), 0.5)


func _on_back_3_pressed() -> void:
	Data.apply_graphic(mode, resolution1, resolution2, graphics, anti_alasing)

	Data.settings = [
		mode,
		$Control/graphics/ScrollContainer/MarginContainer2/VBoxContainer/Control2/OptionButton.get_selected_id(),
		$Control/graphics/ScrollContainer/MarginContainer2/VBoxContainer/Control3/OptionButton.get_selected_id(),
		$Control/graphics/ScrollContainer/MarginContainer2/VBoxContainer/Control4/OptionButton.get_selected_id(),
		$Control/audio/MarginContainer2/Control/VBoxContainer/Control/HSlider.value,
		$Control/audio/MarginContainer2/Control/VBoxContainer/Control2/HSlider.value
	]
