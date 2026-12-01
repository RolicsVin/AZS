
extends Control

@export var pages: Array[MarginContainer] = []
@export var camera: Camera3D 

var current_page: int = 0


func _ready() -> void:
	if pages.is_empty():
		push_warning("Массив pages пуст!")
		return

	current_page = 0
	update_pages()


func open_notes() -> void:
	visible = true

	if is_instance_valid(camera):
		camera.camera_enabled = false

	update_pages()


func close_notes() -> void:
	visible = false

	if is_instance_valid(camera):
		camera.camera_enabled = true


func _process(delta: float) -> void:
	if pages.is_empty():
		return

	var a = 0.2 if current_page == 0 else 1.0
	var b = 0.2 if current_page == pages.size() - 1 else 1.0

	var button1 = $PanelContainer/Control/HBoxContainer/Button
	var button2 = $PanelContainer/Control/HBoxContainer/Button2

	var color1 = button1.get_theme_color("font_color")
	var color2 = button2.get_theme_color("font_color")

	color1.a = lerp(color1.a, a, delta * 5)
	color2.a = lerp(color2.a, b, delta * 5)

	button1.add_theme_color_override("font_color", color1)
	button1.add_theme_color_override("font_hover_color", color1)
	button1.add_theme_color_override("font_pressed_color", color1)

	button2.add_theme_color_override("font_color", color2)
	button2.add_theme_color_override("font_hover_color", color2)
	button2.add_theme_color_override("font_pressed_color", color2)


func _on_button_pressed() -> void:
	if current_page > 0:
		current_page -= 1
		update_pages()


func _on_button_2_pressed() -> void:
	if current_page < pages.size() - 1:
		current_page += 1
		update_pages()


func update_pages() -> void:
	if pages.is_empty():
		return

	current_page = clampi(current_page, 0, pages.size() - 1)

	for i in range(pages.size()):
		if pages[i] != null:
			pages[i].visible = (i == current_page)
