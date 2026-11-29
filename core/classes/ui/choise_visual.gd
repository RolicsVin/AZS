extends Control
class_name ChoiseVisual

signal choice_confirmed(index: int)

const CHOICE_FONT = preload("res://assets/fonts/FredokaOneCyrillic-Regular.ttf")

@export var choice_font_size: int = 8
@export_range(0.0, 3.0, 0.1) var confirmation_delay: float = 0.5

## Цвет и толщина окружности колеса вариантов.
@export var wheel_color: Color = Color.WHITE
@export_range(0.5, 8.0, 0.5) var wheel_width: float = 2.0

## Длина и толщина засечек.
@export_range(2.0, 24.0, 1.0) var tick_length: float = 10.0
@export_range(0.5, 8.0, 0.5) var tick_width: float = 2.0

var current_choice: int = -1
var locked: bool = false
var input_locked: bool = false

var _labels: Array[Label] = []
var _container: CircularContainer
var chooser: Control

var _generation: int = 0


func _ready() -> void:
	_container = get_node_or_null("CircularContainer") as CircularContainer
	chooser = get_node_or_null("Chooser") as Control


func setup(container: CircularContainer, font_size: int = 8) -> void:
	_container = container
	choice_font_size = font_size


## Создаёт подписи вариантов.
func display_choices(answers: Array[String]) -> void:
	clear()

	if _container == null:
		return

	locked = false
	input_locked = true
	current_choice = -1
	var generation := _generation
	_release_input_after_delay(generation)

	for answer in answers:
		var label := Label.new()

		label.text = answer
		label.add_theme_font_override("font", CHOICE_FONT)
		label.add_theme_font_size_override("font_size", choice_font_size)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.size = label.get_combined_minimum_size()

		_container.add_child(label)
		_labels.append(label)

		_add_underline(label)

	show()
	queue_redraw()


## Добавляет подчёркивание к подписи.
func _add_underline(label: Label) -> void:
	var underline := HSeparator.new()
	underline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_child(underline)


## Удаляет варианты и сбрасывает состояние.
func clear() -> void:
	_generation += 1

	for label in _labels:
		if is_instance_valid(label):
			label.queue_free()

	_labels.clear()

	current_choice = -1
	locked = false

	queue_redraw()


## Программно устанавливает выбранный вариант.
func set_selected(index: int) -> void:
	if _labels.is_empty():
		return

	index = clampi(index, 0, _labels.size() - 1)

	current_choice = index

	for i in range(_labels.size()):
		var label := _labels[i]

		if i == current_choice:
			label.modulate = Color.YELLOW
		else:
			label.modulate = Color.WHITE

	queue_redraw()


## Подтверждает текущий выбранный вариант.
func confirm() -> void:
	if input_locked or locked or current_choice < 0 or current_choice >= _labels.size():
		return

	locked = true
	var confirmed_index := current_choice
	var tween := create_tween()
	tween.set_parallel(true)

	for index in range(_labels.size()):
		var label := _labels[index]
		if index == confirmed_index:
			tween.tween_property(label, "scale", Vector2(1.12, 1.12), 0.18)
			tween.tween_property(label, "modulate:a", 0.0, 0.3).set_delay(0.18)
		else:
			tween.tween_property(label, "modulate:a", 0.0, 0.18)

	tween.finished.connect(func() -> void:
		choice_confirmed.emit(confirmed_index)
	)


## Обработка выбора варианта мышью.
func _process(_delta: float) -> void:
	if not visible or locked or input_locked or _labels.is_empty():
		return

	var mouse_position := get_global_mouse_position()
	var center := _container.get_global_rect().get_center()
	var direction := mouse_position - center

	if direction.length_squared() < 1.0:
		return

	if chooser != null:
		chooser.rotation = direction.angle()

		# Совмещаем точку вращения указателя с центром колеса.
		var chooser_parent := chooser.get_parent() as CanvasItem

		if chooser_parent != null:
			var center_in_parent := (
				chooser_parent.get_global_transform_with_canvas().affine_inverse()
				* center
			)

			chooser.pivot_offset = center_in_parent - chooser.position

	# Определяем сектор по направлению мыши.
	var circular_container := _container as CircularContainer

	if circular_container == null:
		return

	var pointer_angle := direction.angle()
	var selected_index := 0
	var smallest_angle := INF
	var count := _labels.size()

	var rotation_direction := (
		1.0 if circular_container.clockwise else -1.0
	)

	for index in range(count):
		var choice_angle := deg_to_rad(
			circular_container.start_angle +
			circular_container.rotation_offset +
			rotation_direction * (360.0 / count) * index
		)

		var angle_difference := absf(
			wrapf(choice_angle - pointer_angle, -PI, PI)
		)

		if angle_difference < smallest_angle:
			smallest_angle = angle_difference
			selected_index = index

	set_selected(selected_index)


## Рисует окружность колеса и засечки.
func _draw() -> void:
	if not visible or _container == null or _labels.is_empty():
		return

	var circular_container := _container as CircularContainer

	if circular_container == null:
		return

	var center := (
		get_global_transform_with_canvas().affine_inverse()
		* _container.get_global_rect().get_center()
	)

	var wheel_radius := circular_container.radius

	draw_arc(
		center,
		wheel_radius,
		0.0,
		TAU,
		128,
		wheel_color,
		wheel_width,
		true
	)

	var count := _labels.size()
	var direction := 1.0 if circular_container.clockwise else -1.0

	for index in range(count):
		var angle := deg_to_rad(
			circular_container.start_angle +
			circular_container.rotation_offset +
			direction * (360.0 / count) * index
		)

		var radial_direction := Vector2(cos(angle), sin(angle))

		var tick_start := center + radial_direction * (
			wheel_radius - tick_length * 0.5
		)

		var tick_end := center + radial_direction * (
			wheel_radius + tick_length * 0.5
		)

		draw_line(
			tick_start,
			tick_end,
			wheel_color,
			tick_width,
			true
		)


## Разблокирует управление после задержки.
func _release_input_after_delay(generation: int) -> void:
	if confirmation_delay <= 0.0:
		input_locked = false
		return

	await get_tree().create_timer(confirmation_delay).timeout

	if generation == _generation:
		input_locked = false
