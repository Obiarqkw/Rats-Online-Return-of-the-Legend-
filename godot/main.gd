extends Control

const SAVE_PATH = "user://reborn.json"
const TYPES = ["Серая крыса", "Царская крыса", "Ангельская крыса", "Дьявольская крыса", "Вампир", "Джокер", "Bat Rat"]
const MIN_LEVEL = [1, 6, 11, 16, 21, 26, 41]
const MAX_LEVEL = [5, 10, 15, 20, 25, 40, 55]
const SKILLS = ["Воровство", "Добыча", "Защита", "Атака"]
const UPGRADE_COST = [228, 850, 1750, 6918, 34785, 832720, 999999]
const GRAY = preload("res://assets/gray.png")
const WOUNDED = preload("res://assets/wounded.png")
const ANGEL = preload("res://assets/angel.png")
const BLACK = preload("res://assets/black.png")
const HOME = preload("res://assets/home.png")
const ENEMY = preload("res://assets/enemy.png")
const CHEESE = preload("res://assets/cheese.png")
const WALL = preload("res://assets/wall.png")
const SIDE = preload("res://assets/side.png")
const ARCH = preload("res://assets/arch.png")
const BANANA = preload("res://assets/banana.png")
const BARREL = preload("res://assets/barrel.png")
const ATTACK_ICON = preload("res://assets/attack.png")
const SHOP_ICON = preload("res://assets/shop.png")
const CHEESE_PANEL = preload("res://assets/cheese_panel.png")
const BUCKS_PANEL = preload("res://assets/bucks_panel.png")
const HOME_MUSIC = preload("res://assets/home.mp3")
const RAID_MUSIC = preload("res://assets/raid.mp3")
const PROPERTIES = preload("res://assets/properties.png")
const EXIT_ICON = preload("res://assets/exit.png")
const FORWARD_ICON = preload("res://assets/forward.png")
const LIST_ICON = preload("res://assets/list.png")
const THEFT_PANEL = preload("res://assets/theft_panel.png")
const CHEESE_ONE = preload("res://assets/cheese_one.png")
const CHEESE_TWO = preload("res://assets/cheese_two.png")
const CHEESE_THREE = preload("res://assets/cheese_three.png")
const HEAL_SOUND = preload("res://assets/heal.mp3")
const ROAD_WALL = preload("res://assets/road_wall.png")
var data: Dictionary = {}
var selected: int = 0
var page: int = 0
var room_music: AudioStreamPlayer
var raid_music: AudioStreamPlayer
var raiding: bool = false
var message: String = "Добро пожаловать в логово!"
var root: VBoxContainer
var header: Label
var notice: Label
var background: Control
var field: Control
var details: VBoxContainer
var actions: GridContainer
var next_refresh: float = 0.0
var touch_target: BaseButton
var touch_index: int = -1
var touch_origin: Vector2
var raid_busy: bool = false
var raid_result: bool = false
var raid_rat: TextureButton
var loot_open: bool = false
var test_mode: bool = false
var resource_labels: Array[Label] = []
var profile_pic: TextureRect
var profile_title: Label
var profile_state: Label
var effects: Control
var scene_fade: ColorRect
var last_room: int = -1
var heal_audio: AudioStreamPlayer
var rat_nodes: Dictionary = {}
var toast: Label
var toast_tween: Tween
var toast_panel: Panel
var chance_panel: Control
var press_visual: BaseButton
var rat_panel: Panel
var panel_open: bool = false
var raid_enemy: TextureRect
var raid_goal: TextureButton
var motion_clock: float = 0.0
const BODY_MOTION = preload("res://rat_motion.gdshader")
const COLLECTION_ICON = preload("res://assets/collections.png")
const CLAN_ICON = preload("res://assets/clans.png")
const BACK_BUTTON = preload("res://assets/back_button.svg")
const GO_BUTTON = preload("res://assets/go_button.svg")
const GOLD_ARROW = preload("res://assets/gold_arrow.svg")
var raid_used: Dictionary = {}
var raid_taken: Dictionary = {}
var raid_target: int = -1
var raid_points: Array[Vector2] = [Vector2(371,162),Vector2(520,176),Vector2(815,150),Vector2(694,277),Vector2(350,318)]
var raid_values: Array[int] = [2,4,3,5,1]
var raid_start: Vector2 = Vector2(207,275)
var raid_cheese: int = 0
var raid_page: int = 0
var menu_mode: String = ""
var target_card: Control
var raid_buttons: Dictionary = {}
var reserve_label: Label
var energy_label: Label
var energy_bar: Label
var home_room: int = 0
var roster_open: bool = false
var raid_party: Array[int] = []
var sound_on: bool = true
var settings_open: bool = false
var last_energy_tick: int = 0
const PACK_LOADER = preload("res://original_pack.gd")
const ANIMATION_BANK = preload("res://original_animation_bank.gd")
const ANIMATION_PLAYER = preload("res://original_animation_player.gd")
const RESTORED_PACK_NAME = "The-Rats-restored-assets.zip"
var animation_bank: RefCounted
var original_sfx: AudioStreamPlayer
var dungeon_rat: Control
var dungeon_enemy: Control

func attach_original_animation(node: Control, kind: int, action: String = "idle") -> bool:
	if animation_bank == null:
		return false
	var families = ["objs_rats_rad_fx_rat_","objs_rats_rad_fx_rat_","objs_rats_rad_fx_angel_","objs_rats_rad_fx_demon_","objs_rats_vampire_fx_vampire_","objs_rats_joker_fx_joker_","objs_rats_ratman_fx_ratman_","objs_rats_skeleton_fx_"]
	var animator = ANIMATION_PLAYER.new()
	if not animator.setup(animation_bank,families[clampi(kind,0,7)],action):
		animator.free()
		return false
	animator.name = "OriginalAnimation"
	node.add_child(animator)
	animator.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	node.self_modulate.a = 0.0
	return true

func original_action(node: Control, action: String, repeat: bool = false) -> void:
	if not is_instance_valid(node):
		return
	var player = node.get_node_or_null("OriginalAnimation")
	if player != null:
		player.play_action(action,repeat)

func play_original_sound(name: String) -> void:
	if animation_bank == null or not sound_on or not is_instance_valid(original_sfx):
		return
	var stream = animation_bank.sound(name)
	if stream != null:
		original_sfx.stream = stream
		original_sfx.play()

func apply_original_ambient() -> void:
	if animation_bank == null:
		return
	var home = animation_bank.sound("ambient_common_0")
	var enemy = animation_bank.sound("ambient_enemy_0")
	if home != null:
		room_music.stop()
		room_music.stream = home
	if enemy != null:
		raid_music.stop()
		raid_music.stream = enemy

const SYSTEMS = preload("res://systems.gd")
var system_screen: String = ""

func open_system(name: String) -> void:
	if raiding or roster_open or raid_busy:
		return
	system_screen = name
	panel_open = false
	refresh()

func close_system() -> void:
	system_screen = ""
	refresh()

func system_action(text: String,cb: Callable,x: float,y: float,w: float = 200.0) -> void:
	place(button_for(text,cb),field,Vector2(x,y),Vector2(w,42))

