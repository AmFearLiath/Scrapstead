class_name SorterControls
extends Interactable
## Interaction points of the sorting machine (docs/processing-chain.md): the
## control box switches it on or off and tells its state and bins; the hopper
## takes every sortable piece from the basket.

enum Role { CONTROLS, HOPPER }

@export var machine: SortingMachine
@export var role: Role = Role.CONTROLS


func is_interaction_available() -> bool:
	return machine != null and machine.is_installed() and not object_id.is_empty()


func get_action_key() -> String:
	if role == Role.HOPPER:
		return "ui.action.feed"
	return "ui.action.machine_off" if machine.is_switched_on() else "ui.action.machine_on"


func get_prompt_detail(_context: InteractionContext) -> String:
	var bins: PackedStringArray = []
	for group: MaterialGroup in machine.profile.groups:
		var count: int = machine.get_bin_count(group.id)
		var cap: int = machine.profile.bin_capacity
		if count >= cap:
			bins.append("%s %d/%d (!)" % [tr(group.name_key), count, cap])
		else:
			bins.append("%s %d/%d" % [tr(group.name_key), count, cap])
	return tr("ui.sorter.detail").format({"status": tr("ui.sorter.status." + machine.get_status()),
		"hopper": machine.get_hopper_count(), "capacity": machine.profile.hopper_capacity,
		"bins": " · ".join(bins)})


func get_inspection(_context: InteractionContext) -> Dictionary:
	var full_bins: PackedStringArray = []
	var bin_info: PackedStringArray = []
	for group: MaterialGroup in machine.profile.groups:
		var count: int = machine.get_bin_count(group.id)
		var cap: int = machine.profile.bin_capacity
		if count >= cap:
			full_bins.append(tr(group.name_key))
			bin_info.append("%s: %d/%d (!)" % [tr(group.name_key), count, cap])
		else:
			bin_info.append("%s: %d/%d" % [tr(group.name_key), count, cap])
	var body: String = tr(machine.profile.description_key)
	var hopper_text: String = "%d/%d" % [machine.get_hopper_count(), machine.profile.hopper_capacity]
	body += "\n\n" + tr("ui.machine.hopper_count").format({"count": hopper_text})
	body += "\n" + tr("ui.sorter.bins_label") + ": " + " · ".join(bin_info)
	if not full_bins.is_empty():
		body += "\n\n" + tr("ui.sorter.bin_full_detail").format({"bin": ", ".join(full_bins)})
	return {"title": tr(machine.profile.name_key), "body": body}


func check_requirements(context: InteractionContext) -> Dictionary:
	if role != Role.HOPPER:
		return {"ok": true, "message_key": "", "message_args": {}}
	if machine.get_hopper_count() >= machine.profile.hopper_capacity:
		if machine.get_status() == SortingMachine.STATUS_BIN_FULL:
			var full_groups: PackedStringArray = []
			for group: MaterialGroup in machine.profile.groups:
				if machine.get_bin_count(group.id) >= machine.profile.bin_capacity:
					full_groups.append(tr(group.name_key))
			return {"ok": false, "message_key": "ui.sorter.bin_full_detail", "message_args": {"bin": ", ".join(full_groups)}}
		return {"ok": false, "message_key": "ui.sorter.hopper_full", "message_args": {}}
	if context == null or context.inventory == null or _fitting_count(context) == 0:
		return {"ok": false, "message_key": "ui.sorter.nothing_to_feed", "message_args": {}}
	return {"ok": true, "message_key": "", "message_args": {}}


func interact(context: InteractionContext) -> Dictionary:
	if role == Role.HOPPER:
		var requirements: Dictionary = check_requirements(context)
		if not requirements["ok"]:
			return make_result(false, requirements["message_key"], requirements.get("message_args", {}))
		var fed: int = machine.feed_from_inventory(context.inventory)
		interaction_state_changed.emit(self)
		return make_result(fed > 0, "ui.sorter.fed", {"count": fed, "hopper": machine.get_hopper_count()})
	var on: bool = machine.toggle()
	interaction_state_changed.emit(self)
	return make_result(true, "ui.machine.switched_on" if on else "ui.machine.switched_off",
		{"name": tr(machine.profile.name_key)})


func _fitting_count(context: InteractionContext) -> int:
	var count: int = 0
	for entry: Dictionary in context.inventory.get_entries():
		if machine.profile.accepts(str(entry["item_id"])):
			count += 1
	return count
