## Главный координатор: связывает системы и реагирует на игровые события.
extends Node3D

const ENDING_FUEL_SCENE: String = "res://scenes/endings/ending_fuel.tscn"
const ENDING_MONEY_SCENE: String = "res://scenes/endings/ending_money.tscn"
const ENDING_REPUTATION_SCENE: String = "res://scenes/endings/ending_reputation.tscn"

## Рабочие смены в порядке их прохождения.
@export var works: Array[Work]
## Путь к JSON-файлу внешнего игрового контента.
@export_file('*.json') var content_path: String = 'res://content/content.json' ## Файл контента
## Основная панель игрового интерфейса.
@export var ui: Control
## Узел отображения резюме текущего посетителя.
@export var resume: Node3D
## Панель публикаций посетителя в социальных сетях.
@export var web: Panel
## Панель отображения текста игрового события.
@export var event_panel: Control
## Узел диалоговой системы.
@export var dialog: Control
## Кнопка возврата из дополнительной панели.
@export var back_button: Button
## Проигрыватель анимаций смен и событий.
@export var anim: AnimationPlayer
## Полноэкранный слой затемнения при переходе между сменами.
@export var transition_overlay: ColorRect
## Продолжительность затемнения и появления сцены в секундах.
@export_range(0.0, 3.0, 0.1) var transition_duration: float = 0.5

## Пороговые значения и отдельные сцены трёх финалов.
@export_group("Endings")
@export_range(1, 100000000, 1) var money_ending_threshold: int = 10000
@export_range(1, 100000000, 1) var respect_ending_threshold: int = 100
@export var rich_ending_scene: PackedScene = preload("res://scenes/endings/ending_rich.tscn")
@export var respect_ending_scene: PackedScene = preload("res://scenes/endings/ending_respect.tscn")
@export var failure_ending_scene: PackedScene = preload("res://scenes/endings/ending_failure.tscn")

## Кнопка согласия на запрос посетителя.
@onready var accert_button: AreaButon = $Buttons/Accert
## Кнопка отказа на запрос посетителя.
@onready var deny_button: AreaButon = $Buttons/Deny

## Посетитель, с которым игрок взаимодействует в данный момент.
var current_car: Car
## Пауза, которая сейчас удерживает последовательность.
var current_pause: Pause
## Ожидает ли игра продолжения после показа события.
var waiting_for_event: bool = false
## Флаг всей цепочки диалога; блокирует решения до dialog_finished.
var dialog_session_active: bool = false

## Контроллер порядка смен и элементов.
var sequence_controller: SequenceController
## Сервис определения финала по итоговым показателям.
var endings: Endings
## Контроллер отображения интерфейса.
var ui_controller: UIController
## Сервис обработки решений игрока.
var decision_service: DecisionService
## Сервис проверки и применения эффекта события.
var event_service: EventService
## Контроллер обработки и отображения событий.
var event_controller: EventController
## Компонент применения внешнего контента к сменам.
var content_applier: ContentApplier
## Единое хранилище игрового состояния; Autoload Data.
var game_state: GameState
## Результат загрузки и проверки внешнего контента.
var content_report: ContentBundle
## Ожидает ли завершения перехода снятие слоя затемнения.
var transition_pending: bool = false
## Защищает переход к концовке от повторного запуска.
var ending_started: bool = false


