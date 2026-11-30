## Игровой объект посетителя. Отвечает за анимацию и постановку связанного события.
class_name Car extends Node3D

signal event_requested(event: Event)
signal end_event_requested(event: Event)
signal sequence_extension_requested(cars_by_offset: Dictionary, source_car: Car)

@export var character: Character
@export var anim: AnimationPlayer
@export var decision_enabled: bool = true ## Отключает кнопки выдачи/отказа для сюжетных повторных встреч

@export_group("Sequence Extension")

## Автомобили, добавляемые после согласия. Ключ — смещение от текущего автомобиля.
@export var accert_cars: Dictionary[int, Array] = {}

## Автомобили, добавляемые после отказа. Ключ — смещение от текущего автомобиля.
@export var deny_cars: Dictionary[int, Array] = {}

@export_group("Money and respect")
@export var given_money: int = 10
@export var given_respect_min: int = 10
@export var given_respect_max: int = 15

@export_group("Fuel")
@export_range(0, 1000000, 1) var fuel_cost: int = 10 ## Количество бензина, расходуемое при согласии


func start() -> void:
	show()
	if is_instance_valid(anim) and anim.has_animation("start"):
		anim.play("start")
		await get_tree().create_timer(3).timeout
		$"../../Dialog/CollisionShape3D".disabled = false


## Завершает сюжетную встречу: проигрывает отъезд и скрывает автомобиль.
func leave_scene() -> void:
	if is_instance_valid(anim) and anim.has_animation("deny"):
		anim.play("deny")
		await anim.animation_finished
	hide()


func validate_configuration() -> bool:
	if character == null:
		push_warning("Car '%s': не назначен Character." % name)
		return false
	if given_money < 0:
		push_warning("Car '%s': некорректный диапазон денег." % name)
		return false
	if given_respect_min < 0 or given_respect_max < given_respect_min:
		push_warning("Car '%s': некорректный диапазон репутации." % name)
		return false
	if fuel_cost < 0:
		push_warning("Car '%s': расход топлива не может быть отрицательным." % name)
		return false
	return true


## Возвращает эффект без изменения состояния; null — данные машины некорректны
func calculate_decision(accepted: bool) -> DecisionEffect:
	if not validate_configuration():
		return null
	if accepted:
		return DecisionEffect.new(
			given_money,
			randi_range(given_respect_min, given_respect_max)
		)
	return DecisionEffect.new(0, -randi_range(given_respect_min, given_respect_max))


## Вызывается после успешного применения эффекта системы решений.
func play_decision(accepted: bool) -> void:
	if is_instance_valid(anim):
		var animation_name := "accept" if accepted else "deny"
		if anim.has_animation(animation_name):
			anim.play(animation_name)
	var events: Array[Event] = character.accert_events if accepted else character.deny_events
	_add_random_event(events)
	if not accepted:
		_add_random_end_event(character.deny_events_at_end)

	var cars_by_offset: Dictionary = accert_cars if accepted else deny_cars
	var resolved_cars: Dictionary = _resolve_cars_by_offset(cars_by_offset)
	if not resolved_cars.is_empty():
		sequence_extension_requested.emit(resolved_cars, self)


## Добавляет случайное событие отказа перед последним элементом смены.
func _add_random_end_event(events: Array[Event]) -> void:
	if events.is_empty():
		return
	var event: Event = events.pick_random()
	if event == null or not event.validate_configuration():
		return
	end_event_requested.emit(event)


## Преобразует сохранённые NodePath в ссылки на соседние Car-узлы.
func _resolve_cars_by_offset(cars_by_offset: Dictionary) -> Dictionary:
	var resolved: Dictionary = {}
	for offset in cars_by_offset:
		var cars: Array = []
		var candidates: Variant = cars_by_offset[offset]
		if not candidates is Array:
			continue
		for candidate in candidates:
			var car: Car
			if candidate is Car:
				car = candidate
			elif candidate is NodePath and get_parent() != null:
				car = get_parent().get_node_or_null(candidate) as Car
			if is_instance_valid(car):
				cars.append(car)
		if not cars.is_empty():
			resolved[offset] = cars
	return resolved


func _add_random_event(events: Array[Event]) -> void:
	if events.is_empty():
		return
	var event: Event = events.pick_random()
	if event == null or not event.validate_configuration():
		return
	event_requested.emit(event)


func get_resume() -> String:
	return character.resume if character != null else ""


func get_social_networks() -> Array[String]:
	return character.social_networks if character != null else []


func get_character() -> Character:
	return character


## Возвращает стартовый диалог персонажа с учётом истории решений.
func get_start_dialog(game_state: GameState) -> String:
	return character.get_start_dialog(game_state) if character != null else ""
