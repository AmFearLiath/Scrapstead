extends SceneTree
## Economy report (docs/balance-report.md): reads the game data and computes
## sustainable income per play minute for typical setups, the one-off income
## of the start yard and the payback time of every purchase. Read-only.
##
##   Godot --headless --path . -s res://tools/balance_report.gd [-- --out=docs/balance-report.md]

const ITEMS: String = "res://data/items/item_catalog.tres"
const DELIVERIES: String = "res://data/deliveries/neighbor_deliveries.tres"
const STASHES: String = "res://data/stashes/yard_stashes.tres"
const ORDERS: String = "res://data/orders/yard_orders.tres"
const MAGNET: String = "res://data/machines/magnet_collector.tres"
const PRESS: String = "res://data/machines/scrap_press.tres"
const BUNDLER: String = "res://data/machines/wood_bundler.tres"
const UPGRADES: String = "res://data/upgrades/upgrade_catalog.tres"
const PLACEABLES: String = "res://data/placeables/placeable_catalog.tres"
const PROCESSING: Array[String] = ["res://data/processing/dismantle_broken_radio.tres",
	"res://data/processing/dismantle_broken_toaster.tres"]
const YARD: String = "res://scenes/world/OldYardTest.tscn"
const WRECKS: String = "res://data/wrecks/wreck_table.tres"
const JURI: String = "res://data/employees/juri.tres"
const HANNA: String = "res://data/employees/hanna.tres"

var _catalog: ItemCatalog
var _groups: Array[MaterialGroup] = []
var _lines: PackedStringArray = []


func _initialize() -> void:
	_catalog = load(ITEMS)
	var press: PressProfile = load(PRESS)
	_groups = press.groups.duplicate()
	_groups.append_array((load(BUNDLER) as PressProfile).groups)
	_report()
	var out: String = "docs/balance-report.md"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.substr(6)
	var file: FileAccess = FileAccess.open("res://" + out, FileAccess.WRITE)
	file.store_string("\n".join(_lines) + "\n")
	file.close()
	print("balance report written to ", out)
	quit()


func _w(line: String = "") -> void:
	_lines.append(line)


## Sale value of one piece: raw, and as its share of a bale (press bonus).
func _value(item_id: String) -> float:
	var definition: ItemDefinition = _catalog.get_definition(item_id)
	return float(definition.sell_value) if definition != null else 0.0


func _pressed_value(item_id: String) -> float:
	for group: MaterialGroup in _groups:
		if group.items.has(item_id):
			return _value(group.bale_item) / float(group.pieces_per_bale)
	return _value(item_id)


## Best value a worker gets without machines: dismantle devices, open crates.
func _hand_value(item_id: String, pressed: bool) -> float:
	for path: String in PROCESSING:
		var profile: ProcessingProfile = load(path)
		if profile.input_item.id == item_id:
			var total: float = 0.0
			for output: ItemDefinition in profile.outputs:
				total += _pressed_value(output.id) if pressed else _value(output.id)
			return maxf(total, _value(item_id))
	var definition: ItemDefinition = _catalog.get_definition(item_id)
	if definition != null and not definition.contents.is_empty():
		var inside: float = 0.0
		for content: ItemDefinition in definition.contents:
			inside += _pressed_value(content.id) if pressed else _value(content.id)
		return maxf(inside, _value(item_id))
	return _pressed_value(item_id) if pressed else _value(item_id)


func _report() -> void:
	_w("# Wirtschaftsbericht")
	_w()
	_w("Erzeugt von `tools/balance_report.gd` aus den Spieldaten (nur lesen). Alle Raten")
	_w("in Credits pro **Spielminute**, nachhaltig (Nachschub begrenzt), ohne Laufwege.")
	_w("„Gepresst“ heißt: als Anteil am Ballenpreis verkauft.")
	_w("Entscheidungen dazu stehen im [Entscheidungsprotokoll](decision-log.md).")
	_w()
	_items_table()
	var sources: Dictionary = _sources()
	_one_off()
	_setups(sources)
	_orders()
	_payback(sources)


func _items_table() -> void:
	_w("## Teile und Ballen")
	_w()
	_w("| Ballen | Teile | Ø Teilwert | Teile-Summe | Ballen | Aufpreis |")
	_w("|---|---|---|---|---|---|")
	for group: MaterialGroup in _groups:
		var avg: float = 0.0
		for item_id: String in group.items:
			avg += _value(item_id)
		avg /= float(group.items.size())
		var bale: float = _value(group.bale_item)
		var raw: float = avg * group.pieces_per_bale
		_w("| %s | %d | %.1f | %.1f | %d | %+.0f %% |" % [group.bale_item, group.pieces_per_bale, avg, raw, int(bale),
			(bale / raw - 1.0) * 100.0])
	_w()


