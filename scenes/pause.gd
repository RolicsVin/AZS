
extends CanvasLayer

var paused: bool = false
var mode: int = 0
var transitioning: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("ui_cancel"):
		if transitioning:
			return

		if not paused:
			open_pause()
		else:
			close_pause()


func open_pause() -> void:
	if transitioning:
		return

	if Input.mouse_mode == Input.MOUSE_MODE_HIDDEN:
		mode = 1
	else:
		mode = 0

	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	visible = true
	get_tree().paused = true
	paused = true

	transitioning = false


func close_pause() -> void:
	if transitioning:
		return

	transitioning = true
	_on_close_animation_finished()


func _on_close_animation_finished() -> void:
	if mode == 1:
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	visible = false
	get_tree().paused = false
	paused = false

	transitioning = false


func _on_resume_pressed() -> void:
	close_pause()


func _on_quit_pressed() -> void:
	get_tree().paused = false
	paused = false
	transitioning = false

	get_tree().change_scene_to_file("res://scenes/menu.tscn")


func _on_settings_pressed() -> void:
	$settings.show()


func _on_back_4_pressed() -> void:
	$settings.hide()
