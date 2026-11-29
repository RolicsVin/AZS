extends CanvasLayer

var paused = false
var mode = 0

func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("ui_cancel"):
		if not paused:
			if Input.mouse_mode == Input.MOUSE_MODE_HIDDEN:
				mode = 1
			else:
				mode = 0

			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			visible = true
			get_tree().paused = true
			paused = true

		else:
			if mode == 1:
				Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
			else:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

			visible = false
			get_tree().paused = false
			paused = false


func _on_resume_pressed() -> void:
	if mode == 1:
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN

	visible = false
	get_tree().paused = false
	paused = false


func _on_quit_pressed() -> void:
	get_tree().paused = false
	paused = false
	get_tree().change_scene_to_file("res://scenes/menu.tscn")


func _on_settings_pressed() -> void:
	$settings.show()


func _on_back_4_pressed() -> void:
	$settings.hide()