func draw_system() -> void:
	for node in get_tree().get_nodes_in_group("touch_action"):
		if node is BaseButton and field.is_ancestor_of(node):
			node.disabled = true
	var veil = ColorRect.new()
	veil.color = Color(0.02,0.015,0.01,0.94)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(veil,field,Vector2.ZERO,Vector2(960,540))
	var titles = {"market":"Магазин","inventory":"Инвентарь","collection":"Коллекции","dungeon":"Подземелье","quests":"Журнал заданий","rooms":"Расширение логова"}
	var heading = decorative_text(str(titles.get(system_screen,"")),26)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	place(heading,field,Vector2(180,75),Vector2(600,45))
	system_action("Назад",close_system,20,470,140)
	match system_screen:
		"market","inventory":
			var row: int = 0
			for key in SYSTEMS.ITEMS:
				var item: Array = SYSTEMS.ITEMS[key]
				var count: int = int(data["inventory"].get(key,0))
				var l = decorative_text(str(item[0])+" ×"+str(count),19)
				place(l,field,Vector2(180,143+row*68),Vector2(340,42))
				if system_screen == "market":
					var unit: String = "сыра" if item[2] == "cheese" else "крысобаксов"
					system_action("Купить · %s %s" % [item[1],unit],buy_item.bind(key),540,143+row*68,240)
				else:
					system_action("Использовать "+str(item[0]),use_item.bind(key),510,143+row*68,310)
				row += 1
			system_action("Инвентарь" if system_screen == "market" else "Магазин",open_system.bind("inventory" if system_screen == "market" else "market"),740,470,200)
		"collection":
			var kinds: Array = SYSTEMS.discovered(data)
			for i in range(TYPES.size()):
				var x: float = 92+(i%4)*198
				var y: float = 130+int(i/4)*155
				var portrait = picture(field,portrait_art(make_rat(i,MIN_LEVEL[i])),Vector2(x+45,y),Vector2(90,83))
				if not kinds.has(i):
					portrait.modulate = Color(0.3,0.3,0.3)
				var caption = decorative_text(TYPES[i],14)
				caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				place(caption,field,Vector2(x,y+80),Vector2(180,25))
				if kinds.has(i) and not data["collection_claims"].has(i):
					system_action("+%s сыра" % SYSTEMS.REWARDS[i],claim_collection.bind(i),x,y+108,180)
		"rooms":
			var count: int = int(data["room_count"])
			place(decorative_text("Комнат: %s / 12" % count,25),field,Vector2(280,190),Vector2(400,50))
			system_action("Открыть комнату · %s сыра" % (count*150),expand_hideout,280,265,400)
		"quests":
			var keys = ["raid","dungeon","rats"]
			var labels = ["Успешные кражи","Победы в подземелье","Крысы в логове"]
			var values = [data["raid_wins"],data["dungeon_wins"],data["rats"].size()]
			var goals = [3,1,3]
			for i in range(3):
				place(decorative_text("%s · %s/%s" % [labels[i],values[i],goals[i]],20),field,Vector2(155,160+i*85),Vector2(400,40))
				if not data["quests_claimed"].has(keys[i]):
					system_action("Получить 10",claim_quest.bind(keys[i]),590,160+i*85,220)
		"dungeon":
			draw_dungeon()

func draw_dungeon() -> void:
	var d: Dictionary = data["dungeon"]
	if d.is_empty():
		place(decorative_text("Этаж %s · выбранная крыса: %s" % [data["dungeon_stage"],TYPES[int(data["rats"][selected]["kind"])]],20),field,Vector2(220,180),Vector2(600,40))
		system_action("Войти",begin_dungeon,380,270,200)
		return
	var r: Dictionary = data["rats"][int(d["rat"])]
	dungeon_rat = picture(field,rat_texture(r),Vector2(205,205),Vector2(155,175))
	dungeon_enemy = picture(field,BLACK,Vector2(610,205),Vector2(155,175))
	attach_original_animation(dungeon_rat,int(r["kind"]),"idle")
	attach_original_animation(dungeon_enemy,7,"idle")
	place(decorative_text("Страж" if int(d["stage"])%5 != 0 else "Босс",22),field,Vector2(620,140),Vector2(160,34))
	place(decorative_text("HP %s/%s" % [d["hp"],d["max_hp"]],20),field,Vector2(205,180),Vector2(190,30))
	place(decorative_text("HP %s/%s" % [d["enemy"],d["max_enemy"]],20),field,Vector2(610,180),Vector2(190,30))
	if str(d["result"]).is_empty():
		system_action("Атака",dungeon_action.bind(false),275,405,190)
		system_action("Защита",dungeon_action.bind(true),495,405,190)
	else:
		place(decorative_text("Победа! Награда получена." if d["result"] == "win" else "Крыса ранена.",22),field,Vector2(250,385),Vector2(460,36))
		system_action("Продолжить",finish_dungeon,380,430,200)

func buy_item(key: String) -> void:
	done("Предмет куплен." if SYSTEMS.buy(data,key) else "Недостаточно ресурсов.")

func use_item(key: String) -> void:
	done("Предмет использован." if SYSTEMS.use(data,key,selected,int(Time.get_unix_time_from_system())) else "Предмет сейчас нельзя использовать.")

func claim_collection(kind: int) -> void:
	done("Награда получена." if SYSTEMS.claim_collection(data,kind) else "Награда недоступна.")

func expand_hideout() -> void:
	done("Комната открыта." if SYSTEMS.expand_room(data) else "Недостаточно сыра или достигнут предел.")

func claim_quest(key: String) -> void:
	done("Задание выполнено." if SYSTEMS.claim_quest(data,key) else "Задание ещё не выполнено.")

func begin_dungeon() -> void:
	done("Подземелье открыто." if SYSTEMS.begin_dungeon(data,selected,int(Time.get_unix_time_from_system())) else "Выбери здоровую сытую крысу.")

func dungeon_action(guard: bool) -> void:
	var result: String = SYSTEMS.dungeon_turn(data,guard,int(Time.get_unix_time_from_system()))
	done("Победа!" if result == "win" else ("Поражение." if result == "loss" else "Ход завершён."))
	original_action(dungeon_rat,"attack" if not guard else "injured")
	original_action(dungeon_enemy,"injured" if result == "win" else "attack")

func finish_dungeon() -> void:
	if not str(data["dungeon"].get("result","")).is_empty():
		data["dungeon"] = {}
		done("Бой завершён.")

const PACK_NAME = "The-Rats-original-assets.zip"
const INSTALLED_PACK = "user://original_assets.zip"
var original_art: Dictionary = {}
var pack_dialog: FileDialog
var hud_node: Control
var original_active: bool = false

func load_original_pack(path: String, persist: bool = true) -> bool:
	var art: Dictionary = PACK_LOADER.read_pack(path)
	if art.is_empty():
		return false
	if persist and path != INSTALLED_PACK and not test_mode:
		var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
		var dest = FileAccess.open(INSTALLED_PACK,FileAccess.WRITE)
		if dest == null:
			return false
		dest.store_buffer(bytes)
		dest.close()
	original_art = art
	original_active = true
	var bank = ANIMATION_BANK.new()
	animation_bank = bank if bank.open_pack(path) else null
	return true

func detect_original_pack() -> void:
	if test_mode:
		return
	if load_original_pack(INSTALLED_PACK,false):
		return
	if load_original_pack("res://original_assets.zip",false):
		return
	var dir = OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)
	if not dir.is_empty():
		if not load_original_pack(dir.path_join(RESTORED_PACK_NAME)):
			load_original_pack(dir.path_join(PACK_NAME))

func original(name: String, fallback: Texture2D) -> Texture2D:
	return original_art.get(name,fallback) as Texture2D

func original_texture(tex: Texture2D) -> Texture2D:
	if not original_active:
		return tex
	var names = {
		ATTACK_ICON:"attack_button",BACK_BUTTON:"back_button",GO_BUTTON:"go_button",
		GOLD_ARROW:"arrow",FORWARD_ICON:"arrow",LIST_ICON:"rat_button",
		PROPERTIES:"skills_button",COLLECTION_ICON:"collection_button",SHOP_ICON:"shop_button",
		CLAN_ICON:"clan_button",CHEESE_PANEL:"cheese_counter",BUCKS_PANEL:"bucks_counter",
		CHEESE:"cheese",CHEESE_ONE:"cheese",CHEESE_TWO:"cheese_loot",
		CHEESE_THREE:"cheese_pack",CHEESE_FOUR:"cheese_pack",CHEESE_FIVE:"cheese_pack",
		BARREL:"barrel",THEFT_PANEL:"chance"
	}
	return original(names.get(tex,""),tex)

func portrait_art(r: Dictionary) -> Texture2D:
	var keys = ["gray_icon","premium_icon","angel_icon","demon_icon","vampire_icon","joker_icon","ratman_icon"]
	return original(keys[clampi(int(r["kind"]),0,keys.size()-1)],rat_texture(r))

func show_pack_dialog() -> void:
	if raiding or roster_open:
		return
	var dir = OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)
	if not dir.is_empty() and (load_original_pack(dir.path_join(RESTORED_PACK_NAME)) or load_original_pack(dir.path_join(PACK_NAME))):
		rebuild_original_ui()
		notify("Оригинальные ресурсы подключены.")
		return
	if not is_instance_valid(pack_dialog):
		pack_dialog = FileDialog.new()
		pack_dialog.title = "Выбери The-Rats-restored-assets.zip"
		pack_dialog.access = FileDialog.ACCESS_FILESYSTEM
		pack_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		pack_dialog.filters = PackedStringArray(["*.zip ; Пакет ресурсов"])
		pack_dialog.use_native_dialog = true
		pack_dialog.file_selected.connect(pack_selected)
		pack_dialog.visibility_changed.connect(pack_visibility_changed)
		add_child(pack_dialog)
	if not dir.is_empty() and DirAccess.dir_exists_absolute(dir):
		pack_dialog.current_dir = dir
	Input.emulate_mouse_from_touch = true
	pack_dialog.popup_centered_ratio(0.85)

