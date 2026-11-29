## Условие выбора альтернативного стартового диалога персонажа.
class_name StartDialogRule extends Resource

enum FlagSource { DIALOG, DECISION, WORLD }

@export var flag_name: String ## Флаг, который проверяется
@export var expected_value: bool = true ## Ожидаемое значение флага
@export var dialog_name: String ## Диалог, запускаемый при выполнении условия
@export_enum("Dialog", "Decision", "World") var flag_source: int = FlagSource.DIALOG


## Проверяет обязательные поля и наличие целевого диалога у персонажа.
func validate_configuration(dialog_names: Dictionary) -> bool:
	if flag_name.strip_edges().is_empty():
		push_warning("StartDialogRule: не задано имя флага.")
		return false
	if dialog_name.strip_edges().is_empty() or not dialog_names.has(dialog_name):
		push_warning("StartDialogRule: целевой диалог '%s' не найден." % dialog_name)
		return false
	if flag_source < FlagSource.DIALOG or flag_source > FlagSource.WORLD:
		push_warning("StartDialogRule: неизвестный источник флага.")
		return false
	return true


## Проверяет условие в соответствующем хранилище GameState.
func matches(game_state: GameState) -> bool:
	if game_state == null:
		return false
	var actual_value: bool
	match flag_source:
		FlagSource.DIALOG:
			actual_value = game_state.get_dialog_flag(flag_name)
		FlagSource.DECISION:
			actual_value = game_state.get_decision_flag(flag_name)
		FlagSource.WORLD:
			actual_value = game_state.get_flag(flag_name)
	return actual_value == expected_value