## Инициализирует игровые системы, связывает интерфейс и диалоги, проверяет смены и запускает последовательность.
func _ready() -> void:
	# Отключил ContentLoader
	# Раскоментировать, чтобы вернуть загрузку
	# Контент загружается до запуска систем: вставки должны попасть в смены заранее
	#content_report = ContentLoader.new().load_file(content_path)
	#_log_content_report(content_report)

	game_state = Data
	endings = Endings.new()

	# Отключил ContentLoader
	# Раскоментировать, чтобы вернуть загрузку
	#game_state.reset(content_report.start_money, content_report.start_respect)
	#if content_report.transition_duration >= 0.0:
		#transition_duration = content_report.transition_duration

	#content_applier = ContentApplier.new()
	#for message in content_applier.apply(content_report, works):
		#push_warning('Контент: %s' % message)

	sequence_controller = SequenceController.new()
	sequence_controller.setup(works)

	ui_controller = UIController.new()
	ui_controller.setup(_build_ui_bindings())

	decision_service = DecisionService.new()
	event_service = EventService.new()
	event_controller = EventController.new()
	event_controller.setup(event_service, ui_controller)

	ui_controller.set_decision_buttons_enabled(false)

	if is_instance_valid(transition_overlay):
		transition_overlay.modulate.a = 0.0
		transition_overlay.hide()

	if dialog != null and dialog.has_signal("dialog_finished"):
		var callback := Callable(self, "_on_dialog_finished")
		if not dialog.is_connected("dialog_finished", callback):
			dialog.connect("dialog_finished", callback)
	if dialog != null and dialog.has_signal("respect_reward_requested"):
		var reward_callback := Callable(self, "_on_dialog_respect_reward_requested")
		if not dialog.is_connected("respect_reward_requested", reward_callback):
			dialog.connect("respect_reward_requested", reward_callback)
	if dialog != null and dialog.has_signal("money_reward_requested"):
		var money_callback := Callable(self, "_on_dialog_money_reward_requested")
		if not dialog.is_connected("money_reward_requested", money_callback):
			dialog.connect("money_reward_requested", money_callback)
	if dialog != null and dialog.has_signal("dialog_flag_requested"):
		var flag_callback := Callable(self, "_on_dialog_flag_requested")
		if not dialog.is_connected("dialog_flag_requested", flag_callback):
			dialog.connect("dialog_flag_requested", flag_callback)

	for work in works:
		if work == null:
			push_warning("Game: обнаружен пустой Work.")
		else:
			work.validate_sequence()

	next()


## Собирает ссылки на узлы интерфейса: единственное место, знающее пути в сцене
func _build_ui_bindings() -> UIBindings:
	var bindings: UIBindings = UIBindings.new()
	bindings.main_ui = ui
	bindings.resume = resume
	bindings.web = web
	bindings.event_panel = event_panel
	bindings.dialog = dialog
	bindings.back_button = back_button
	bindings.event_card = get_node_or_null('UI/Panel') as Control
	bindings.event_label = get_node_or_null('UI/Panel/Label') as Label
	bindings.event_continue_button = get_node_or_null('UI/Button') as Control
	bindings.end_label = get_node_or_null('UI/Label') as Control
	if accert_button != null:
		bindings.decision_buttons.append(accert_button)
	if deny_button != null:
		bindings.decision_buttons.append(deny_button)
	return bindings


## Выводит в журнал итог загрузки контента и все найденные проблемы
func _log_content_report(bundle: ContentBundle) -> void:
	for message in bundle.errors:
		push_warning('Контент: %s' % message)
	print(
		'Контент: загружен=%s, событий=%d, вставок=%d, проблем=%d'
		% [bundle.is_loaded, bundle.events.size(), bundle.insertions.size(), bundle.errors.size()]
	)


## Запрашивает следующий элемент у SequenceController и передаёт его нужной системе.
func next() -> void:
	ui_controller.set_decision_buttons_enabled(false)
	current_car = null
	waiting_for_event = false

	while true:
		var entry: SequenceEntry = sequence_controller.take_next()
		event_panel.hide()

		if entry.finished:
			if transition_pending:
				await _fade_from_black()
				transition_pending = false
			end_game()
			return

		var work: Work = entry.work
		if entry.changed_work:
			await _fade_to_black()
			transition_pending = true

		if entry.entered_work and is_instance_valid(anim) and not work.anim_name.is_empty():
			anim.play(work.anim_name)

		var item: Variant = entry.item

		if item is Car:
			current_car = item as Car
			if not current_car.validate_configuration():
				current_car = null
				continue
			current_car.start()
			setup(current_car)
			if transition_pending:
				await _fade_from_black()
				transition_pending = false
			return

		if item is Event:
			var event := item as Event
			var previous_fuel: int = game_state.fuel
			var previous_money: int = game_state.money
			var previous_respect: int = game_state.respect
			if event_controller.process_event(event, game_state):
				if _check_game_over(previous_fuel, previous_money, previous_respect):
					return
				if is_instance_valid(anim) and anim.has_animation(event.anim_name):
					anim.play(event.anim_name)
				waiting_for_event = true
				if transition_pending:
					await _fade_from_black()
					transition_pending = false
				return
			continue

		if item is Pause:
			var pause := item as Pause
			if not pause.validate_configuration():
				continue
			if is_instance_valid(anim) and not pause.anim.is_empty() and anim.has_animation(pause.anim):
				anim.play(pause.anim)
			if transition_pending:
				await _fade_from_black()
				transition_pending = false

			current_pause = pause
			var pause_callback := Callable(self, "_on_pause_next_requested").bind(pause)
			if not pause.next_requested.is_connected(pause_callback):
				pause.next_requested.connect(pause_callback, CONNECT_ONE_SHOT)
			pause.begin()
			return

		push_warning(
			"Game: пропущен некорректный элемент #%d смены '%s'." %
			[int(entry.item_index), work.name]
		)


