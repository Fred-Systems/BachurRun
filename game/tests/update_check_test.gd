extends Node

func _ready() -> void:
	var uc := get_node("/root/UpdateChecker")
	uc.set("forced_local_version", "1.0.0")
	uc.call_deferred("check")
	await get_tree().create_timer(6.0).timeout
	var state: Dictionary = uc.call("debug_state")
	print("UPDATE_DEBUG ", state)
	if str(state["message"]).begins_with("Version"):
		uc.call_deferred("download_update")
		for i in range(100):
			await get_tree().create_timer(1.0).timeout
			state = uc.call("debug_state")
			var message := str(state["message"])
			if message.begins_with("UPDATE VERIFIED") or message.begins_with("VERIFICATION FAILED"):
				break
		print("UPDATE_FINAL ", state)
	get_tree().quit()
