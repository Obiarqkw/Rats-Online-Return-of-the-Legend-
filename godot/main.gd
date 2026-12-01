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
var panel_open: bool = true
var raid_enemy: TextureRect
var raid_goal: TextureButton
var motion_clock: float = 0.0
const BODY_MOTION = preload("res://rat_motion.gdshader")

# Screen touches have their own route; desktop mouse input still uses Godot GUI.
func _input(event: InputEvent) -> void:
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
		if is_instance_valid(target) and target.is_inside_tree() and not target.disabled and not touch.canceled and touch.position.distance_to(touch_origin) < 70.0:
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
	build_ui()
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
	rat_panel.visible = panel_open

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
	img.texture = tex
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
	# Positions and scale are derived from the Unity cameras and sprite transforms.
	if raiding:
		room_sprite(ENEMY, Rect2(10,44,762,529), Vector2(495,289), Vector2(868,471))
		room_sprite(BANANA, Rect2(0,1,734,266), Vector2(498,192), Vector2(911,330))
		room_sprite(SIDE, Rect2(24,11,156,618), Vector2(58,288), Vector2(120,474))
		room_sprite(SIDE, Rect2(24,11,156,618), Vector2(947,292), Vector2(120,474), true)
	else:
		room_sprite(HOME, Rect2(37,121,787,547), Vector2(476,429), Vector2(711,444))
		room_sprite(WALL, Rect2(1,16,985,347), Vector2(485,123), Vector2(755,266))
		room_sprite(ARCH, Rect2(12,6,167,617), Vector2(102,274), Vector2(144,534))
		room_sprite(SIDE, Rect2(24,11,156,618), Vector2(862,279), Vector2(135,535))
		room_sprite(ROAD_WALL,Rect2(0,2,734,269),Vector2(480,490),Vector2(750,260))

