## Единая точка изменения глобального игрового состояния.
class_name GameState extends Node

signal state_changed(money_delta: int, respect_delta: int)
signal fuel_changed(new_fuel: int)
signal world_flag_changed(flag_name: String, value: bool)
signal dialog_flag_changed(flag_name: String, value: bool)
signal decision_flag_changed(flag_name: String, value: bool)

const MAX_DELTA: int = 1000000 ## Максимальное по модулю изменение за одну операцию
const MAX_VALUE: int = 100000000 ## Предел значений денег, репутации и топлива

var money: int = 10 ## Текущее количество денег
var respect: int = 20 ## Текущая репутация
var fuel: int = 45 ## Текущий запас бензина

## Флаги общего состояния мира, не относящиеся к диалогам или решениям.
var world_flags: Dictionary[String, bool] = {}

## Флаги, устанавливаемые выбором реплики в диалоге.
var dialog_flags: Dictionary[String, bool] = {}

## Флаги, устанавливаемые только после фактического решения Accept/Deny.
var decision_flags: Dictionary[String, bool] = {}


var globalVolume = 50

var settings: Array = [
	0,       # Режим экрана
	0,       # Ширина
	0,       # Высота
	0,       # Качество графики
	0,       # Сглаживание
	1,       # Общая громкость
	0        # Громкость музыки
]


## Применяет изменения атомарно: либо все показатели обновляются, либо ни один.
func apply_delta(money_delta: int, respect_delta: int, fuel_delta: int = 0) -> bool:
	if absi(money_delta) > MAX_DELTA or absi(respect_delta) > MAX_DELTA or absi(fuel_delta) > MAX_DELTA:
		push_warning('GameState: операция отклонена — изменение превышает допустимый предел.')
		return false

	var next_money: int = money + money_delta ## Деньги после операции
	var next_respect: int = respect + respect_delta ## Репутация после операции
	var next_fuel: int = fuel + fuel_delta ## Запас топлива после операции

	if next_money < 0 or next_fuel < 0:
		push_warning('GameState: операция отклонена — деньги и топливо не могут стать отрицательными.')
		return false

	if next_money > MAX_VALUE or absi(next_respect) > MAX_VALUE or next_fuel > MAX_VALUE:
		push_warning('GameState: операция отклонена — значение выходит за допустимый предел.')
		return false

	money = next_money
	respect = next_respect
	fuel = next_fuel

	state_changed.emit(money_delta, respect_delta)

	if fuel_delta != 0:
		fuel_changed.emit(fuel)

	return true


## Возвращает значение флага общего состояния мира.
func get_flag(flag_name: String) -> bool:
	if flag_name.strip_edges().is_empty():
		return false

	return world_flags.get(flag_name, false)


## Устанавливает флаг общего состояния мира.
func set_flag(flag_name: String, value: bool) -> bool:
	return _set_typed_flag(world_flags, flag_name, value, world_flag_changed, "world")


## Возвращает значение флага, установленного выбором реплики.
func get_dialog_flag(flag_name: String) -> bool:
	if flag_name.strip_edges().is_empty():
		return false

	return dialog_flags.get(flag_name, false)


## Устанавливает флаг выбора реплики.
func set_dialog_flag(flag_name: String, value: bool) -> bool:
	return _set_typed_flag(dialog_flags, flag_name, value, dialog_flag_changed, "dialog")


## Возвращает значение флага фактического решения Accept/Deny.
func get_decision_flag(flag_name: String) -> bool:
	if flag_name.strip_edges().is_empty():
		return false

	return decision_flags.get(flag_name, false)


## Устанавливает флаг фактического решения.
func set_decision_flag(flag_name: String, value: bool) -> bool:
	return _set_typed_flag(decision_flags, flag_name, value, decision_flag_changed, "decision")


## Единая проверка и запись типизированных флагов.
func _set_typed_flag(
	storage: Dictionary,
	flag_name: String,
	value: bool,
	changed_signal: Signal,
	flag_type: String
) -> bool:
	if flag_name.strip_edges().is_empty():
		push_warning("GameState: имя %s-флага не может быть пустым." % flag_type)
		return false

	if storage.has(flag_name) and storage[flag_name] == value:
		return true

	storage[flag_name] = value
	changed_signal.emit(flag_name, value)

	return true


## Задаёт начальные значения и очищает историю мира для новой игры.
func reset(start_money: int = 0, start_respect: int = 0, start_fuel: int = 100) -> void:
	money = clampi(start_money, 0, MAX_VALUE)
	respect = clampi(start_respect, -MAX_VALUE, MAX_VALUE)
	fuel = clampi(start_fuel, 0, MAX_VALUE)

	world_flags.clear()
	dialog_flags.clear()
	decision_flags.clear()

	state_changed.emit(money, respect)
	fuel_changed.emit(fuel)


# Применяет параметры графики.
func apply_graphic(
	mode: int = 0,
	resolution1: int = 0,
	resolution2: int = 0,
	graphic: float = 1.0,
	anti_aliasing: int = 0
) -> void:

	match mode:
		0:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		1:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)

	DisplayServer.window_set_size(Vector2i(resolution1, resolution2))

	get_viewport().scaling_3d_scale = graphic

	match anti_aliasing:
		0:
			get_viewport().msaa_3d = Viewport.MSAA_4X
		1:
			get_viewport().msaa_3d = Viewport.MSAA_2X
		2:
			get_viewport().msaa_3d = Viewport.MSAA_DISABLED