## Sustainable sources: {name: [raw Cr/min, pressed Cr/min, pieces/min]}.
func _sources() -> Dictionary:
	var sources: Dictionary = {}
	# Neighbour deliveries.
	var table: DeliveryTable = load(DELIVERIES)
	var raw: float = 0.0
	var pressed: float = 0.0
	var pieces: float = 0.0
	for entry: Dictionary in table.entries:
		for item_id: String in entry["items"]:
			raw += _hand_value(item_id, false)
			pressed += _hand_value(item_id, true)
			pieces += 1.0
	var per_min: float = 60.0 / table.interval_seconds / float(table.entries.size())
	sources["deliveries"] = [raw * per_min, pressed * per_min, pieces * per_min]
	# Magnet heap: limited by the slower of cycle and refill.
	var magnet: MachineProfile = load(MAGNET)
	var pattern_value: float = 0.0
	var pattern_pressed: float = 0.0
	for item_id: String in magnet.heap_pattern:
		pattern_value += _value(item_id)
		pattern_pressed += _pressed_value(item_id)
	pattern_value /= magnet.heap_pattern.size()
	pattern_pressed /= magnet.heap_pattern.size()
	var refill_rate: float = magnet.refill_amount * 60.0 / magnet.refill_interval_seconds
	for key: String in ["magnet", "magnet_strong"]:
		var cycle: float = magnet.cycle_seconds if key == "magnet" else magnet.upgraded_cycle_seconds
		var rate: float = minf(60.0 / cycle, refill_rate)
		sources[key] = [rate * pattern_value, rate * pattern_pressed, rate]
	# Stashes: one charge per refill.
	var stashes: StashTable = load(STASHES)
	for definition: StashDefinition in stashes.stashes:
		var weight_sum: float = 0.0
		var loot_raw: float = 0.0
		var loot_pressed: float = 0.0
		for index: int in definition.loot_items.size():
			var weight: float = definition.loot_weights[index] if index < definition.loot_weights.size() else 1.0
			weight_sum += weight
			loot_raw += weight * _hand_value(definition.loot_items[index], false)
			loot_pressed += weight * _hand_value(definition.loot_items[index], true)
		var count: float = (definition.min_items + definition.max_items) * 0.5
		var charges: float = 60.0 / definition.refill_seconds
		var key: String = "stash:" + definition.id + ("" if definition.required_tool.is_empty() else
			" (" + definition.required_tool + ")")
		sources[key] = [charges * count * loot_raw / weight_sum, charges * count * loot_pressed / weight_sum,
			charges * count]
	# Wreck bay (docs/car-wrecks.md): one wreck per interval and bay; the body
	# towed away or pressed into a car bale.
	var wrecks: WreckTable = load(WRECKS)
	var parts_raw: float = 0.0
	var parts_pressed: float = 0.0
	for item_id: String in wrecks.parts:
		parts_raw += _value(item_id)
		parts_pressed += _pressed_value(item_id)
	var per_wreck: float = 60.0 / wrecks.interval_seconds
	sources["wreck_bay (towed)"] = [per_wreck * (parts_raw + wrecks.body_tow_credits),
		per_wreck * (parts_pressed + wrecks.body_tow_credits), per_wreck * wrecks.parts.size()]
	sources["wreck_bay + car_press"] = [per_wreck * (parts_raw + _value(wrecks.body_bale_item)),
		per_wreck * (parts_pressed + _value(wrecks.body_bale_item)), per_wreck * (wrecks.parts.size() + 1)]
	return sources


func _one_off() -> void:
	_w("## Einmalig: Startgelände")
	_w()
	var text: String = FileAccess.get_file_as_string(YARD)
	var counts: Dictionary = {}
	for item_id: String in ["scrap_rusted_bolt", "scrap_empty_can", "scrap_wire_coil", "scrap_copper_pipe",
			"scrap_wood_offcut", "bulk_metal_beam", "device_broken_radio", "sealed_crate"]:
		counts[item_id] = text.count("object_id = \"" + item_id + "_")
	var raw: float = 0.0
	var pressed: float = 0.0
	for item_id: String in counts:
		raw += counts[item_id] * _hand_value(item_id, false)
		pressed += counts[item_id] * _hand_value(item_id, true)
	var magnet: MachineProfile = load(MAGNET)
	var heap_value: float = 0.0
	for item_id: String in magnet.heap_pattern:
		heap_value += _value(item_id)
	heap_value = heap_value / magnet.heap_pattern.size() * magnet.heap_size
	_w("- Lose Teile im Hof (nach `object_id`): %s" % str(counts))
	_w("- Wert: **%.0f Cr** direkt, %.0f Cr gepresst" % [raw, pressed])
	_w("- Walts Nagelhaufen (Magnet, Startfüllung %d Teile): %.0f Cr" % [magnet.heap_size, heap_value])
	_w()


