class_name CarPressControls
extends Interactable
## Control box of the car press (docs/car-wrecks.md): switches it on or off
## and tells where its bodies come from.

@export var machine: CarPress


func is_interaction_available() -> bool:
	return machine != null and machine.is_installed() and not object_id.is_empty()


func get_action_key() -> String:
	return "ui.action.machine_off" if machine.is_switched_on() else "ui.action.machine_on"


func get_prompt_detail(_context: InteractionContext) -> String:
	var detail: String = tr("ui.car_press.detail").format({
		"status": tr("ui.car_press.status." + machine.get_status()),
		"tray": machine.get_tray_count(), "tray_capacity": machine.tray_capacity})
	if machine.get_bays_in_reach().is_empty():
		detail += "\n" + tr("ui.car_press.no_bay").format({"m": NumberFormat.decimal(CarPress.REACH, 0)})
	return detail


func get_inspection(_context: InteractionContext) -> Dictionary:
	return {"title": tr("machine.car_press.name"), "body": tr("machine.car_press.description") + "\n\n"
		+ tr("ui.car_press.rules").format({"seconds": NumberFormat.decimal(machine.cycle_seconds, 0),
			"m": NumberFormat.decimal(CarPress.REACH, 0)})}


func interact(_context: InteractionContext) -> Dictionary:
	var on: bool = machine.toggle()
	interaction_state_changed.emit(self)
	return make_result(true, "ui.machine.switched_on" if on else "ui.machine.switched_off",
		{"name": tr("machine.car_press.name")})
