## Рабочая смена: последовательность NodePath машин/пауз и ресурсов Event.
class_name Work extends Node3D

@export var anim_name: String ## Имя анимации смены
@export var sequence: Array[Variant] = [] ## Последовательность: NodePath узлов Car/Pause и ресурсов Event

var event_gap_min: int = 2 ## Минимум машин до вставки события после решения
var event_gap_max: int = 3 ## Максимум машин до вставки события после решения


func _ready() -> void:
	# Копируем последовательность: вставки не должны менять общий ресурс сцены.
	sequence = sequence.duplicate()

	# Work принимает запросы на добавление событий и автомобилей от своих машин.
	for child in get_children():
		if child is Car:
			if not child.event_requested.is_connected(_on_car_event_requested):
				child.event_requested.connect(_on_car_event_requested.bind(child))
			if not child.sequence_extension_requested.is_connected(_on_car_sequence_extension_requested):
				child.sequence_extension_requested.connect(_on_car_sequence_extension_requested)
			if not child.end_event_requested.is_connected(_on_car_end_event_requested):
				child.end_event_requested.connect(_on_car_end_event_requested.bind(child))


func _on_car_event_requested(event: Event, car: Car) -> void:
	add_event_after(car, event)


func _on_car_sequence_extension_requested(cars_by_offset: Dictionary, source_car: Car) -> void:
	insert_cars_after(source_car, cars_by_offset)

## Вставляет сюжетное событие перед последним элементом последовательности.
func _on_car_end_event_requested(event: Event, _source_car: Car) -> void:
	if event == null or not event.validate_configuration():
		return
	var insertion_index: int = maxi(sequence.size() - 1, 0)
	insert_event_at(insertion_index, event)


func get_sequence_item(index: int) -> Variant:
	if index < 0 or index >= sequence.size():
		return null
	var item: Variant = sequence[index]
	if item is NodePath:
		if item.is_empty():
			return null
		return get_node_or_null(item)
	return item


## Проверяет последовательность до запуска смены.
func validate_sequence() -> bool:
	var valid := true
	var pause_ids: Dictionary = {}
	for index in range(sequence.size()):
		var item: Variant = get_sequence_item(index)
		if item is Car:
			if not item.validate_configuration():
				valid = false
		elif item is Event:
			if not item.validate_configuration():
				valid = false
		elif item is Pause:
			if not item.validate_configuration():
				valid = false
			var pause_id: String = item.id.strip_edges()
			if pause_ids.has(pause_id):
				push_warning("Work '%s': повторяется id паузы '%s'." % [name, pause_id])
				valid = false
			else:
				pause_ids[pause_id] = true
		elif item == null:
			push_warning("Work '%s': элемент #%d не найден или пуст." % [name, index])
			valid = false
		else:
			push_warning("Work '%s': неподдерживаемый элемент #%d." % [name, index])
			valid = false
	return valid


## Вставляет событие в последовательность по индексу; -1 или индекс за концом — в конец.
func insert_event_at(index: int, event: Event) -> bool:
	if event == null or not event.validate_configuration():
		return false
	if index < -1:
		push_warning('Work «%s»: недопустимый индекс вставки %d.' % [name, index])
		return false
	if index == -1 or index >= sequence.size():
		sequence.append(event)
	else:
		sequence.insert(index, event)
	return true


## Добавляет автомобили относительно позиции исходной машины в текущей последовательности.
## Положительные ключи считаются от исходной машины, отрицательные — от правого края.
## Значения одного ключа вставляются в порядке массива.
func insert_cars_after(source_car: Car, cars_by_offset: Dictionary) -> bool:
	if source_car == null or not is_instance_valid(source_car):
		push_warning("Work '%s': исходный автомобиль отсутствует." % name)
		return false
	if cars_by_offset.is_empty():
		return true

	var source_index: int = sequence.find(get_path_to(source_car))
	if source_index == -1:
		push_warning("Work '%s': исходная машина '%s' отсутствует в sequence." % [name, source_car.name])
		return false

	var original_size: int = sequence.size()
	var insertions: Array[Dictionary] = []
	for key in cars_by_offset.keys():
		if typeof(key) != TYPE_INT or int(key) == 0:
			push_warning("Work '%s': ключ смещения должен быть целым числом, кроме 0." % name)
			continue

		var offset: int = int(key)
		var target_index: int
		if offset > 0:
			# Положительное смещение: прежнее поведение относительно source_car.
			target_index = mini(source_index + offset, original_size)
		else:
			# -1 — конец, -2 — перед последним элементом и т. д.
			target_index = clampi(original_size + offset + 1, 0, original_size)

		insertions.append({
			"offset": offset,
			"target_index": target_index,
			"cars": cars_by_offset[key]
		})

	# Сначала обрабатываем меньшие индексы. Это позволяет учитывать сдвиги
	# от предыдущих вставок, не меняя исходные точки отсчёта.
	insertions.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["target_index"] == b["target_index"]:
			return a["offset"] < b["offset"]
		return a["target_index"] < b["target_index"]
	)

	var inserted_count := 0
	var inserted_any := false
	for insertion in insertions:
		var offset: int = insertion["offset"]
		var cars: Variant = insertion["cars"]
		if not cars is Array:
			push_warning("Work '%s': значение для смещения %d должно быть массивом Car." % [name, offset])
			continue

		var insert_index: int = int(insertion["target_index"]) + inserted_count
		for candidate in cars:
			if not candidate is Car or not is_instance_valid(candidate):
				push_warning("Work '%s': пропущен некорректный элемент для смещения %d." % [name, offset])
				continue
			if candidate.get_parent() != self:
				push_warning("Work '%s': Car '%s' должен быть дочерним узлом Work." % [name, candidate.name])
				continue
			if not candidate.validate_configuration():
				push_warning("Work '%s': Car '%s' имеет некорректную конфигурацию." % [name, candidate.name])
				continue

			var car_path: NodePath = get_path_to(candidate)
			if sequence.has(car_path):
				push_warning("Work '%s': Car '%s' уже присутствует в sequence." % [name, candidate.name])
				continue

			sequence.insert(insert_index, car_path)
			insert_index += 1
			inserted_count += 1
			inserted_any = true

	return inserted_any


## Вставляет событие после нескольких следующих машин (диапазон задаётся event_gap_min/max).
func add_event_after(node: Node, event: Event) -> bool:
	if node == null or event == null or not event.validate_configuration():
		return false
	var start_index: int = sequence.find(get_path_to(node))
	if start_index == -1:
		push_warning("Work '%s': машина '%s' отсутствует в sequence." % [name, node.name])
		return false
	var cars_to_skip: int = randi_range(event_gap_min, maxi(event_gap_min, event_gap_max))
	var cars_found: int = 0
	var insert_index: int = start_index
	for index in range(start_index + 1, sequence.size()):
		var item: Variant = get_sequence_item(index)
		if item is Car:
			cars_found += 1
			insert_index = index
			if cars_found >= cars_to_skip:
				break
	sequence.insert(insert_index + 1, event)
	return true
