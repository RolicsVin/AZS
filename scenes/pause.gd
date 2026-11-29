extends CanvasLayer

var paused: bool = false
var mode: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_delta: float) -> void:
	if not Input.is_action_just_pressed("ui_cancel"):
		return

	if not paused:
		mode = 1 if Input.mouse_mode == Input.MOUSE_MODE_HIDDEN else 0
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		visible = true
		get_tree().paused = true
		paused = true
	else:
		_close_pause()


func _close_pause() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if mode == 1 else Input.MOUSE_MODE_VISIBLE
	visible = false
	get_tree().paused = false
	paused = false


func _on_resume_pressed() -> void:
	_close_pause()


func _on_quit_pressed() -> void:
	get_tree().paused = false
	paused = false
	get_tree().change_scene_to_file("res://scenes/menu.tscn")


func _on_settings_pressed() -> void:
	$settings.show()


func _on_back_4_pressed() -> void:
	$settings.hide()
