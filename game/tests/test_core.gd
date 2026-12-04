extends SceneTree

var gs: Node
var uc: Node
var failures: int = 0
var checks: int = 0

func _init() -> void:
	print("TESTS START")
	gs = load("res://game/autoload/GameState.gd").new()
	root.add_child(gs)
	uc = load("res://game/autoload/UpdateChecker.gd").new()
	root.add_child(uc)
	_test_defs()
	_test_save()
	_test_player()
	_test_world()
	_test_updates()
	_test_assets()
	print("RESULT: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)

func check(ok: bool, message: String) -> void:
	checks += 1
	if ok:
		print("PASS  ", message)
	else:
		failures += 1
		push_error("FAIL  " + message)

func _test_defs() -> void:
	check(CharacterDefs.CHARACTERS.size() >= 12, "at least 12 playable characters")
	var ids: Dictionary = {}
	for c in CharacterDefs.CHARACTERS:
		ids[int(c["id"])] = true
	check(ids.size() == CharacterDefs.CHARACTERS.size(), "character ids unique")
	check(CharacterDefs.NEIGHBORHOODS.size() == 4, "four neighborhoods")
	check(CharacterDefs.UPGRADES.size() >= 5, "upgrade definitions")
	check(CharacterDefs.ACHIEVEMENTS.size() >= 10, "achievement definitions")
	check(CharacterDefs.MISSIONS.size() >= 6, "mission definitions")
	var hood := CharacterDefs.get_neighborhood(7000)
	check(str(hood["name"]) == "Jerusalem", "neighborhood unlock progression")
	var c := CharacterDefs.get_character(1)
	check(str(c["name"]) == "Shloimy", "character lookup")
	check(CharacterDefs.upgrade_cost("magnet", 0) > 0, "upgrade cost curve")

func _test_save() -> void:
	gs.reset_progress()
	gs.add_coins(1500)
	check(gs.get_coins() == 1500, "coin balance")
	check(gs.unlock_character(5), "character unlock")
	check(gs.is_character_unlocked(5), "unlock persists in memory")
	gs.record_run(1500, 15000, 100, 2, 10, 10, 10)
	check(gs.get_stat("best_distance") == 1500, "best distance record")
	check(gs.get_stat("records") == 2, "record collectible stat")
	check(gs.get_stat("best_score") == 15000, "best score record")
	check(gs.get_stat("best_coins") == 100, "best coins in one run record")
	check(gs.is_achievement_unlocked("first_run"), "achievement unlock")
	var first: bool = gs.claim_daily()
	var second: bool = gs.claim_daily()
	check(first and not second, "daily reward only once per day")
	gs.load_game()
	check(gs.is_character_unlocked(5), "save/load round trip")
	check(gs.get_stat("best_distance") == 1500, "stats survive reload")
	gs.add_coins(1000)
	check(gs.buy_powerup("revive"), "rare revive item can be purchased")
	check(gs.consume_powerup("revive"), "revive is consumed to continue")
	check(gs.get_powerup_count("revive") == 0, "revive only works once")
	gs.reset_progress()

func _test_player() -> void:
	var p := Player.new()
	root.add_child(p)
	p.setup(CharacterDefs.get_character(1), CharacterDefs.get_outfit(1), 0)
	check(p.avatar != null and p.avatar.get_child_count() > 0, "character mesh builds")
	check(absf(p.avatar.rotation.y - PI) < 0.01, "character faces away from camera")
	p.move_lane(1)
	check(p.lane == 2, "lane move right")
	p.move_lane(1)
	check(p.lane == 2, "lane clamp")
	p.move_lane(-1)
	check(p.lane == 1, "lane move left")
	p.jump()
	for i in range(10):
		p.update(0.016, 1.0)
	check(p.get_y() > 0.0, "jump physics")
	for i in range(60):
		p.update(0.016, 1.0)
	p.slide()
	check(p.sliding, "slide state")
	for i in range(60):
		p.update(0.016, 1.0)
	check(not p.sliding, "slide ends")
	check(p.get_y() == 0.0, "landing")
	p.queue_free()

func _test_world() -> void:
	var t := Track.new()
	root.add_child(t)
	t.setup(CharacterDefs.NEIGHBORHOODS[0], 0.3)
	check(t.ground_tiles.size() == 8, "ground tiles built")
	check(t.props.size() > 20, "side props built")
	var total_events := 0
	for i in range(900):
		var events: Array = t.update(0.033, 16.0, 0.0, 0.0, false, 0.0)
		total_events += events.size()
	check(total_events > 0, "track generates gameplay events")
	check(t.entities.size() < 160, "entity count stays bounded")
	var vehicles := 0
	for i in range(20):
		t._spawn_pattern(-170.0)
	for e in t.entities:
		if str(e["type"]) == "vehicle":
			vehicles += 1
	check(vehicles >= 3, "vehicles spawn frequently")
	var max_tile_z := -9999.0
	for tile in t.ground_tiles:
		max_tile_z = maxf(max_tile_z, tile.position.z + 12.5)
	check(max_tile_z >= 12.0, "ground extends behind the camera")
	t._spawn_bus(0.0, 1)
	var bus_events: Array = t.update(0.016, 14.0, 0.0, 2.5, false, 0.0, -1.0)
	var landed := false
	for ev in bus_events:
		if str(ev.get("event", "")) == "land_bus":
			landed = true
	check(landed, "bus can be landed on from a jump")
	var bus_riding := false
	for e in t.entities:
		if str(e["type"]) == "bus" and bool(e.get("riding", false)):
			bus_riding = true
	check(bus_riding, "player rides the bus")
	t.apply_neighborhood(CharacterDefs.NEIGHBORHOODS[1])
	check(str(t.hood["name"]) == "Boro Park", "neighborhood swap")
	t.set_scenery(1)
	check(t.scenery_nodes.size() > 0, "bridge scenery builds")
	t.set_scenery(2)
	check(t.scenery_mode == 2, "tunnel scenery mode")
	t._spawn_train(0.0)
	t._spawn_zipline(0.0)
	var train_found := false
	var zip_found := false
	for e in t.entities:
		if str(e["type"]) == "train":
			train_found = true
		if str(e["type"]) == "zipline":
			zip_found = true
	check(train_found and zip_found, "train and zipline entities spawn")
	t.queue_free()

func _test_updates() -> void:
	check(uc._is_newer("1.0.1", "1.0.0"), "version comparison patch")
	check(uc._is_newer("1.1.0", "1.0.9"), "version comparison minor")
	check(not uc._is_newer("1.0.0", "1.0.0"), "equal versions")
	var vf := FileAccess.open("res://version.json", FileAccess.READ)
	var vd: Dictionary = JSON.parse_string(vf.get_as_text())
	vf.close()
	var apk_path := "res://release/BachurRun-v%s.apk" % str(vd["version"])
	if FileAccess.file_exists(apk_path):
		var f := FileAccess.open(apk_path, FileAccess.READ)
		var data := f.get_buffer(f.get_length())
		f.close()
		check(uc._cert_from_signing_block(data).size() > 100, "APK signing certificate parse")
		var zip := ZIPReader.new()
		zip.open(apk_path)
		var manifest := zip.read_file("AndroidManifest.xml")
		zip.close()
		check(uc._axml_has(manifest, "com.fredsystems.bachurrun"), "APK package ID parse")
		check(uc._sha256_bytes(uc._cert_from_signing_block(data)).to_upper() == uc.EXPECTED_CERT_SHA256, "APK certificate fingerprint matches")

func _test_assets() -> void:
	var wavs := ["music_menu", "music_run", "music_shop", "music_event", "sfx_coin", "sfx_jump", "sfx_slide", "sfx_hit", "sfx_powerup", "sfx_unlock", "sfx_click", "sfx_chaser", "sfx_finish", "sfx_daily"]
	var missing := 0
	for w in wavs:
		if not ResourceLoader.exists("res://assets/audio/%s.wav" % w):
			missing += 1
	check(missing == 0, "all audio assets present")
	var missing_portraits := 0
	for c in CharacterDefs.CHARACTERS:
		if not ResourceLoader.exists("res://assets/art/portrait_%02d.png" % int(c["id"])):
			missing_portraits += 1
	check(missing_portraits == 0, "all character portraits present")
	check(ResourceLoader.exists("res://assets/art/logo.png"), "logo present")
	check(ResourceLoader.exists("res://assets/art/icon_192.png"), "app icon present")