## Продолжает последовательность после завершения активной паузы.
func _on_pause_next_requested(pause: Pause) -> void:
	if current_pause != pause:
		return
	current_pause = null
	next()


## Плавно закрывает сцену чёрным слоем перед переходом между сменами.
func _fade_to_black() -> void:
	if not is_instance_valid(transition_overlay):
		return
	transition_overlay.show()
	transition_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var tween := create_tween()
	tween.tween_property(transition_overlay, "modulate:a", 1.0, transition_duration)
	await tween.finished


## Плавно убирает чёрный слой после завершения перехода.
func _fade_from_black() -> void:
	if not is_instance_valid(transition_overlay):
		return
	var tween := create_tween()
	tween.tween_property(transition_overlay, "modulate:a", 0.0, transition_duration)
	await tween.finished
	transition_overlay.hide()
	transition_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE


## Передаёт данные посетителя в UIController для отображения резюме.
func setup(car: Car) -> void:
	ui_controller.show_car_resume(car)


## Обрабатывает согласие игрока, если диалог не блокирует решение и активна соответствующая кнопка.
func accert() -> void:
	$Dialog/CollisionShape3D.disabled = true
	if _dialog_blocks_decisions() or current_car == null or not current_car.decision_enabled or not accert_button.active:
		return
	var previous_fuel: int = game_state.fuel
	var previous_money: int = game_state.money
	var previous_respect: int = game_state.respect
	if decision_service.apply_decision(current_car, true, game_state):
		if _check_game_over(previous_fuel, previous_money, previous_respect):
			return
		next()


## Обрабатывает отказ игрока, если диалог не блокирует решение и активна соответствующая кнопка.
func deny() -> void:
	$Dialog/CollisionShape3D.disabled = true
	if _dialog_blocks_decisions() or current_car == null or not current_car.decision_enabled or not deny_button.active:
		return
	var previous_fuel: int = game_state.fuel
	var previous_money: int = game_state.money
	var previous_respect: int = game_state.respect
	if decision_service.apply_decision(current_car, false, game_state):
		if _check_game_over(previous_fuel, previous_money, previous_respect):
			return
		next()


## Открывает публикации текущего посетителя через UIController.
func open_web() -> void:
	if current_car == null:
		return
	ui_controller.open_social_networks(current_car)


## Запускает диалог текущего посетителя с учётом истории решений.
func start_dialog() -> void:
	if dialog_session_active or current_car == null or current_car.character == null:
		return
	if not current_car.character.validate_configuration():
		return

	# Блокировка действует на всю цепочку: LinearDialog -> Choise -> LinearDialog.
	dialog_session_active = true
	ui_controller.set_decision_buttons_enabled(false)
	ui_controller.prepare_dialog()

	var initial_dialog: String = current_car.get_start_dialog(game_state)
	if not dialog.start_dialog(current_car.get_character(), initial_dialog):
		# Не разблокируем кнопки, если Dialog уже выполняет другую цепочку.
		if dialog.get("is_active") != true:
			dialog_session_active = false
			ui_controller.set_decision_buttons_enabled(true)


