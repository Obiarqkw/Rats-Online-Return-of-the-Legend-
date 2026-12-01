extends SceneTree

var game: Control
var failed: bool = false
func _initialize() -> void:
	call_deferred("run_test")

func check(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		printerr("GAMEPLAY_TEST_FAIL: " + message)

func tap(action: String) -> void:
	await process_frame
	var target: BaseButton
	for node in get_nodes_in_group("touch_action"):
		if node is BaseButton and node.get_meta("action","") == action and node.is_visible_in_tree() and not node.disabled:
			target = node
	if not is_instance_valid(target):
		check(false, "Missing touch target " + action)
		return
	var pos: Vector2 = target.get_global_transform_with_canvas() * (target.size * 0.5)
	var press := InputEventScreenTouch.new()
	press.index = 0
	press.pressed = true
	press.position = pos
	root.push_input(press,true)
	var release := InputEventScreenTouch.new()
	release.index = 0
	release.pressed = false
	release.position = pos
	root.push_input(release,true)
	await process_frame

func run_test() -> void:
	game = load("res://Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	check(game.resource_labels.size() == 4, "four resource panels")
	check(game.resource_labels[0].text == str(game.data["cheese"]), "initial cheese HUD")
	await tap("Крыса 1")
	check(game.selected == 1, "touch selection")
	check(game.rat_panel.visible, "selected rat panel visible")
	await tap("Набег")
	check(game.roster_open and not game.raiding, "roster selection before raid")
	check(game.raid_party.size() == 2, "ready rats selected")
	await tap("Начать набег")
	check(game.raiding, "touch raid navigation")
	check(int(game.data.get("energy",10)) == 9, "energy consumed")
	await tap("Цель 0")
	check(game.raid_target == 0, "target selection")
	await tap("Выбрать крысу 1")
	for seed_value in range(100):
		seed(seed_value)
		if randf() < game.steal_chance(game.data["rats"][1]):
			seed(seed_value)
			break
	await tap("Вперёд!")
	await create_timer(1.6).timeout
	check(game.raid_used.has(1) and not game.raid_busy, "first raid completed")
	check(game.raid_taken.has(0), "first target collected")
	await tap("Выбрать крысу 0")
	await tap("Цель 1")
	for seed_value in range(100):
		seed(seed_value)
		if randf() < game.steal_chance(game.data["rats"][0]):
			seed(seed_value)
			break
	await tap("Вперёд!")
	await create_timer(1.6).timeout
	check(game.raid_used.size() == 2 and game.raid_taken.size() == 2,"multiple rats and targets in same raid")
	check(int(game.data.get("pending_cheese",0)) == 6,"combined reward")
	await tap("Вернуться в логово")
	check(not game.raiding, "return to hideout")
	await tap("Бочка")
	check(game.loot_open, "open barrel")
	await create_timer(0.45).timeout
	var before: int = int(game.data["cheese"])
	await tap("Кусок сыра 0")
	check(int(game.data["cheese"]) > before, "collect individual cheese")
	await tap("Собрать всё")
	check(int(game.data.get("pending_cheese",0)) == 0, "collect remaining")
	check(game.resource_labels[0].text == str(game.data["cheese"]), "cheese HUD updates")
	await tap("Покормить 1")
	check(not game.data["rats"][1]["hungry"] and int(game.data["rats"][1]["level"]) == 2, "feed and level up")
	await tap("Сундук")
	var count: int = game.data["rats"].size()
	await tap("Крыса 1")
	await tap("За души")
	check(game.data["rats"].size() == count + 1, "create rat")
	# Build a synthetic resource pack using the bundled fallback icon, not proprietary APK art.
	var pack = ZIPPacker.new()
	var path = "user://test_original_assets.zip"
	check(pack.open(path) == OK,"create test resource pack")
	var sprite_defs = {}
	var image = Image.create(32,32,false,Image.FORMAT_RGBA8)
	image.fill(Color("#a88555"))
	var png = image.save_png_to_buffer()
	for key in game.PACK_LOADER.REQUIRED:
		sprite_defs[key] = {"file":"sprites/"+key+".png"}
		pack.start_file("sprites/"+key+".png")
		pack.write_file(png)
		pack.close_file()
	pack.start_file("manifest.json")
	pack.write_file(JSON.stringify({"schema":1,"sprites":sprite_defs}).to_utf8_buffer())
	pack.close_file()
	pack.close()
	check(game.load_original_pack(path,false),"load validated local resource pack")
	check(game.original_active,"original art enabled")
	check(game.original_art.size() == game.PACK_LOADER.REQUIRED.size(),"all required textures loaded")
	game.rebuild_original_ui()
	await process_frame
	check(game.resource_labels[0].text == str(game.data["cheese"]),"HUD still correct with asset pack")
	DirAccess.remove_absolute(path)
	var st = game.SYSTEMS
	game.data["cheese"] = 1000
	game.data["bucks"] = 100
	var money: int = int(game.data["cheese"])
	check(st.buy(game.data,"medicine"),"buy item")
	check(int(game.data["cheese"]) == money-20,"price deducted")
	game.data["rats"][0]["heal_until"] = int(Time.get_unix_time_from_system())+30
	check(st.use(game.data,"medicine",0,int(Time.get_unix_time_from_system())),"use medicine")
	check(not st.use(game.data,"medicine",0,0),"cannot use consumed item")
	check(st.expand_room(game.data),"expand hideout")
	check(int(game.data["room_count"]) == 3,"room saved")
	check(st.claim_collection(game.data,0),"collection reward")
	check(not st.claim_collection(game.data,0),"no duplicate collection reward")
	game.data["rats"][0]["hungry"] = false
	check(st.begin_dungeon(game.data,0,int(Time.get_unix_time_from_system())),"start dungeon")
	for i in range(12):
		if st.dungeon_turn(game.data,false,int(Time.get_unix_time_from_system())) == "win":
			break
	check(game.data["dungeon"]["result"] == "win","dungeon victory")
	check(int(game.data["dungeon_stage"]) == 2,"dungeon progress")
	check(st.claim_quest(game.data,"dungeon"),"quest reward")
	check(not st.claim_quest(game.data,"dungeon"),"no duplicate quest reward")
	game.open_system("market")
	await process_frame
	check(game.system_screen == "market","market view")
	game.close_system()
	# Synthetic animation data exercises actual archive parsing and canvas playback.
	var anim_path = "user://test_original_animation.zip"
	var animation_zip = ZIPPacker.new()
	check(animation_zip.open(anim_path) == OK,"animation zip created")
	animation_zip.start_file("atlases/test.png")
	animation_zip.write_file(png)
	animation_zip.close_file()
	var frame_data = PackedByteArray()
	frame_data.resize(56)
	for frame in range(2):
		var vals = [1.0,1.0,0.0,0.0,1.0,float(frame*8),0.0]
		for j in range(7):
			frame_data.encode_float(frame*28+j*4,vals[j])
	var clip_name = "objs_rats_rad_fx_rat_stand_nude_0"
	var clip_file = "animations/"+clip_name+".bin"
	animation_zip.start_file(clip_file)
	animation_zip.write_file(frame_data)
	animation_zip.close_file()
	var index = {"schema":1,"fps":24,"parts":{"body":{"atlas":"test.png","rect":[0,0,32,32],"offset":[-16,-16]}},"clips":{clip_name:{"parts":["body"],"frames":2,"file":clip_file}}}
	animation_zip.start_file("animation_index.json")
	animation_zip.write_file(JSON.stringify(index).to_utf8_buffer())
	animation_zip.close_file()
	animation_zip.close()
	var bank = game.ANIMATION_BANK.new()
	check(bank.open_pack(anim_path),"decode animation index")
	var clip: Dictionary = bank.clip(clip_name)
	check(int(clip.get("frames",0)) == 2,"frame count")
	if not clip.is_empty():
		check(clip["layers"].size() == 1,"layer count")
		check(clip["raw"].decode_float(48) == 8.0,"second frame translation")
	game.animation_bank = bank
	game.home_room = 0
	game.refresh()
	await create_timer(0.15).timeout
	var actor = game.rat_nodes.get(0)
	check(is_instance_valid(actor) and actor.get_node_or_null("OriginalAnimation") != null,"animated rat attached in hideout")
	if failed:
		quit(1)
	else:
		print("GAMEPLAY_TEST_PASS")
		quit(0)
