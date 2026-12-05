class_name YardBusiness
extends Node
## The business levels in the yard (docs/business-levels.md): feeds the
## lifetime counters, answers the goal conditions from the yard's state, keeps
## the gate sign and the business sheet current and carries out the level-up.
## The scene shows the feedback (toast, sound, Scrappy) through the signals.

## Goals newly met: worth a one-time hint.
signal ready_hint
## The HUD button lights up while a level-up is possible.
signal ready_changed(ready: bool)
signal levelled_up(level: int)
## A level-up attempt failed (message key for the toast).
signal refused(message_key: String)

@export var levels: BusinessLevels
@export var panel: Control
@export var sign: YardSign

var progress: BusinessProgress

var _wallet: Wallet
var _story: StoryState
var _upgrades: UpgradeProgress
var _placed: PlacedObjects
var _staff: Callable
var _ready_state: bool = false
var _check_timer: float = 0.0


func setup(wallet: Wallet, story: StoryState, upgrades: UpgradeProgress, placed: PlacedObjects,
		staff: Callable, orders: YardOrders, saved: Dictionary, stashes: YardStashes = null,
		stations: Array = []) -> void:
	_wallet = wallet
	_story = story
	_upgrades = upgrades
	_placed = placed
	_staff = staff
	progress = BusinessProgress.new(levels)
	progress.state_checker = is_condition_met
	progress.apply_save_state(saved, story, wallet.get_balance())
	wallet.balance_changed.connect(func(_balance: int, delta: int, _reason: String) -> void:
		if delta > 0:
			progress.add("earned", delta))
	if orders != null:
		orders.order_completed.connect(func(_order_id: String, _reward: int) -> void: progress.add("orders"))
	if stashes != null:
		stashes.searched.connect(func(_stash_id: String, _items: Array) -> void: progress.add("searches"))
	for station: Variant in stations:
		if station is DismantleStation:
			(station as DismantleStation).dismantled.connect(func(_input: ScrapItem, _outputs: Array) -> void:
				progress.add("dismantled"))
	progress.changed.connect(_refresh)
	if panel != null:
		panel.level_up_requested.connect(level_up)
	_update_sign()
	_ready_state = progress.goals_met()


## A press finished a bale (called by the scene).
func on_bale_pressed() -> void:
	if progress != null:
		progress.add("bales")


## A load was bought at the scrap intake (called by the scene).
func on_intake_bought() -> void:
	if progress != null:
		progress.add("intake")


func is_condition_met(condition: String) -> bool:
	var kind: String = condition.get_slice(":", 0)
	var value: String = condition.get_slice(":", 1)
	if kind == "hired":
		if _staff.is_valid():
			for member: Node in _staff.call():
				var worker: YardWorker = member as YardWorker
				if worker != null and worker.profile != null and worker.profile.id == value and worker.is_hired():
					return true
		return false
	return TaskList.is_done({"condition": condition}, _story, _upgrades, _placed)


func open_panel() -> void:
	if panel != null and progress != null:
		panel.open(progress)


func level_up(force: bool = false) -> Dictionary:
	var result: Dictionary = progress.level_up(_wallet, _story, force)
	if not result["success"]:
		refused.emit(str(result["message_key"]))
		return result
	_update_sign()
	if panel != null and panel.visible:
		panel.refresh()
	levelled_up.emit(progress.get_level())
	_set_ready(progress.goals_met())
	return result


func get_save_state() -> Dictionary:
	return progress.get_save_state() if progress != null else {}


func _process(delta: float) -> void:
	if progress == null:
		return
	# State goals (bought, placed, hired) change without a counter: look now and then.
	_check_timer -= delta
	if _check_timer > 0.0:
		return
	_check_timer = 1.0
	_refresh()


func _refresh() -> void:
	var ready: bool = progress.goals_met()
	_set_ready(ready)
	if ready and progress.take_ready_hint():
		ready_hint.emit()
	if panel != null and panel.visible:
		panel.refresh()


func _set_ready(ready: bool) -> void:
	if ready == _ready_state:
		return
	_ready_state = ready
	ready_changed.emit(ready)


func _update_sign() -> void:
	if sign != null:
		sign.set_level(progress.get_level(), progress.get_name_key())
