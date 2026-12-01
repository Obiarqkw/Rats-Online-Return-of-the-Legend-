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
	check(game.raiding, "touch raid navigation")
	# Select a known random seed whose next roll succeeds.
	for seed_value in range(100):
		seed(seed_value)
		if randf() < game.steal_chance(game.data["rats"][1]):
			seed(seed_value)
			break
	await tap("Украсть сыр")
	await create_timer(1.6).timeout
	check(game.raid_result and not game.raid_busy, "raid result")
	check(int(game.data.get("pending_cheese",0)) > 0, "raid reward")
	await tap("Вернуться в логово")
	check(not game.raiding, "return to hideout")
	await tap("Бочка")
	check(game.loot_open, "open barrel")
	var before: int = int(game.data["cheese"])
	await tap("Кусок сыра 0")
	check(int(game.data["cheese"]) > before, "collect individual cheese")
	await tap("Собрать всё")
	check(int(game.data.get("pending_cheese",0)) == 0, "collect remaining")
	check(game.resource_labels[0].text == str(game.data["cheese"]), "cheese HUD updates")
	await tap("Кормить")
	check(not game.data["rats"][1]["hungry"] and int(game.data["rats"][1]["level"]) == 2, "feed and level up")
	await tap("Сундук")
	var count: int = game.data["rats"].size()
	await tap("За души")
	check(game.data["rats"].size() == count + 1, "create rat")
	if failed:
		quit(1)
	else:
		print("GAMEPLAY_TEST_PASS")
		quit(0)