func pack_visibility_changed() -> void:
	Input.emulate_mouse_from_touch = pack_dialog.visible

func pack_selected(path: String) -> void:
	Input.emulate_mouse_from_touch = false
	if load_original_pack(path):
		rebuild_original_ui()
		notify("Оригинальная графика загружена!")
	else:
		notify("ZIP не прочитан. Выбери пакет ресурсов, не APK.")

func rebuild_original_ui() -> void:
	apply_original_ambient()
	for tile in hud_node.get_children():
		for child in tile.get_children():
			if child is TextureRect and child.has_meta("counter"):
				child.texture = original(str(child.get_meta("counter")),child.texture)
				child.show()
	refresh()

const ENERGY_MAX = 10
const ENERGY_SECONDS = 300
const ROAD_SIGN = preload("res://assets/road_wall.png")
const FLOOR_TILE = preload("res://assets/floor_tile.png")
const CARVED_WALL = preload("res://assets/carved_wall.png")
const TENTACLE_WALL = preload("res://assets/tentacle_wall.png")
const ATTACK_PANEL = preload("res://assets/attack_panel.png")
const CHEESE_FOUR = preload("res://assets/cheese_four.png")
const CHEESE_FIVE = preload("res://assets/cheese_five.png")

# Screen touches have their own route; desktop mouse input still uses Godot GUI.
func _input(event: InputEvent) -> void:
	if is_instance_valid(pack_dialog) and pack_dialog.visible:
		return
	if not event is InputEventScreenTouch:
		return
	var touch := event as InputEventScreenTouch
	get_viewport().set_input_as_handled()
	if touch.pressed:
		if touch_index != -1:
			return
		touch_index = touch.index
		touch_origin = touch.position
		touch_target = null
		var buttons = get_tree().get_nodes_in_group("touch_action")
		buttons.reverse()
		for node in buttons:
			if node is BaseButton and node.is_visible_in_tree() and not node.disabled and node.is_inside_tree():
				var local: Vector2 = node.get_global_transform_with_canvas().affine_inverse() * touch.position
				if Rect2(Vector2.ZERO, node.size).has_point(local):
					touch_target = node
					set_pressed_visual(node, true)
					break
	elif touch.index == touch_index:
		var target: BaseButton = touch_target
		touch_index = -1
		touch_target = null
		if is_instance_valid(target):
			set_pressed_visual(target, false)
		if touch.canceled:
			return
		var distance: Vector2 = touch.position-touch_origin
		if not raiding and not roster_open and not panel_open and system_screen.is_empty() and absf(distance.x) > 100.0 and absf(distance.x) > absf(distance.y)*1.5:
			switch_room(1 if distance.x < 0 else -1)
			return
		if is_instance_valid(target) and target.is_inside_tree() and not target.disabled and distance.length() < 70.0:
			target.pressed.emit()

func register_touch(button: BaseButton, action: String) -> void:
	button.add_to_group("touch_action")
	button.set_meta("action",action)
	button.focus_mode = Control.FOCUS_NONE
	button.button_down.connect(set_pressed_visual.bind(button,true))
	button.button_up.connect(set_pressed_visual.bind(button,false))

func set_pressed_visual(button: BaseButton, down: bool) -> void:
	if not is_instance_valid(button):
		return
	button.modulate = Color(0.77,0.67,0.52,1.0) if down else Color.WHITE
	if button.has_meta("menu_icon"):
		button.pivot_offset = button.size * 0.5
		button.scale = Vector2(0.92,0.92) if down else Vector2.ONE

func decorative_text(text: String, font_size: int = 18) -> Label:
	var l = label_for(text,font_size)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_color_override("font_outline_color", Color("#29170e"))
	l.add_theme_constant_override("outline_size", 4)
	return l

func button_style(fill: Color, edge: Color, inset: int = 3) -> StyleBoxFlat:
	var st = StyleBoxFlat.new()
	st.bg_color = fill
	st.border_color = edge
	st.set_border_width_all(inset)
	st.set_corner_radius_all(8)
	st.shadow_color = Color(0.05,0.02,0.01,0.8)
	st.shadow_size = 3
	st.shadow_offset = Vector2(0,3)
	st.content_margin_left = 7
	st.content_margin_right = 7
	st.content_margin_top = 4
	st.content_margin_bottom = 4
	return st

func effect_text(text: String, point: Vector2, tint: Color) -> void:
	var l = decorative_text(text,24)
	l.modulate = tint
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	place(l,effects,point,Vector2(170,38))
	var tw = l.create_tween().set_parallel(true)
	tw.tween_property(l,"position:y",point.y-65,0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(l,"modulate:a",0.0,0.7).set_delay(0.2)
	tw.chain().tween_callback(l.queue_free)

func flash_rat(tint: Color) -> void:
	var rat = rat_nodes.get(selected)
	if not is_instance_valid(rat):
		return
	rat.modulate = tint
	rat.pivot_offset = rat.size * 0.5
	var tw = rat.create_tween().set_parallel(true)
	tw.tween_property(rat,"modulate",Color.WHITE,0.55)
	rat.scale = Vector2(1.13,1.13)
	tw.tween_property(rat,"scale",Vector2.ONE,0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func notify(text: String) -> void:
	if not is_instance_valid(toast_panel):
		return
	if is_instance_valid(toast_tween):
		toast_tween.kill()
	toast.text = text
	toast_panel.show()
	toast_panel.modulate.a = 1.0
	toast_tween = toast_panel.create_tween()
	toast_tween.tween_interval(2.4)
	toast_tween.tween_property(toast_panel,"modulate:a",0.0,0.3)
	toast_tween.tween_callback(toast_panel.hide)

func animate_transition() -> void:
	scene_fade.modulate.a = 0.75
	var tw = scene_fade.create_tween()
	tw.tween_property(scene_fade,"modulate:a",0.0,0.35)



func make_rat(kind: int = 0, level: int = 1) -> Dictionary:
	return {"kind":kind, "level":level, "feeds":level, "hungry":false, "heal_until":0, "skills":[0,0,0,0]}

func _ready() -> void:
	randomize()
	test_mode = "--gameplay-test" in OS.get_cmdline_user_args()
	load_game()
	SYSTEMS.init_data(data)
	detect_original_pack()
	build_ui()
	original_sfx = AudioStreamPlayer.new()
	original_sfx.volume_db = -10.0
	add_child(original_sfx)
	apply_original_ambient()
	last_energy_tick = int(Time.get_unix_time_from_system())
	restore_energy()
	refresh()

func load_game() -> void:
	data = {"cheese":100, "bucks":50, "souls":10, "elixirs":5, "xp":0, "rats":[make_rat(), make_rat()]}
	if not test_mode and FileAccess.file_exists(SAVE_PATH):
		var f = FileAccess.open(SAVE_PATH, FileAccess.READ)
		if f:
			var saved = JSON.parse_string(f.get_as_text())
			if saved is Dictionary and saved.get("rats", []) is Array and not saved["rats"].is_empty():
				data.merge(saved, true)

func save_game() -> void:
	SYSTEMS.discovered(data)
	if test_mode:
		return
	var f = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if not data.is_empty():
			save_game()

func _process(delta: float) -> void:
	motion_clock += delta
	next_refresh += delta
	if next_refresh < 1.0:
		return
	next_refresh = 0.0
	if raid_busy:
		return
	if restore_energy():
		save_game()
		update_energy_labels()
	for r in data.get("rats", []):
		if int(r.get("heal_until", 0)) > 0 and not injured(r):
			r["heal_until"] = 0
			save_game()
			refresh()
			break

func injured(r: Dictionary) -> bool:
	return float(r.get("heal_until", 0)) > Time.get_unix_time_from_system()

func label_for(text: String, size: int = 18) -> Label:
	var l = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color("#fff1ce"))
	return l

func button_for(text: String, callback: Callable) -> Button:
	var b = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(83,48)
	b.add_theme_font_size_override("font_size",13)
	b.add_theme_color_override("font_color",Color("#fff3c9"))
	b.add_theme_color_override("font_outline_color",Color("#241609"))
	b.add_theme_constant_override("outline_size",3)
	b.add_theme_stylebox_override("normal",button_style(Color("#65472a"),Color("#bd8c48"),2))
	b.add_theme_stylebox_override("hover",button_style(Color("#93703e"),Color("#f5d17c"),2))
	b.add_theme_stylebox_override("pressed",button_style(Color("#422a19"),Color("#e6b968"),2))
	var icons = {"Набег":ATTACK_ICON,"Кормить":CHEESE_ONE,"Умения":PROPERTIES,"Сундук":BARREL,"Бочка":BARREL,"Собрать всё":CHEESE_TWO,"В логово":EXIT_ICON,"Вернуться в логово":EXIT_ICON,"За души":GRAY,"Лечить":WOUNDED,"Скрестить":ANGEL,"Воровство":THEFT_PANEL,"Добыча":CHEESE_TWO,"Защита":PROPERTIES,"Атака":ATTACK_ICON,"Назад":EXIT_ICON}
	if icons.has(text):
		b.icon = icons[text]
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width",27)
	b.set_meta("menu_icon",true)
	b.pressed.connect(callback)
	register_touch(b,text)
	return b

func icon_action(parent: Control, tex: Texture2D, xy: Vector2, dimensions: Vector2, action: String, callback: Callable) -> TextureButton:
	var btn = image_button(parent,tex,xy,dimensions,callback,action)
	btn.set_meta("menu_icon",true)
	var caption = decorative_text(action,13)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	place(caption,parent,xy+Vector2(-12,dimensions.y-2),Vector2(dimensions.x+24,22))
	return btn

func animate_rat(pic: TextureButton, index: int, healthy: bool, moving: bool) -> void:
	pic.pivot_offset = pic.size * 0.5
	if attach_original_animation(pic,int(data["rats"][index]["kind"]),"idle" if healthy else "injured"):
		if healthy and moving:
			var start: Vector2 = pic.position
			var direction: float = -1.0 if index % 2 == 0 else 1.0
			var motion = pic.create_tween().set_loops()
			motion.tween_interval(2.0+float(index%3)*0.45)
			motion.tween_callback(func(): original_action(pic,"walk",true))
			motion.tween_property(pic,"position",start+Vector2(direction*24,-7),0.7)
			motion.tween_callback(func(): original_action(pic,"idle",true))
			motion.tween_interval(1.0)
			motion.tween_callback(func(): original_action(pic,"walk",true))
			motion.tween_property(pic,"position",start,0.7)
			motion.tween_callback(func(): original_action(pic,"idle",true))
		return
	var mat = ShaderMaterial.new()
	mat.shader = BODY_MOTION
	mat.set_shader_parameter("phase",float(index)*1.71)
	mat.set_shader_parameter("strength",0.0 if not healthy else 0.75)
	mat.set_shader_parameter("walking",0.0)
	pic.material = mat
	if not healthy or not moving:
		return
	var origin = pic.position
	var direction: float = -1.0 if index % 2 == 0 else 1.0
	var walk = pic.create_tween().set_loops()
	walk.tween_interval(1.7 + float(index%3)*0.45)
	walk.tween_callback(func(): mat.set_shader_parameter("walking",1.0))
	walk.tween_property(pic,"position",origin+Vector2(direction*24,-7),0.7).set_trans(Tween.TRANS_SINE)
	walk.tween_callback(func(): mat.set_shader_parameter("walking",0.0))
	walk.tween_interval(1.1)
	walk.tween_callback(func(): mat.set_shader_parameter("walking",1.0))
	walk.tween_property(pic,"position",origin,0.7).set_trans(Tween.TRANS_SINE)
	walk.tween_callback(func(): mat.set_shader_parameter("walking",0.0))

func toggle_rat_panel() -> void:
	panel_open = not panel_open
	menu_mode = ""
	refresh()

func panel_style() -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.20, 0.12, 0.065, 0.96)
	style.shadow_color = Color(0.03,0.02,0.01,0.8)
	style.shadow_size = 4
	style.border_color = Color("#b38a50")
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style

