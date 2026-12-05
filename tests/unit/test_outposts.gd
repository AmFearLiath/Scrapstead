extends TestSuite
## Outposts bookkeeping (docs/outposts.md): buying, levels, the daily stock and
## income, collecting on a trip, deliveries from level 3, save state.


func test_levels_stock_and_income() -> void:
	var outposts := Outposts.new(7)
	check_eq(Outposts.at_place("town"), "collection", "the collection point is in town")
	check_eq(Outposts.at_place("industry"), "workshop", "Hartwig's workshop is in the hall")
	check_eq(Outposts.at_place("quarry"), "pit", "the gravel works at the pit")
	check_eq(Outposts.at_place("farm"), "", "nothing at the farm")
	for id: String in Outposts.OUTPOSTS:
		for entry: Array in Outposts.OUTPOSTS[id]["cargo"]:
			check(ResourceLoader.exists("res://data/items/%s.tres" % entry[0]), "%s gathers a real item: %s" % [id, entry[0]])
		var previous: Dictionary = {}
		for stats: Dictionary in Outposts.OUTPOSTS[id]["levels"]:
			if not previous.is_empty():
				check(int(stats["income"]) > int(previous["income"]) and int(stats["capacity"]) > int(previous["capacity"]),
					"%s: every level is better" % id)
			previous = stats
	check(not outposts.is_owned("collection"), "nothing bought yet")
	check_eq(outposts.next_price("collection"), 800, "price of the collection point")
	check_eq(outposts.check_next("collection", 1, true), "ui.outpost.needs_level", "needs business level 2")
	check_eq(outposts.check_next("collection", 2, false), "ui.region.unknown_place", "the place must be known")
	check_eq(outposts.check_next("collection", 2, true), "", "can be bought")
	check(outposts.advance("collection"), "bought")
	check_eq(outposts.get_level("collection"), 1, "level 1")
	check_eq(outposts.next_price("collection"), 600, "upgrade price")
	check(outposts.morning()["collection"] == 3, "three parts in the first morning")
	check_eq(outposts.get_stock("collection").size(), 3, "in stock")
	for _day: int in 10:
		outposts.morning()
	check_eq(outposts.get_stock("collection").size(), 12, "the stock stops at the capacity")
	check_eq(outposts.evening()["collection"], 40, "earns in the evening")
	check_eq(outposts.earned["collection"], 40, "counted")
	check(outposts.collect("farm").is_empty(), "a trip to the farm takes nothing")
	check_eq(outposts.collect("town").size(), 12, "a trip to town takes the whole stock")
	check(outposts.get_stock("collection").is_empty(), "stock empty again")
	outposts.morning()
	check(outposts.deliveries_due(2).is_empty(), "no deliveries below level 3")
	outposts.advance("collection")
	outposts.advance("collection")
	check_eq(outposts.get_level("collection"), 3, "level 3")
	check_eq(outposts.check_next("collection", 5, true), "ui.outpost.max", "fully expanded")
	check(not outposts.advance("collection"), "no level 4")
	check_eq(outposts.deliveries_due(4), PackedStringArray(["collection"]), "level 3 delivers on even days")
	check(outposts.deliveries_due(5).is_empty(), "not on odd days")
	check_eq(outposts.overlay_names(), PackedStringArray(["outpost_town_3"]), "map overlay of the level")
	var copy := Outposts.new(1)
	copy.apply_save_state(outposts.get_save_state())
	check_eq(copy.get_level("collection"), 3, "level saved")
	check_eq(copy.get_stock("collection"), outposts.get_stock("collection"), "stock saved")
	check_eq(copy.earned["collection"], 40, "earnings saved")
	copy.apply_save_state({"levels": {"collection": 9, "bogus": 2}, "stock": {"collection": "x"}})
	check_eq(copy.get_level("collection"), 3, "level clamped")
	check(not copy.levels.has("bogus"), "unknown outposts dropped")
	check(copy.get_stock("collection").is_empty(), "broken stock ignored")