## Применяет награду выбранного варианта через единое хранилище игрового состояния.
func _on_dialog_respect_reward_requested(respect_delta: int) -> void:
	if game_state == null:
		push_warning("Game: не задано хранилище игрового состояния.")
		return
	game_state.apply_delta(0, respect_delta)

## Применяет денежное последствие выбранной реплики и проверяет условие поражения.
func _on_dialog_money_reward_requested(money_delta: int) -> void:
	if game_state == null:
		push_warning("Game: не задано хранилище игрового состояния.")
		return
	var previous_fuel: int = game_state.fuel
	var previous_money: int = game_state.money
	var previous_respect: int = game_state.respect
	if game_state.apply_delta(money_delta, 0):
		_check_game_over(previous_fuel, previous_money, previous_respect)


## Сохраняет флаг, возникший из выбора реплики, отдельно от фактических решений.
func _on_dialog_flag_requested(flag_name: String, value: bool) -> void:
	if game_state == null:
		push_warning("Game: не задано хранилище игрового состояния.")
		return
	game_state.set_dialog_flag(flag_name, value)


## Обрабатывает завершение диалоговой цепочки и возвращает доступность решений.
func _on_dialog_finished() -> void:
	if not dialog_session_active:
		return

	dialog_session_active = false
	if current_car != null and not current_car.decision_enabled:
		var finished_car: Car = current_car
		ui_controller.hide_for_continue()
		await finished_car.leave_scene()
		next()
		return
	player_continue()
	ui_controller.set_decision_buttons_enabled(current_car != null and current_car.decision_enabled and not waiting_for_event)


## Проверяет признаки активного диалога, при которых решения должны быть заблокированы.
func _dialog_blocks_decisions() -> bool:
	return dialog_session_active or (
		is_instance_valid(dialog) and
		(dialog.get("is_active") == true or dialog.get("is_waiting_for_choice") == true)
	)


## Закрывает экран события или дополнительную панель и продолжает последовательность.
func player_continue() -> void:
	ui_controller.hide_for_continue()
	if waiting_for_event:
		waiting_for_event = false
		next()


## Завершает игровой цикл и передаёт UIController управление финальным экраном.
func end_game() -> void:
	current_car = null
	if ending_started:
		return

	var ending_id: String = endings.determine(
		game_state.money,
		game_state.respect,
		money_ending_threshold,
		respect_ending_threshold
	)
	var ending_scene: PackedScene
	match ending_id:
		Endings.RICH:
			ending_scene = rich_ending_scene
		Endings.RESPECT:
			ending_scene = respect_ending_scene
		_:
			ending_scene = failure_ending_scene

	if not _open_ending_packed(ending_scene, ending_id):
		ui_controller.show_end_screen()


## Проверяет, какой ресурс закончился после последней операции, и открывает соответствующую концовку.
func _check_game_over(previous_fuel: int, previous_money: int, previous_respect: int) -> bool:
	if ending_started:
		return true
	if previous_fuel > 0 and game_state.fuel <= 0:
		return _open_ending(ENDING_FUEL_SCENE)
	if previous_money > 0 and game_state.money <= 0:
		return _open_ending(ENDING_MONEY_SCENE)
	if previous_respect > 0 and game_state.respect <= 0:
		return _open_ending(ENDING_REPUTATION_SCENE)
	return false


## Загружает отдельную сцену концовки; false возвращается при ошибке загрузки.
func _open_ending(scene_path: String) -> bool:
	if ending_started:
		return true

	ending_started = true
	var error: Error = get_tree().change_scene_to_file(scene_path)
	if error != OK:
		ending_started = false
		push_error("Game: не удалось открыть концовку '%s'. Код ошибки: %d" % [scene_path, error])
		return false
	return true


## Загружает отдельную PackedScene выбранного финала.
func _open_ending_packed(ending_scene: PackedScene, ending_id: String) -> bool:
	if ending_started:
		return true
	if ending_scene == null:
		push_error("Game: для концовки '%s' не назначена сцена." % ending_id)
		return false

	ending_started = true
	var error: Error = get_tree().change_scene_to_packed(ending_scene)
	if error != OK:
		ending_started = false
		push_error("Game: не удалось открыть концовку '%s'. Код ошибки: %d" % [ending_id, error])
		return false
	return true
