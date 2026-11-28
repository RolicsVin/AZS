## Размещает свои дочерние узлы по кругу.
@tool
class_name CircularContainer extends Container

## Максимальный радиус окружности. Фактический радиус подстраивается под размер контейнера.
@export_range(0.0, 2000.0, 1.0, "or_greater")
var radius: float = 100.0:
	set(value):
		radius = value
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
		if child is Control and not child.top_level and not child.is_queued_for_deletion():
			children.append(child)

	var count := children.size()
	if count == 0:
		return

	var center := size / 2.0
	var direction := 1.0 if clockwise else -1.0

	# Учитываем реальные минимальные размеры подписей, чтобы они не выходили
	# за границы контейнера при любом количестве вариантов.
	var max_child_width := 0.0
	var max_child_height := 0.0
	for child in children:
		var minimum_size := child.get_combined_minimum_size()
		max_child_width = maxf(max_child_width, minimum_size.x)
		max_child_height = maxf(max_child_height, minimum_size.y)

	var available_radius_x := maxf(0.0, (size.x - max_child_width) * 0.5)
	var available_radius_y := maxf(0.0, (size.y - max_child_height) * 0.5)
	var actual_radius := minf(radius, minf(available_radius_x, available_radius_y))

	for i in range(count):
		var child := children[i]
		var child_size := child.get_combined_minimum_size()

		var angle := deg_to_rad(
			start_angle + rotation_offset +
			direction * (360.0 / count) * i
		)

		var position := center + Vector2(cos(angle), sin(angle)) * actual_radius
		position -= child_size * 0.5

		fit_child_in_rect(child, Rect2(position, child_size))


func _notification_resized() -> void:
	queue_sort()