func place(node: Control, parent: Control, xy: Vector2, dimensions: Vector2) -> void:
	parent.add_child(node)
	node.position = xy
	node.size = dimensions

func picture(parent: Control, tex: Texture2D, xy: Vector2, dimensions: Vector2) -> TextureRect:
	var img = TextureRect.new()
	img.texture = original_texture(tex)
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(img, parent, xy, dimensions)
	return img

# Translate the Unity sprite rectangle (bottom-origin) to Godot's top-origin atlas.
func room_sprite(tex: Texture2D, rect: Rect2, center: Vector2, dimensions: Vector2, flipped: bool = false) -> void:
	var atlas = AtlasTexture.new()
	atlas.atlas = tex
	atlas.region = Rect2(rect.position.x, float(tex.get_height()) - rect.position.y - rect.size.y, rect.size.x, rect.size.y)
	var sprite = Sprite2D.new()
	sprite.texture = atlas
	sprite.position = center
	sprite.scale = dimensions / rect.size
	sprite.flip_h = flipped
	background.add_child(sprite)

func draw_room() -> void:
	clear_children(background)
	if original_active:
		draw_original_room()
		return
	# Layout measured from the supplied 1280x720 recording, scaled to 960x540.
	# Side and bottom black margins are part of the game scene, not card panels.
	var floor_tex = ENEMY if raiding else HOME
	var floor_rect = Rect2(10,44,762,529) if raiding else Rect2(37,121,787,547)
	room_sprite(floor_tex,floor_rect,Vector2(610,246),Vector2(780,386))
	var rear_wall = WALL
	var rear_rect = Rect2(1,16,985,347)
	if not raiding and home_room == 1:
		rear_wall = BANANA
		rear_rect = Rect2(0,1,734,266)
	room_sprite(rear_wall,rear_rect,Vector2(595,94),Vector2(772,188))
	room_sprite(SIDE,Rect2(24,11,156,618),Vector2(180,214),Vector2(83,421))
	room_sprite(SIDE,Rect2(24,11,156,618),Vector2(940,216),Vector2(73,421))
	room_sprite(ROAD_WALL,Rect2(0,2,734,269),Vector2(608,421),Vector2(780,72))

func draw_original_room() -> void:
	# Original tiles are untrimmed atlas crops; use their true aspect ratio.
	var floor: Texture2D = original("enemy_floor" if raiding else "floor",HOME)
	for row in range(2):
		for col in range(3):
			var tile = TextureRect.new()
			tile.texture = floor
			tile.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tile.stretch_mode = TextureRect.STRETCH_SCALE
			tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
			place(tile,background,Vector2(205+col*246,122+row*150),Vector2(246,150))
	var wall: Texture2D = original("enemy_wall" if raiding or home_room == 1 else "wall",WALL)
	picture(background,wall,Vector2(201,6),Vector2(746,260))
	var side: Texture2D = original("side",SIDE)
	picture(background,side,Vector2(164,55),Vector2(84,371))
	var right = picture(background,side,Vector2(901,55),Vector2(59,371))
	right.flip_h = true
	picture(background,original("front",ROAD_WALL),Vector2(202,384),Vector2(744,81))

func restore_energy() -> bool:
	var now: int = int(Time.get_unix_time_from_system())
	var old: int = int(data.get("energy",ENERGY_MAX))
	var since: int = int(data.get("energy_at",now))
	if old >= ENERGY_MAX:
		data["energy"] = ENERGY_MAX
		data["energy_at"] = now
		return false
	var ticks: int = maxi(0,int((now-since)/ENERGY_SECONDS))
	if ticks == 0:
		return false
	data["energy"] = mini(ENERGY_MAX,old+ticks)
	data["energy_at"] = now if int(data["energy"]) == ENERGY_MAX else since+ticks*ENERGY_SECONDS
	return true

func update_energy_labels() -> void:
	if is_instance_valid(energy_label):
		energy_label.text = "%s/%s" % [int(data.get("energy",ENERGY_MAX)),ENERGY_MAX]
	if is_instance_valid(energy_bar):
		energy_bar.text = "⚡ %s/%s" % [int(data.get("energy",ENERGY_MAX)),ENERGY_MAX]

func switch_room(direction: int) -> void:
	if raiding or roster_open:
		return
	home_room = clampi(home_room+direction,0,int(data["room_count"])-1)
	if home_room == 0:
		selected = mini(selected,2)
	panel_open = false
	refresh()

func wood_strip(parent: Control, xy: Vector2, dimensions: Vector2) -> Panel:
	var strip = Panel.new()
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style = StyleBoxFlat.new()
	style.bg_color = Color("#d0af73")
	style.border_color = Color("#8d7043")
	style.set_border_width_all(2)
	style.set_corner_radius_all(3)
	strip.add_theme_stylebox_override("panel",style)
	place(strip,parent,xy,dimensions)
	return strip

