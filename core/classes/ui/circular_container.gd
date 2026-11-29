## Размещает свои дочерние узлы по кругу.
@tool
class_name CircularContainer extends Container

## Радиус окружности.
@export_range(0.0, 2000.0, 1.0, "or_greater")
var radius: float = 100.0:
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

## Дополнительное вращение всей окружности.
@export_range(-360.0, 360.0, 1.0)
var rotation_offset: float = 0.0:
	set(value):
		rotation_offset = value
		queue_sort()

## Распределять элементы по часовой стрелке.
@export
var clockwise: bool = true:
	set(value):
		clockwise = value
		queue_sort()


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		_arrange_children()


func _arrange_children() -> void:
	var children: Array[Control] = []

	for child in get_children():
		if child is Control and not child.top_level:
			children.append(child)

	var count := children.size()
	if count == 0:
		return

	var center := size / 2.0
	var direction := 1.0 if clockwise else -1.0

	for i in range(count):
		var child := children[i]
		# Container должен учитывать реальный размер текста, а не размер
		# Control до первого прохода сортировки.
		child.size = child.get_combined_minimum_size()

		var angle := deg_to_rad(
			start_angle + rotation_offset +
			direction * (360.0 / count) * i
		)
		var radial_direction := Vector2(cos(angle), sin(angle))
		var anchor := center + radial_direction * radius

		# Подпись целиком располагается снаружи окружности:
		# справа от неё для правых секторов и слева для левых.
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