func _setups(sources: Dictionary) -> void:
	_w("## Quellen (nachhaltig)")
	_w()
	_w("| Quelle | Teile/min | direkt Cr/min | gepresst Cr/min |")
	_w("|---|---|---|---|")
	var stash_raw: float = 0.0
	var stash_pressed: float = 0.0
	var stash_free_raw: float = 0.0
	for key: String in sources:
		var row: Array = sources[key]
		_w("| %s | %.2f | %.2f | %.2f |" % [key, row[2], row[0], row[1]])
		if key.begins_with("stash:"):
			stash_raw += row[0]
			stash_pressed += row[1]
			if not key.contains("("):
				stash_free_raw += row[0]
	_w("| **alle Fundstellen** | | %.2f | %.2f |" % [stash_raw, stash_pressed])
	_w()
	var d: Array = sources["deliveries"]
	var m: Array = sources["magnet"]
	var ms: Array = sources["magnet_strong"]
	_w("## Typische Aufbauten")
	_w()
	_w("| Aufbau | Cr/min |")
	_w("|---|---|")
	_w("| Lieferungen, von Hand verkauft | %.1f |" % d[0])
	_w("| + Fundstellen ohne Werkzeug | %.1f |" % (d[0] + stash_free_raw))
	_w("| + alle Fundstellen (Werkzeuge) | %.1f |" % (d[0] + stash_raw))
	_w("| + Magnet | %.1f |" % (d[0] + stash_raw + m[0]))
	_w("| + starker Magnet | %.1f |" % (d[0] + stash_raw + ms[0]))
	_w("| + Presse(n), alles gepresst | %.1f |" % (d[1] + stash_pressed + ms[1]))
	_w()
	_w("Juri bekommt %d Cr Lohn pro verkauftem Stück (ein Ballen zählt als ein Stück)." %
		(load(JURI) as EmployeeProfile).wage_per_item)
	_w()


func _orders() -> void:
	_w("## Aufträge")
	_w()
	_w("| Auftrag | Ziel | Warenwert direkt | gepresst | Lohn | Abklingzeit min |")
	_w("|---|---|---|---|---|---|")
	var table: OrderTable = load(ORDERS)
	for order: OrderDefinition in table.orders:
		var raw: float = 0.0
		var pressed: float = 0.0
		var goal: PackedStringArray = []
		for target: Dictionary in order.targets:
			var item_id: String = str(target.get("item", target.get("material", "?")))
			var count: int = int(target.get("count", 1))
			goal.append("%d× %s" % [count, item_id])
			raw += count * _value(item_id)
			pressed += count * _pressed_value(item_id)
		_w("| %s | %s | %.0f | %.0f | %d | %.0f |" % [order.id, ", ".join(goal), raw, pressed, order.reward_credits,
			order.cooldown_minutes])
	_w()


func _payback(sources: Dictionary) -> void:
	_w("## Käufe und Amortisation")
	_w()
	_w("Amortisation = Preis ÷ zusätzlicher Ertrag pro Minute (sofern direkt messbar).")
	_w()
	_w("| Kauf | Preis | Zusatz Cr/min | Amortisation min |")
	_w("|---|---|---|---|")
	var upgrades: UpgradeCatalog = load(UPGRADES)
	var placeables: Resource = load(PLACEABLES)
	var d: Array = sources["deliveries"]
	var m: Array = sources["magnet"]
	var ms: Array = sources["magnet_strong"]
	var all_raw: float = d[0] + m[0]
	var all_pressed: float = d[1] + m[1]
	for key: String in sources:
		if key.begins_with("stash:"):
			all_raw += sources[key][0]
			all_pressed += sources[key][1]
	var gains: Dictionary = {
		"yard_entrance": d[0],
		"machine_magnet_collector": m[0],
		"upgrade_strong_magnet": ms[0] - m[0],
		"tool_crowbar": _tool_gain(sources, "crowbar"),
		"tool_hoist": _tool_gain(sources, "hoist"),
		"press (1×, alles)": all_pressed - all_raw,
	}
	for definition: UpgradeDefinition in upgrades.upgrades:
		var gain: float = float(gains.get(definition.id, 0.0))
		_w("| %s | %d | %s | %s |" % [definition.id, definition.price, "%.2f" % gain if gain > 0.0 else "–",
			"%.0f" % (definition.price / gain) if gain > 0.0 else "–"])
	var press_price: int = 140
	for definition: PlaceableDefinition in placeables.placeables:
		if definition.id == "scrap_press":
			press_price = definition.price
	var gain: float = float(gains["press (1×, alles)"])
	_w("| scrap_press (eine reicht für den Durchsatz) | %d | %.2f | %.0f |" % [press_price, gain, press_price / gain])
	_w()


func _tool_gain(sources: Dictionary, tool: String) -> float:
	var gain: float = 0.0
	for key: String in sources:
		if key.contains("(" + tool + ")"):
			gain += sources[key][0]
	return gain
