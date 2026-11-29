## Применяет решения игрока, не связывая Car с глобальным состоянием.
class_name DecisionService extends RefCounted


## Применяет решение по машине; false — состояние не изменено.
func apply_decision(car: Car, accepted: bool, game_state: GameState) -> bool:
	if car == null or not is_instance_valid(car):
		push_warning("DecisionService: машина отсутствует.")
		return false
	if game_state == null:
		push_warning("DecisionService: не передано хранилище состояния.")
		return false
	var effect: DecisionEffect = car.calculate_decision(accepted) ## Рассчитанные изменения
	if effect == null:
		return false
	var fuel_delta: int = -mini(car.fuel_cost, game_state.fuel) if accepted else 0 ## Расход топлива при выдаче бензина
	if not game_state.apply_delta(effect.money, effect.respect, fuel_delta):
		return false

	# Флаг записывается только после успешного применения игрового эффекта.
	var flag_name: String = car.get_character().get_decision_flag_name(accepted)
	if not flag_name.is_empty():
		game_state.set_decision_flag(flag_name, true)

	car.play_decision(accepted)
	return true
