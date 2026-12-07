
extends CanvasLayer

@export_category("Shader Animation")
@export var shader_rect: ColorRect
@export var animation_duration: float = 0.4

var paused: bool = false
var mode: int = 0
var transitioning: bool = false

var shader_material: ShaderMaterial
var shader_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	if is_instance_valid(shader_rect):
		shader_material = shader_rect.material as ShaderMaterial
		set_shader_progress(0.0)
		shader_rect.visible = false
	else:
		push_warning("Не назначен ColorRect в Shader Animation!")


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

	transitioning = true

	if is_instance_valid(shader_rect):
		shader_rect.visible = true
		set_shader_progress(0.0)

	animate_shader(1.0, _on_open_animation_finished)


func close_pause() -> void:
	if transitioning:
		return

	transitioning = true

	animate_shader(0.0, _on_close_animation_finished)


func animate_shader(target: float, callback: Callable) -> void:
	if not is_instance_valid(shader_material):
		callback.call()
		return

	if shader_tween and shader_tween.is_running():
		shader_tween.kill()

	shader_tween = create_tween()

	shader_tween.set_trans(Tween.TRANS_SINE)
	shader_tween.set_ease(Tween.EASE_IN_OUT)

	shader_tween.tween_method(
		set_shader_progress,
		get_shader_progress(),
		target,
		animation_duration
	)

	shader_tween.tween_callback(callback)


func set_shader_progress(value: float) -> void:
	if not is_instance_valid(shader_material):
		return

	shader_material.set_shader_parameter(
		"block_size",
		roundi(lerpf(2.0, 6.0, value))
	)

	shader_material.set_shader_parameter(
		"color_levels",
		roundi(lerpf(8.0, 12.0, value))
	)


func get_shader_progress() -> float:
	if not is_instance_valid(shader_material):
		return 0.0

	var block_value = shader_material.get_shader_parameter("block_size")

	return clampf((float(block_value) - 2.0) / 4.0, 0.0, 1.0)


func _on_open_animation_finished() -> void:
	transitioning = false


func _on_close_animation_finished() -> void:
	if mode == 1:
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	if is_instance_valid(shader_rect):
		shader_rect.visible = false

	visible = false
	get_tree().paused = false
	paused = false

	transitioning = false


func _on_resume_pressed() -> void:
	close_pause()


func _on_quit_pressed() -> void:
	if shader_tween and shader_tween.is_running():
		shader_tween.kill()

	get_tree().paused = false
	paused = false
	transitioning = false

	get_tree().change_scene_to_file("res://scenes/menu.tscn")


func _on_settings_pressed() -> void:
	$settings.show()


func _on_back_4_pressed() -> void:
	$settings.hide()