func paper_caption(parent: Control, text: String, xy: Vector2, dimensions: Vector2, font_size: int = 12) -> Label:
	var label = label_for(text,font_size)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color",Color("#482c16"))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	place(label,parent,xy,dimensions)
	return label

func reference_icon(parent: Control, tex: Texture2D, xy: Vector2, dimensions: Vector2, caption: String, action: String, cb: Callable) -> TextureButton:
	var btn = image_button(parent,tex,xy,dimensions,cb,action)
	btn.set_meta("menu_icon",true)
	paper_caption(parent,caption,xy+Vector2(-4,dimensions.y+1),Vector2(dimensions.x+8,23),12)
	return btn

func feed_rat(i: int) -> void:
	if raiding or i < 0 or i >= data["rats"].size():
		return
	selected = i
	feed()

func show_roster() -> void:
	if raid_busy or raiding:
		return
	restore_energy()
	if int(data.get("energy",ENERGY_MAX)) <= 0:
		notify("Энергия закончилась. Восстанавливается со временем.")
		return
	raid_party.clear()
	for i in range(data["rats"].size()):
		var r: Dictionary = data["rats"][i]
		if not injured(r) and not bool(r["hungry"]):
			raid_party.append(i)
		if raid_party.size() == 5:
			break
	if raid_party.is_empty():
		notify("Нет готовых к набегу крыс.")
		return
	roster_open = true
	panel_open = false
	refresh()

func toggle_party(i: int) -> void:
	if raid_party.has(i):
		raid_party.erase(i)
	elif raid_party.size() < 5:
		raid_party.append(i)
	refresh()

func cancel_roster() -> void:
	roster_open = false
	refresh()

func draw_roster() -> void:
	var veil = ColorRect.new()
	veil.color = Color(0,0,0,0.8)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(veil,field,Vector2.ZERO,Vector2(960,540))
	var heading = decorative_text("Выбери крыс для набега",22)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	place(heading,field,Vector2(270,162),Vector2(420,34))
	var rats: Array = data["rats"]
	for i in range(mini(rats.size(),10)):
		var r: Dictionary = rats[i]
		var xy = Vector2(260+(i%5)*90,205+int(i/5)*92)
		var frame = Panel.new()
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_theme_stylebox_override("panel",button_style(Color("#a68d62"),Color("#e9d7af") if raid_party.has(i) else Color("#675741"),4))
		place(frame,field,xy,Vector2(76,85))
		var portrait = image_button(field,portrait_art(r),xy+Vector2(6,5),Vector2(64,62),toggle_party.bind(i),"Отряд %s" % i)
		portrait.disabled = injured(r) or bool(r["hungry"])
		var tag = decorative_text(("✓ " if raid_party.has(i) else "")+str(r["level"]),18)
		tag.modulate = Color("#78f453") if raid_party.has(i) else Color.WHITE
		place(tag,field,xy+Vector2(11,60),Vector2(65,23))
	var start = image_button(field,GO_BUTTON,Vector2(410,410),Vector2(140,67),go_raid,"Начать набег")
	start.disabled = raid_party.is_empty()
	var title = decorative_text("Вперёд!",20)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	place(title,field,Vector2(410,428),Vector2(140,33))
	image_button(field,BACK_BUTTON,Vector2(865,440),Vector2(70,70),cancel_roster,"Отмена")

func build_ui() -> void:
	var black = ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(black)
	background = Control.new()
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(background, self, Vector2.ZERO, Vector2(960,540))
	field = Control.new()
	field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(field, self, Vector2.ZERO, Vector2(960,540))
	var hud = Control.new()
	hud_node = hud
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(hud,self,Vector2(12,6),Vector2(936,64))
	for i in range(4):
		var tile = Control.new()
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# Save the resource order used by the gameplay tests, but match the video layout.
		var xx: float = [339.0,174.0,514.0,790.0][i]
		place(tile,hud,Vector2(xx,0),Vector2(165,56))
		if i < 2:
			picture(tile,CHEESE_PANEL if i == 0 else BUCKS_PANEL,Vector2(0,0),Vector2(165,56))
		elif i == 2:
			var plaque = Panel.new()
			plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
			plaque.add_theme_stylebox_override("panel",button_style(Color("#168e9b"),Color("#bd9d5a"),3))
			place(plaque,tile,Vector2(38,12),Vector2(117,28))
			picture(tile,original("souls",ANGEL),Vector2(0,0),Vector2(55,52))
		else:
			tile.hide()
		if i < 3:
			var overlay = picture(tile,original(["cheese_counter","bucks_counter","souls_counter"][i],CHEESE_PANEL),Vector2(0,0),Vector2(165,56))
			overlay.set_meta("counter",["cheese_counter","bucks_counter","souls_counter"][i])
			overlay.visible = original_active
		var amount = decorative_text("0",20)
		amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		place(amount,tile,Vector2(59,12),Vector2(97,34))
		resource_labels.append(amount)
	header = decorative_text("",15)
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	place(header,hud,Vector2(22,18),Vector2(100,40))
	rat_panel = Panel.new()
	rat_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rat_panel.add_theme_stylebox_override("panel",panel_style())
	place(rat_panel,self,Vector2(465,265),Vector2(398,170))
	profile_pic = picture(rat_panel,GRAY,Vector2(6,5),Vector2(59,63))
	profile_title = decorative_text("",17)
	place(profile_title,rat_panel,Vector2(70,7),Vector2(320,25))
	profile_state = decorative_text("",13)
	place(profile_state,rat_panel,Vector2(70,32),Vector2(320,26))
	notice = decorative_text("",15)
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	place(notice,self,Vector2(20,445),Vector2(500,34))
	notice.hide()
	actions = GridContainer.new()
	actions.columns = 4
	actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	actions.add_theme_constant_override("h_separation",4)
	actions.add_theme_constant_override("v_separation",4)
	place(actions,rat_panel,Vector2(7,65),Vector2(384,99))
	effects = Control.new()
	effects.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(effects,self,Vector2.ZERO,Vector2(960,540))
	toast_panel = Panel.new()
	toast_panel.add_theme_stylebox_override("panel",panel_style())
	toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(toast_panel,effects,Vector2(275,92),Vector2(410,56))
	toast = decorative_text("",17)
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	place(toast,toast_panel,Vector2(8,3),Vector2(394,50))
	toast_panel.hide()
	scene_fade = ColorRect.new()
	scene_fade.color = Color("#17100c")
	scene_fade.modulate.a = 0.0
	scene_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(scene_fade,effects,Vector2.ZERO,Vector2(960,540))
	heal_audio = AudioStreamPlayer.new()
	heal_audio.stream = HEAL_SOUND
	heal_audio.volume_db = -12.0
	add_child(heal_audio)
	room_music = AudioStreamPlayer.new()
	room_music.stream = HOME_MUSIC
	room_music.volume_db = -18.0
	room_music.finished.connect(func(): room_music.play())
	add_child(room_music)
	raid_music = AudioStreamPlayer.new()
	raid_music.stream = RAID_MUSIC
	raid_music.volume_db = -18.0
	raid_music.finished.connect(func(): raid_music.play())
	add_child(raid_music)

func image_button(parent: Control, tex: Texture2D, xy: Vector2, dimensions: Vector2, callback: Callable, hint: String) -> TextureButton:
	var btn = TextureButton.new()
	btn.texture_normal = original_texture(tex)
	btn.texture_pressed = btn.texture_normal
	btn.texture_hover = btn.texture_normal
	btn.ignore_texture_size = true
	btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	btn.pressed.connect(callback)
	btn.tooltip_text = hint
	register_touch(btn,hint)
	place(btn, parent, xy, dimensions)
	return btn

func change_page(delta: int) -> void:
	page = clampi(page + delta, 0, (data["rats"].size()-1)/6)
	selected = page * 6
	refresh()

func collect_barrel() -> void:
	if int(data.get("pending_cheese",0)) <= 0:
		return
	loot_open = true
	play_original_sound("barrel_4")
	message = "Бочка открыта! Нажимай на кусочки сыра или собери всё сразу."
	refresh()
	effect_text("Бочка открыта!",Vector2(705,290),Color("#ffe09c"))

