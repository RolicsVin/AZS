## Элемент последовательности, который приостанавливает её до явного вызова next().
class_name Pause extends Node

## Вызывается один раз при запуске паузы.
signal start
## Внутренний сигнал завершения паузы для Sequence/Game.
signal next_requested

@export var id: String = "" ## Уникальный идентификатор паузы в пределах Work.
@export var anim: String = "" ## Имя анимации, запускаемой при начале паузы.

var _is_active: bool = false


## Активирует паузу и сообщает подписчикам о её начале.
func begin() -> void:
	if _is_active:
		return

	_is_active = true
	start.emit()


## Завершает активную паузу. Повторный вызов безопасен.
func next() -> void:
	if not _is_active:
		return

	_is_active = false
	next_requested.emit()


## Проверяет конфигурацию элемента перед запуском Work.
func validate_configuration() -> bool:
	if id.strip_edges().is_empty():
		push_warning("Pause '%s': не задан id." % name)
		return false
	return true
