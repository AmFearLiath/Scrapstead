extends Interactable
## Inspectable notice board / object (P0 notice board, F2 order board):
## when `orders` is set, its primary action opens the neighbor order board
## while its original inspect text stays available via the secondary inspect action.

var orders: YardOrders


func get_action_key() -> String:
	if orders != null:
		return "ui.action.view_orders"
	return super.get_action_key()


func get_prompt_detail(context: InteractionContext) -> String:
	if orders != null:
		return tr("ui.orders.board_detail").format({
			"offered": orders.get_offered_orders().size(),
			"active": orders.get_active_orders().size(),
		})
	return super.get_prompt_detail(context)


func interact(context: InteractionContext) -> Dictionary:
	var result: Dictionary = make_result(true)
	if orders != null:
		result["panel"] = "orders"
		result["panel_data"] = {"orders": orders}
	else:
		result["panel"] = "inspect"
		result["panel_data"] = get_inspection(context)
	return result