func take_cheese(amount: int) -> void:
	var pending: int = int(data.get("pending_cheese",0))
	var collected: int = mini(pending, amount)
	if collected <= 0:
		return
	data["pending_cheese"] = pending - collected
	data["cheese"] += collected
	if int(data["pending_cheese"]) == 0:
		loot_open = false
	done("Собрано %s сыра. Осталось %s." % [collected,data["pending_cheese"]])
	play_original_sound("collect_home_cheese_small_1")
	effect_text("+%s сыр" % collected,Vector2(385,150),Color("#ffd35c"))
	var flying = picture(effects,CHEESE_ONE,Vector2(530,170),Vector2(46,46))
	var flight = flying.create_tween()
	flight.tween_property(flying,"position",Vector2(65,20),0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	flight.tween_callback(flying.queue_free)

func take_all_cheese() -> void:
	take_cheese(int(data.get("pending_cheese",0)))

func update_music() -> void:
	if raiding:
		if room_music.playing:
			room_music.stop()
		if not raid_music.playing:
			raid_music.play()
	else:
		if raid_music.playing:
			raid_music.stop()
		if not room_music.playing:
			room_music.play()

func clear_children(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()

func rat_texture(r: Dictionary) -> Texture2D:
	if injured(r):
		return WOUNDED
	match int(r["kind"]):
		2: return ANGEL
		3, 4, 5, 6: return BLACK
		_: return GRAY

func refresh() -> void:
	var rats: Array = data["rats"]
	selected = clampi(selected,0,rats.size()-1)
	page = int(selected / 6)
	draw_room()
	update_music()
	header.text = "♛ " + str(1+int(int(data.get("xp",0))/100)) if not raiding else ""
	rat_panel.visible = panel_open and not raiding and system_screen.is_empty()
	var values = ["cheese","bucks","souls","elixirs"]
	for i in range(4):
		resource_labels[i].text = str(data[values[i]])
	var room_id: int = 1 if raiding else 0
	if last_room != room_id:
		last_room = room_id
		animate_transition()
	rat_nodes.clear()
	raid_buttons.clear()
	clear_children(field)
	clear_children(actions)
	if raiding:
		draw_raid()
	else:
		draw_home()
		if roster_open:
			# Remove clickable home controls while the selection overlay is active.
			for node in get_tree().get_nodes_in_group("touch_action"):
				if node is BaseButton and field.is_ancestor_of(node):
					node.disabled = true
			draw_roster()
		var r: Dictionary = rats[selected]
		profile_pic.texture = portrait_art(r)
		profile_title.text = TYPES[int(r["kind"])] + "  •  ур. " + str(r["level"])
		profile_state.text = ("Ранена" if injured(r) else ("Голодна" if r["hungry"] else "Готова")) + "  | Кормления: " + str(r["feeds"]) + "  | Эликсиры: " + str(data["elixirs"])
		if menu_mode == "skills":
			for i in range(4):
				actions.add_child(button_for(SKILLS[i],upgrade.bind(i)))
			actions.add_child(button_for("Назад",close_menu))
		elif menu_mode == "shop":
			actions.add_child(button_for("За души",create_rat))
			actions.add_child(button_for("Сундук",daily))
			actions.add_child(button_for("Назад",close_menu))
		else:
			actions.add_child(button_for("Кормить",feed))
			actions.add_child(button_for("Умения",skill_menu))
			actions.add_child(button_for("Скрестить",breed))
			actions.add_child(button_for("Лечить",heal))
			actions.add_child(button_for("За души",create_rat))
			actions.add_child(button_for("Сундук",daily))
			actions.add_child(button_for("Закрыть",toggle_rat_panel))
		if not system_screen.is_empty():
			draw_system()

func draw_home() -> void:
	var rats: Array = data["rats"]
	var spots = [Vector2(441,292),Vector2(560,327),Vector2(705,229),Vector2(400,370),Vector2(610,234),Vector2(790,342)]
	var start_index: int = home_room*3
	var end_index: int = mini(start_index+3,rats.size())
	for i in range(start_index,end_index):
		var r: Dictionary = rats[i]
		var point: Vector2 = spots[i-start_index]
		var pic = image_button(field,rat_texture(r),point-Vector2(47,64),Vector2(94,112),select_rat.bind(i),"Крыса %s" % i)
		rat_nodes[i] = pic
		animate_rat(pic,i,not injured(r),not bool(r["hungry"]) and (not panel_open or i != selected))
		if bool(r["hungry"]) and not injured(r):
			var bubble = Panel.new()
			bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var cloud = StyleBoxFlat.new()
			cloud.bg_color = Color("#f8f4e4")
			cloud.set_corner_radius_all(23)
			bubble.add_theme_stylebox_override("panel",cloud)
			place(bubble,field,point+Vector2(-30,-112),Vector2(60,47))
			image_button(field,CHEESE_ONE,point+Vector2(-19,-110),Vector2(38,35),feed_rat.bind(i),"Покормить %s" % i)
			paper_caption(field,"×%s" % r["level"],point+Vector2(-27,-83),Vector2(54,22),13)
			var dot = label_for("●",10)
			place(dot,field,point+Vector2(-2,-66),Vector2(18,16))
		elif injured(r):
			var wound = decorative_text("✚",21)
			wound.modulate = Color("#ff785a")
			place(wound,field,point+Vector2(-8,-92),Vector2(30,26))
	wood_strip(field,Vector2(120,500),Vector2(216,40))
	var attack_button = image_button(field,ATTACK_ICON,Vector2(124,412),Vector2(114,104),show_roster,"Набег")
	attack_button.set_meta("menu_icon",true)
	paper_caption(field,"Атаковать!",Vector2(124,512),Vector2(115,25),15)
	energy_bar = decorative_text("⚡ 10/10",19)
	place(energy_bar,field,Vector2(246,506),Vector2(90,30))
	update_energy_labels()
	wood_strip(field,Vector2(576,500),Vector2(378,40))
	reference_icon(field,LIST_ICON,Vector2(582,455),Vector2(55,51),"Крысы","Крысы",toggle_rat_panel)
	reference_icon(field,PROPERTIES,Vector2(644,455),Vector2(55,51),"Умения","Умения",open_skills)
	reference_icon(field,COLLECTION_ICON,Vector2(706,455),Vector2(55,51),"Коллекции","Коллекция",open_collection)
	reference_icon(field,SHOP_ICON,Vector2(768,455),Vector2(55,51),"Магазин","Магазин",open_shop)
	reference_icon(field,original("chest_button",BARREL),Vector2(830,455),Vector2(55,51),"Сундук","Сундук",daily)
	reference_icon(field,FORWARD_ICON,Vector2(892,455),Vector2(55,51),"Комната","Комната",switch_room.bind(1 if home_room < int(data["room_count"])-1 else -home_room))
	reference_icon(field,original("pyramid_button",ATTACK_ICON),Vector2(365,455),Vector2(55,51),"Подземелье","Подземелье",open_system.bind("dungeon"))
	reference_icon(field,original("journal_button",PROPERTIES),Vector2(431,455),Vector2(55,51),"Задания","Задания",open_system.bind("quests"))
	reference_icon(field,original("slot",BARREL),Vector2(497,455),Vector2(55,51),"Расширить","Расширить",open_system.bind("rooms"))
	var sound_button = button_for("♪",toggle_sound)
	place(sound_button,field,Vector2(12,476),Vector2(65,49))
	var pack_button = button_for("Ресурсы" if not original_active else "APK ✓",show_pack_dialog)
	pack_button.custom_minimum_size = Vector2(102,39)
	place(pack_button,field,Vector2(12,420),Vector2(102,39))
	var pending: int = int(data.get("pending_cheese",0))
	if pending > 0:
		if loot_open:
			var count: int = mini(pending,5)
			var amount: int = ceili(float(pending)/count)
			for i in range(count):
				var art = [CHEESE_ONE,CHEESE_TWO,CHEESE_THREE]
				var piece = image_button(field,art[i%3],Vector2(360+i*72,120),Vector2(60,65),take_cheese.bind(amount),"Кусок сыра %s" % i)
				var landing: Vector2 = piece.position
				piece.position = Vector2(800,335)
				var pop = piece.create_tween()
				pop.tween_property(piece,"position",landing,0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			place(button_for("Собрать всё",take_all_cheese),field,Vector2(745,260),Vector2(155,48))
		else:
			var barrel = image_button(field,BARREL,Vector2(785,300),Vector2(110,105),collect_barrel,"Бочка")
			var bob = barrel.create_tween().set_loops()
			bob.tween_property(barrel,"position:y",294,0.6)
			bob.tween_property(barrel,"position:y",300,0.6)
	else:
		picture(field,CHEESE,Vector2(797,323),Vector2(96,90))
	if rats.size() > 6:
		var prev = image_button(field,FORWARD_ICON,Vector2(175,290),Vector2(45,42),change_page.bind(-1),"◀")
		prev.flip_h = true
		image_button(field,FORWARD_ICON,Vector2(895,290),Vector2(45,42),change_page.bind(1),"▶")

func toggle_sound() -> void:
	sound_on = not sound_on
	room_music.volume_db = -18.0 if sound_on else -80.0
	raid_music.volume_db = -18.0 if sound_on else -80.0
	heal_audio.volume_db = -12.0 if sound_on else -80.0
	notify("Звук включён" if sound_on else "Звук выключен")

func open_skills() -> void:
	panel_open = true
	menu_mode = "skills"
	refresh()

func open_shop() -> void:
	open_system("market")

func open_collection() -> void:
	open_system("collection")

func close_menu() -> void:
	menu_mode = ""
	refresh()

func draw_raid() -> void:
	var rats: Array = data["rats"]
	for i in range(4):
		var positions = [Vector2(295,278),Vector2(412,337),Vector2(752,280),Vector2(817,335)]
		var guard_art = [ANGEL,WOUNDED,BLACK,GRAY]
		var guard = picture(field,guard_art[i],positions[i],Vector2(92,100))
		guard.flip_h = i%2 == 0
		guard.pivot_offset = guard.size*0.5
		attach_original_animation(guard,[2,0,3,0][i],"injured" if i == 1 else "idle")
		var sway = guard.create_tween().set_loops()
		sway.tween_property(guard,"rotation",0.035,0.8+i*0.1)
		sway.tween_property(guard,"rotation",-0.035,0.8+i*0.1)
		if i == 2:
			raid_enemy = guard
	for slot in range(raid_party.size()):
		var i: int = raid_party[slot]
		var y: float = 49.0 + slot*77
		var frame = Panel.new()
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_theme_stylebox_override("panel",button_style(Color("#ae9871"),Color("#f1dbab"),4))
		place(frame,field,Vector2(12,y),Vector2(58,70))
		var portrait = image_button(field,portrait_art(rats[i]),Vector2(17,y+5),Vector2(48,52),select_raid_rat.bind(i),"Выбрать крысу %s" % i)
		var badge = decorative_text("✓" if raid_used.has(i) else str(rats[i]["level"]),20)
		badge.modulate = Color("#7dff5e") if raid_used.has(i) else Color("#ffce93")
		place(badge,field,Vector2(47,y+44),Vector2(31,28))
		if original_active and raid_used.has(i):
			badge.hide()
			picture(field,original("tick",CHEESE),Vector2(42,y+43),Vector2(32,27))
		portrait.disabled = raid_used.has(i) or injured(rats[i]) or bool(rats[i]["hungry"])
	
	for i in range(raid_points.size()):
		if raid_taken.has(i):
			continue
		var art = [CHEESE_ONE,CHEESE_TWO,CHEESE_THREE,CHEESE_FOUR,CHEESE_FIVE]
		var p: Vector2 = raid_points[i]
		var marker = Panel.new()
		marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marker.add_theme_stylebox_override("panel",button_style(Color(0.1,0.1,0.1,0.1),Color("#ad3030") if i == raid_target else Color("#889a9d"),3))
		place(marker,field,p+Vector2(-8,48),Vector2(83,27))
		marker.modulate = Color(0.55,1.0,0.45,0.8) if raid_target >= 0 else Color(1,1,1,0.35)
		var goal = image_button(field,art[i],p,Vector2(72,73),choose_target.bind(i),"Цель %s" % i)
		raid_buttons[i] = goal
		var number = decorative_text(str(raid_values[i]),17)
		place(number,field,p+Vector2(25,49),Vector2(29,22))
	wood_strip(field,Vector2(870,500),Vector2(82,40))
	var back = image_button(field,BACK_BUTTON,Vector2(862,432),Vector2(90,81),go_home,"Вернуться в логово")
	back.set_meta("menu_icon",true)
	var back_caption = decorative_text("Назад",17)
	back_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	place(back_caption,field,Vector2(860,510),Vector2(94,26))
	var loot = picture(field,BARREL,Vector2(864,278),Vector2(80,85))
	var total = decorative_text(str(raid_cheese),22)
	place(total,field,loot.position+Vector2(23,56),Vector2(54,27))
	var remaining = decorative_text(str(raid_party.size()-raid_used.size()),21)
	place(remaining,field,Vector2(18,469),Vector2(50,36))
	picture(field,ATTACK_PANEL,Vector2(22,452),Vector2(58,62))
	if raid_target >= 0 and not raid_taken.has(raid_target) and not raid_used.has(selected):
		draw_target_card()

func draw_target_card() -> void:
	var r: Dictionary = data["rats"][selected]
	target_card = Control.new()
	target_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(target_card,field,Vector2(318,144),Vector2(154,200))
	var board = Panel.new()
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.add_theme_stylebox_override("panel",button_style(Color("#c49b58"),Color("#e9d39b"),3))
	place(board,target_card,Vector2(17,21),Vector2(120,169))
	var meter = Panel.new()
	meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meter.add_theme_stylebox_override("panel",button_style(Color("#237a35"),Color("#dce8c0"),4))
	place(meter,target_card,Vector2(34,0),Vector2(87,38))
	var pct = decorative_text("%s%%" % roundi(steal_chance(r)*100),21)
	pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	place(pct,meter,Vector2(0,0),Vector2(87,37))
	picture(board,portrait_art(r),Vector2(16,25),Vector2(88,91))
	var title = decorative_text("Крыса · ур. %s" % r["level"],13)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	place(title,board,Vector2(0,112),Vector2(120,22))
	var left = image_button(target_card,GOLD_ARROW,Vector2(-28,75),Vector2(49,53),cycle_raid_rat.bind(-1),"Предыдущая")
	left.flip_h = true
	image_button(target_card,GOLD_ARROW,Vector2(134,75),Vector2(49,53),cycle_raid_rat.bind(1),"Следующая")
	var go = image_button(target_card,GO_BUTTON,Vector2(31,151),Vector2(94,46),steal,"Вперёд!")
	go.set_meta("menu_icon",true)
	var go_caption = decorative_text("Вперёд!",17)
	go_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	place(go_caption,target_card,Vector2(31,156),Vector2(94,35))

func change_raid_page(delta: int) -> void:
	raid_page = clampi(raid_page+delta,0,int((data["rats"].size()-1)/5))
	refresh()

func can_raid(i: int) -> bool:
	var r: Dictionary = data["rats"][i]
	return (not raiding or raid_party.has(i)) and not raid_used.has(i) and not injured(r) and not bool(r["hungry"])

func select_raid_rat(i: int) -> void:
	if raid_busy or not can_raid(i):
		return
	selected = i
	refresh()

func cycle_raid_rat(direction: int) -> void:
	var count: int = data["rats"].size()
	for step in range(1,count+1):
		var i: int = posmod(selected+direction*step,count)
		if can_raid(i):
			select_raid_rat(i)
			return

func choose_target(i: int) -> void:
	if raid_busy or raid_taken.has(i):
		return
	if not can_raid(selected):
		cycle_raid_rat(1)
	if not can_raid(selected):
		notify("Все крысы уже участвовали или не готовы.")
		return
	raid_target = i
	refresh()

func select_rat(i: int) -> void:
	if raid_busy or raiding or roster_open:
		return
	selected = i
	menu_mode = ""
	panel_open = true
	var r: Dictionary = data["rats"][selected]
	message = "Выбрана крыса. " + ("Нажми «Кормить»." if r["hungry"] else ("Нажми «Лечить» или дождись восстановления." if injured(r) else "Можно отправить на набег."))
	refresh()

func done(text: String) -> void:
	message = text
	save_game()
	refresh()
	notify(text)

func go_raid() -> void:
	if raid_busy or raiding or raid_party.is_empty():
		return
	restore_energy()
	if int(data.get("energy",ENERGY_MAX)) <= 0:
		notify("Недостаточно энергии.")
		return
	raid_used.clear()
	raid_taken.clear()
	raid_target = -1
	raid_cheese = 0
	raid_page = 0
	selected = raid_party[0]
	data["energy"] = int(data.get("energy",ENERGY_MAX))-1
	if int(data["energy"]) == ENERGY_MAX-1:
		data["energy_at"] = int(Time.get_unix_time_from_system())
	raid_result = false
	panel_open = false
	roster_open = false
	raiding = true
	done("Выбери кусочек сыра и крысу.")

func go_home() -> void:
	if raid_busy:
		return
	raiding = false
	raid_result = false
	raid_target = -1
	panel_open = false
	roster_open = false
	menu_mode = ""
	done("Ты вернулся в логово. Собери добычу из бочки.")

func steal_chance(r: Dictionary) -> float:
	return clampf(0.55 + (int(r["level"])-1) * 0.008 + int(r["skills"][0]) * 0.01, 0.55, 0.95)

func steal() -> void:
	if not raiding or raid_busy or raid_target < 0 or not can_raid(selected) or raid_taken.has(raid_target):
		return
	var i: int = selected
	var target: int = raid_target
	var r: Dictionary = data["rats"][i]
	var p: Vector2 = raid_points[target]
	raid_busy = true
	if is_instance_valid(target_card):
		target_card.hide()
	for node in get_tree().get_nodes_in_group("touch_action"):
		if node is BaseButton:
			node.disabled = true
	var runner = picture(field,rat_texture(r),raid_start,Vector2(92,100))
	var animated: bool = attach_original_animation(runner,int(r["kind"]),"walk")
	play_original_sound("theft_start")
	runner.flip_h = true
	runner.pivot_offset = runner.size*0.5
	var walk = runner.create_tween()
	walk.tween_property(runner,"position",p-Vector2(20,52),0.65).set_trans(Tween.TRANS_SINE)
	if not animated:
		var gait = runner.create_tween().set_loops(4)
		gait.tween_property(runner,"rotation",-0.075,0.08)
		gait.tween_property(runner,"rotation",0.075,0.08)
	await walk.finished
	var success: bool = randf() < steal_chance(r)
	raid_used[i] = true
	if success:
		original_action(runner,"steal")
		play_original_sound("theft_success")
		var reward: int = raid_values[target]
		raid_taken[target] = true
		raid_cheese += reward
		data["pending_cheese"] = int(data.get("pending_cheese",0)) + reward
		data["xp"] += 5
		data["raid_wins"] = int(data["raid_wins"])+1
		r["hungry"] = true
		save_game()
		if raid_buttons.has(target) and is_instance_valid(raid_buttons[target]):
			raid_buttons[target].hide()
		var carry = picture(field,CHEESE_ONE,p,Vector2(42,44))
		var flight = carry.create_tween()
		flight.tween_property(carry,"position",Vector2(880,300),0.42)
		flight.tween_callback(carry.queue_free)
		effect_text("+%s" % reward,p-Vector2(40,40),Color("#ffd35c"))
	else:
		r["heal_until"] = int(Time.get_unix_time_from_system()) + 15
		save_game()
		runner.modulate = Color("#ff8989")
		original_action(runner,"fail")
		play_original_sound("theft_fail")
		if is_instance_valid(raid_enemy):
			original_action(raid_enemy,"attack")
			var strike = raid_enemy.create_tween()
			var origin: Vector2 = raid_enemy.position
			strike.tween_property(raid_enemy,"position",p-Vector2(5,90),0.14)
			strike.tween_property(raid_enemy,"position",origin,0.14)
		effect_text("Ранение!",p-Vector2(40,40),Color("#ff8b7b"))
	if animated:
		await get_tree().create_timer(0.7).timeout
		original_action(runner,"walk",true)
	runner.flip_h = false
	var retreat = runner.create_tween()
	retreat.tween_property(runner,"position",raid_start,0.44)
	await retreat.finished
	raid_target = -1
	raid_busy = false
	raid_result = true
	done("Кража удалась! Выбери следующую крысу." if success else "Крыса ранена. Можно отправить другую.")

func feed() -> void:
	var r: Dictionary = data["rats"][selected]
	if injured(r) or not r["hungry"]:
		done("Кормить можно только здоровую голодную крысу.")
		return
	if int(data["cheese"]) < int(r["level"]):
		done("Недостаточно сыра.")
		return
	data["cheese"] -= int(r["level"])
	r["hungry"] = false
	if int(r["level"]) < MAX_LEVEL[int(r["kind"])]:
		r["feeds"] = int(r["feeds"]) - 1
		if int(r["feeds"]) <= 0:
			r["level"] += 1
			r["feeds"] = r["level"]
	data["xp"] += 1
	done("Крыса накормлена.")
	original_action(rat_nodes.get(selected),"eat")
	play_original_sound("feeding_1_1")
	flash_rat(Color("#ffd96a"))
	var rat = rat_nodes.get(selected)
	if is_instance_valid(rat):
		var snack = picture(effects,CHEESE_ONE,rat.position+Vector2(56,44),Vector2(35,35))
		var chew = snack.create_tween()
		chew.tween_property(snack,"scale",Vector2(0.1,0.1),0.4)
		chew.tween_callback(snack.queue_free)
	effect_text("Сытость +",Vector2(300,210),Color("#ffe090"))

func heal() -> void:
	var r: Dictionary = data["rats"][selected]
	if not injured(r):
		done("Крыса здорова.")
		return
	if int(data["bucks"]) < 10:
		done("Нужно 10 крысобаксов.")
		return
	data["bucks"] -= 10
	r["heal_until"] = 0
	done("Крыса вылечена.")
	original_action(rat_nodes.get(selected),"heal")
	if animation_bank != null:
		play_original_sound("bandage_1")
	elif sound_on:
		heal_audio.play()
	flash_rat(Color("#a6ffbc"))
	effect_text("Лечение +",Vector2(300,210),Color("#9af7a5"))

func create_rat() -> void:
	if data["rats"].size() >= int(data["room_count"])*3:
		done("В логове нет места. Открой новую комнату.")
		return
	if int(data["souls"]) < 15:
		done("Нужно 15 душ.")
		return
	data["souls"] -= 15
	data["rats"].append(make_rat())
	selected = data["rats"].size() - 1
	home_room = int(selected/3)
	done("Новая крыса появилась в логове.")
	original_action(rat_nodes.get(selected),"birth")
	play_original_sound("birth")
	flash_rat(Color("#eac0ff"))
	effect_text("Новая крыса!",Vector2(300,205),Color("#eac0ff"))

func breed() -> void:
	if not data["dungeon"].is_empty():
		done("Сначала заверши подземелье.")
		return
	var rats: Array = data["rats"]
	var r: Dictionary = rats[selected]
	if injured(r) or int(r["kind"]) >= TYPES.size()-1 or int(r["level"]) < MAX_LEVEL[int(r["kind"])]:
		done("Нужны две здоровые крысы одного вида максимального уровня.")
		return
	var partner: int = -1
	for i in range(rats.size()):
		var other: Dictionary = rats[i]
		if i != selected and other["kind"] == r["kind"] and other["level"] == r["level"] and not injured(other):
			partner = i
			break
	if partner < 0 or int(data["elixirs"]) < 1:
		done("Нужен подходящий партнёр и любовный эликсир.")
		return
	var kind: int = int(r["kind"]) + 1
	var child: Dictionary = make_rat(kind, MIN_LEVEL[kind])
	for i in range(4):
		child["skills"][i] = int(r["skills"][i]) + int(rats[partner]["skills"][i])
	rats.remove_at(maxi(selected, partner))
	rats.remove_at(mini(selected, partner))
	rats.append(child)
	data["elixirs"] -= 1
	selected = rats.size()-1
	done("Эволюция: " + TYPES[kind])
	original_action(rat_nodes.get(selected),"levelup")
	play_original_sound("rats_merge_2")
	flash_rat(Color("#ffe3a3"))
	effect_text("Эволюция!",Vector2(300,205),Color("#ffe3a3"))

func skill_menu() -> void:
	open_skills()

func upgrade(i: int) -> void:
	var r: Dictionary = data["rats"][selected]
	var cost: int = UPGRADE_COST[int(r["kind"])]
	if int(data["cheese"]) < cost:
		done("Для улучшения нужно %s сыра." % cost)
		return
	data["cheese"] -= cost
	r["skills"][i] += 1
	done("Умение улучшено: " + SKILLS[i])

func daily() -> void:
	var now: int = int(Time.get_unix_time_from_system())
	if now < int(data.get("daily_at", 0)):
		done("Следующий сундук через %s мин." % ceili((int(data["daily_at"])-now)/60.0))
		return
	data["daily_at"] = now + 86400
	data["cheese"] += 100
	data["souls"] += 15
	data["elixirs"] += 1
	done("Сундук: 100 сыра, 15 душ, 1 эликсир.")