func build_ui() -> void:
	var black = ColorRect.new()
	black.color = Color("#201913")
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
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(hud,self,Vector2(12,6),Vector2(936,64))
	for i in range(4):
		var tile = Control.new()
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		place(tile,hud,Vector2(12+i*174,4),Vector2(167,45))
		if i < 2:
			picture(tile,CHEESE_PANEL if i == 0 else BUCKS_PANEL,Vector2(0,0),Vector2(165,43))
		else:
			var plaque = Panel.new()
			plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
			plaque.add_theme_stylebox_override("panel",button_style(Color("#483723"),Color("#af8547"),2))
			place(plaque,tile,Vector2(12,8),Vector2(143,31))
			var symbol = decorative_text("✦" if i == 2 else "♥",24)
			symbol.modulate = Color("#a6d9fc") if i == 2 else Color("#ff8eaf")
			place(symbol,tile,Vector2(18,6),Vector2(36,33))
		var amount = decorative_text("0",20)
		amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		place(amount,tile,Vector2(53,7),Vector2(103,31))
		resource_labels.append(amount)
	header = decorative_text("",15)
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	place(header,hud,Vector2(710,4),Vector2(216,42))
	rat_panel = Panel.new()
	rat_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rat_panel.add_theme_stylebox_override("panel",panel_style())
	place(rat_panel,self,Vector2(550,360),Vector2(398,170))
	profile_pic = picture(rat_panel,GRAY,Vector2(6,5),Vector2(59,63))
	profile_title = decorative_text("",17)
	place(profile_title,rat_panel,Vector2(70,7),Vector2(320,25))
	profile_state = decorative_text("",13)
	place(profile_state,rat_panel,Vector2(70,32),Vector2(320,26))
	notice = decorative_text("",15)
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	place(notice,self,Vector2(102,458),Vector2(424,62))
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
	btn.texture_normal = tex
	btn.texture_pressed = tex
	btn.texture_hover = tex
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
	selected = clampi(selected, 0, rats.size() - 1)
	page = int(selected / 6)
	draw_room()
	update_music()
	header.text = "Набег" if raiding else "Логово  •  ур. %s" % (1 + floori(float(data.get("xp",0))/100.0))
	rat_panel.visible = panel_open or raiding
	var values = ["cheese","bucks","souls","elixirs"]
	for i in range(4):
		resource_labels[i].text = str(data[values[i]])
	var room_id: int = 1 if raiding else 0
	if last_room != room_id:
		last_room = room_id
		animate_transition()
	rat_nodes.clear()
	clear_children(field)
	clear_children(actions)
	var spots = [Vector2(350,325),Vector2(505,315),Vector2(680,282),Vector2(205,334),Vector2(425,210),Vector2(610,205)]
	var start_index: int = selected if raiding else page * 6
	var end_index: int = selected + 1 if raiding else mini(start_index + 6, rats.size())
	for i in range(start_index, end_index):
		var r: Dictionary = rats[i]
		var point: Vector2 = Vector2(285,315) if raiding else spots[i-start_index]
		if i == selected:
			var ring = Panel.new()
			ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var ring_style = StyleBoxFlat.new()
			ring_style.bg_color = Color(0.75,0.49,0.10,0.18)
			ring_style.border_color = Color("#f8ce73")
			ring_style.set_border_width_all(3)
			ring_style.set_corner_radius_all(28)
			ring.add_theme_stylebox_override("panel",ring_style)
			place(ring,field,point+Vector2(-55,30),Vector2(110,35))
		var pic = image_button(field, rat_texture(r), point - Vector2(63,80), Vector2(126,132), select_rat.bind(i), "Крыса %s" % i)
		rat_nodes[i] = pic
		if raiding:
			raid_rat = pic
		var tag = label_for(("%s  " % ("▼" if i == selected else "")) + "ур. " + str(r["level"]), 16)
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag.add_theme_color_override("font_shadow_color", Color.BLACK)
		tag.add_theme_constant_override("shadow_offset_x",2)
		tag.add_theme_constant_override("shadow_offset_y",2)
		place(tag,field,point+Vector2(-55,47),Vector2(110,24))
		if i == selected:
			tag.modulate = Color("#ffd15f")
		animate_rat(pic,i,not injured(r),not raiding and i != selected)
	var r: Dictionary = rats[selected]
	var state: String = "Ранена" if injured(r) else ("Голодна" if r["hungry"] else "Готова")
	profile_pic.texture = rat_texture(r)
	profile_title.text = TYPES[int(r["kind"])] + "  •  ур. " + str(r["level"])
	profile_state.text = state + "  |  Кормления: " + str(r["feeds"]) + "  |  Воровство: " + str(r["skills"][0])
	notice.text = message
	if raiding:
		raid_enemy = picture(field, BLACK, Vector2(730,170), Vector2(130,125))
		raid_enemy.pivot_offset = raid_enemy.size * 0.5
		var chance_card = Panel.new()
		chance_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chance_card.add_theme_stylebox_override("panel",panel_style())
		place(chance_card,field,Vector2(595,112),Vector2(234,62))
		picture(chance_card,THEFT_PANEL,Vector2(4,4),Vector2(68,54))
		var chance_label = decorative_text("Шанс кражи %s%%" % roundi(steal_chance(r)*100),18)
		place(chance_label,chance_card,Vector2(74,16),Vector2(156,34))
		if raid_result:
			actions.add_child(button_for("Вернуться в логово", go_home))
		else:
			raid_goal = image_button(field, CHEESE, Vector2(650,268), Vector2(110,86), steal, "Украсть сыр")
			actions.add_child(button_for("Украсть сыр (%s%%)" % roundi(steal_chance(r)*100), steal))
			actions.add_child(button_for("В логово", go_home))
	else:
		icon_action(field,ATTACK_ICON,Vector2(20,365),Vector2(70,70),"Набег",go_raid)
		icon_action(field,LIST_ICON,Vector2(20,255),Vector2(70,65),"Крысы",toggle_rat_panel)
		var pending: int = int(data.get("pending_cheese",0))
		if pending > 0:
			if loot_open:
				var count: int = mini(pending,5)
				var amount: int = ceili(float(pending)/count)
				for i in range(count):
					var cheese_art = [CHEESE_ONE,CHEESE_TWO,CHEESE_THREE]
					var piece = image_button(field,cheese_art[i%3],Vector2(430+i*70,140),Vector2(64,68),take_cheese.bind(amount),"Кусок сыра %s" % i)
					var pop = piece.create_tween()
					var landing: Vector2 = piece.position
					piece.position = Vector2(765,300)
					piece.scale = Vector2(0.25,0.25)
					piece.modulate.a = 0.5
					pop.set_parallel(true)
					pop.tween_property(piece,"position",landing,0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
					pop.tween_property(piece,"scale",Vector2.ONE,0.45)
					pop.tween_property(piece,"modulate:a",1.0,0.24)
				actions.add_child(button_for("Собрать всё",take_all_cheese))
			else:
				var barrel = image_button(field, BARREL, Vector2(815,240), Vector2(100,96), collect_barrel, "Собрать сыр")
				barrel.pivot_offset = barrel.size * 0.5
				var bob = barrel.create_tween().set_loops()
				bob.tween_property(barrel,"scale",Vector2(1.06,1.06),0.6)
				bob.tween_property(barrel,"scale",Vector2.ONE,0.6)
				actions.add_child(button_for("Бочка", collect_barrel))
		actions.add_child(button_for("Кормить", feed))
		actions.add_child(button_for("Умения", skill_menu))
		actions.add_child(button_for("Скрестить", breed))
		actions.add_child(button_for("За души", create_rat))
		actions.add_child(button_for("Сундук", daily))
		actions.add_child(button_for("Лечить", heal))
		if rats.size() > 6:
			var prev = image_button(field,FORWARD_ICON,Vector2(120,353),Vector2(48,42),change_page.bind(-1),"◀")
			prev.flip_h = true
			image_button(field,FORWARD_ICON,Vector2(800,353),Vector2(48,42),change_page.bind(1),"▶")

func select_rat(i: int) -> void:
	if raid_busy or raiding:
		return
	selected = i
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
	if raid_busy or raiding:
		return
	var r: Dictionary = data["rats"][selected]
	if injured(r):
		done("Эта крыса ранена. Выбери здоровую.")
		return
	if r["hungry"]:
		done("Сначала покорми крысу.")
		return
	raid_result = false
	panel_open = true
	raiding = true
	done("Вражеское логово. Нажми на сыр, чтобы начать кражу.")

func go_home() -> void:
	if raid_busy:
		return
	raiding = false
	raid_result = false
	done("Ты вернулся в логово.")

func steal_chance(r: Dictionary) -> float:
	return clampf(0.55 + (int(r["level"])-1) * 0.008 + int(r["skills"][0]) * 0.01, 0.55, 0.95)

func steal() -> void:
	if not raiding or raid_busy or raid_result:
		return
	var r: Dictionary = data["rats"][selected]
	if injured(r) or bool(r["hungry"]):
		done("Эта крыса сейчас не может атаковать.")
		return
	raid_busy = true
	notice.text = "Крыса пробирается к сыру..."
	for node in get_tree().get_nodes_in_group("touch_action"):
		if node is BaseButton:
			node.disabled = true
	if is_instance_valid(raid_rat):
		var run = raid_rat.create_tween()
		var mat = raid_rat.material as ShaderMaterial
		if mat:
			mat.set_shader_parameter("walking",1.0)
		run.set_parallel(true)
		run.tween_property(raid_rat,"position",Vector2(610,245),0.8).set_trans(Tween.TRANS_SINE)
		raid_rat.pivot_offset = raid_rat.size * 0.5
		var gait = raid_rat.create_tween().set_loops(4)
		gait.tween_property(raid_rat,"rotation",-0.08,0.1)
		gait.tween_property(raid_rat,"rotation",0.08,0.1)
		await run.finished
		if mat:
			mat.set_shader_parameter("walking",0.0)
	var success: bool = randf() < steal_chance(r)
	if is_instance_valid(raid_enemy) and not success:
		var attack = raid_enemy.create_tween()
		attack.tween_property(raid_enemy,"position",Vector2(620,220),0.16)
		attack.tween_property(raid_enemy,"position",Vector2(730,170),0.17)
		await attack.finished
	elif is_instance_valid(raid_goal):
		raid_goal.hide()
		var stolen = picture(effects,CHEESE_ONE,Vector2(650,250),Vector2(64,64))
		var lift = stolen.create_tween()
		lift.tween_property(stolen,"position",Vector2(600,180),0.19)
		lift.tween_property(stolen,"modulate:a",0.0,0.12)
		lift.tween_callback(stolen.queue_free)
		await lift.finished
	raid_busy = false
	raid_result = true
	if success:
		var reward: int = randi_range(10,50)
		data["pending_cheese"] = int(data.get("pending_cheese",0)) + reward
		data["xp"] += 5
		r["hungry"] = true
		done("Кража удалась! +" + str(reward) + " сыра. Возвращайся за бочкой.")
		effect_text("+%s" % reward,Vector2(625,240),Color("#ffd35c"))
	else:
		r["heal_until"] = int(Time.get_unix_time_from_system()) + 15
		done("Враг заметил крысу! Лечение 15 секунд.")
		flash_rat(Color("#ff7979"))
		effect_text("Ранение!",Vector2(220,210),Color("#ff8b7b"))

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
	heal_audio.play()
	flash_rat(Color("#a6ffbc"))
	effect_text("Лечение +",Vector2(300,210),Color("#9af7a5"))

func create_rat() -> void:
	if int(data["souls"]) < 15:
		done("Нужно 15 душ.")
		return
	data["souls"] -= 15
	data["rats"].append(make_rat())
	selected = data["rats"].size() - 1
	done("Новая крыса появилась в логове.")
	flash_rat(Color("#eac0ff"))
	effect_text("Новая крыса!",Vector2(300,205),Color("#eac0ff"))

func breed() -> void:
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
	flash_rat(Color("#ffe3a3"))
	effect_text("Эволюция!",Vector2(300,205),Color("#ffe3a3"))

func skill_menu() -> void:
	clear_children(actions)
	for i in range(4):
		actions.add_child(button_for(SKILLS[i], upgrade.bind(i)))
	actions.add_child(button_for("Назад", refresh))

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
