extends Container
class_name CircularContainer

## Радиус расположения подписей.
@export_range(0.0, 1000.0, 1.0)
var radius: float = 150.0:
	set(value):
		radius = value
		queue_sort()

## Расстояние между окружностью и ближайшим краем подписи.
@export_range(0.0, 100.0, 1.0)
var label_gap: float = 12.0:
	set(value):
		label_gap = value
		queue_sort()

## Начальный угол в градусах.
@export_range(-360.0, 360.0, 1.0)
var start_angle: float = -90.0:
	set(value):
		start_angle = value
		queue_sort()

## Смещение всех подписей по окружности.
@export_range(-360.0, 360.0, 1.0)
var rotation_offset: float = 0.0:
	set(value):
		rotation_offset = value
		queue_sort()

## Направление расположения вариантов.
@export var clockwise: bool = true:
	set(value):
		clockwise = value
		queue_sort()


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		_sort_children()


func _sort_children() -> void:
	var children: Array[Control] = []

	for child in get_children():
		if child is Control and not child.is_set_as_top_level():
			children.append(child)

	var count := children.size()

	if count == 0:
		return

	var center := size * 0.5
	var direction := 1.0 if clockwise else -1.0

	for i in range(count):
		var child := children[i]

		# Учитываем реальный размер подписи.
		child.size = child.get_combined_minimum_size()

		var angle := deg_to_rad(
			start_angle + rotation_offset +
			direction * (360.0 / count) * i
		)

		var radial_direction := Vector2(cos(angle), sin(angle))
		var anchor := center + radial_direction * radius

		# Подпись располагается снаружи окружности.
		var label_x := anchor.x + label_gap

		if radial_direction.x < 0.0:
			label_x = anchor.x - label_gap - child.size.x

		var position := Vector2(
			label_x,
			anchor.y - child.size.y * 0.5
		)

		fit_child_in_rect(
			child,
			Rect2(position, child.size)
		)


func _notification_resized() -> void:
	queue_sort()
