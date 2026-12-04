extends Node

func _ready() -> void:
	var rg = load("res://scenes/runner.tscn").instantiate()
	add_child(rg)
	await get_tree().create_timer(2.4).timeout
	rg.call("_handle_event", {"event": "hit", "kind": "obstacle"})
	print("LIFE_TEST_NO_ITEM state=", rg.get("state"))
	rg.queue_free()
	GameState.add_coins(1000)
	GameState.buy_powerup("revive")
	var rg2 = load("res://scenes/runner.tscn").instantiate()
	add_child(rg2)
	await get_tree().create_timer(2.4).timeout
	rg2.call("_handle_event", {"event": "hit", "kind": "obstacle"})
	print("LIFE_TEST_REVIVE state=", rg2.get("state"), " revives=", GameState.get_powerup_count("revive"))
	GameState.reset_progress()
	get_tree().quit()
