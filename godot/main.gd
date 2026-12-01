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
var actions: HBoxContainer
var next_refresh: float = 0.0

func make_rat(kind: int = 0, level: int = 1) -> Dictionary:
	return {"kind":kind, "level":level, "feeds":level, "hungry":false, "heal_until":0, "skills":[0,0,0,0]}

func _ready() -> void:
	randomize()
	load_game()
	build_ui()
	refresh()

func load_game() -> void:
	data = {"cheese":100, "bucks":50, "souls":10, "elixirs":5, "xp":0, "rats":[make_rat(), make_rat()]}
	if FileAccess.file_exists(SAVE_PATH):
		var f = FileAccess.open(SAVE_PATH, FileAccess.READ)
		if f:
			var saved = JSON.parse_string(f.get_as_text())
			if saved is Dictionary and saved.get("rats", []) is Array and not saved["rats"].is_empty():
				data.merge(saved, true)

func save_game() -> void:
	var f = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if not data.is_empty():
			save_game()

func _process(delta: float) -> void:
	next_refresh += delta
	if next_refresh < 1.0:
		return
	next_refresh = 0.0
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
	b.custom_minimum_size = Vector2(0, 42)
	b.add_theme_font_size_override("font_size", 17)
	b.pressed.connect(callback)
	return b

func panel_style() -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.13, 0.10, 0.07, 0.93)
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
	var hud = Panel.new()
	hud.add_theme_stylebox_override("panel", panel_style())
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(hud, self, Vector2(14,8), Vector2(932,56))
	picture(hud, CHEESE_PANEL, Vector2(8,3), Vector2(170,50))
	picture(hud, BUCKS_PANEL, Vector2(182,3), Vector2(170,50))
	header = label_for("", 20)
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_color_override("font_shadow_color", Color.BLACK)
	header.add_theme_constant_override("shadow_offset_x", 2)
	header.add_theme_constant_override("shadow_offset_y", 2)
	place(header, hud, Vector2(0,0), Vector2(932,56))
	var bottom = PanelContainer.new()
	bottom.add_theme_stylebox_override("panel", panel_style())
	place(bottom, self, Vector2(14,438), Vector2(932,94))
	details = VBoxContainer.new()
	bottom.add_child(details)
	notice = label_for("", 16)
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.add_child(notice)
	actions = HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	details.add_child(actions)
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
	btn.ignore_texture_size = true
	btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	btn.pressed.connect(callback)
	btn.tooltip_text = hint
	place(btn, parent, xy, dimensions)
	return btn

func change_page(delta: int) -> void:
	page = clampi(page + delta, 0, (data["rats"].size()-1)/6)
	selected = page * 6
	refresh()

func collect_barrel() -> void:
	var pending: int = int(data.get("pending_cheese",0))
	if pending <= 0:
		return
	data["pending_cheese"] = 0
	data["cheese"] += pending
	done("Из бочки собрано %s сыра!" % pending)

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
	header.text = "Сыр %s    Крысобаксы %s    Души %s    Эликсиры %s" % [data["cheese"], data["bucks"], data["souls"], data["elixirs"]]
	clear_children(field)
	clear_children(actions)
	var spots = [Vector2(350,310),Vector2(540,335),Vector2(695,285),Vector2(210,335),Vector2(445,222),Vector2(595,220)]
	var start_index: int = selected if raiding else page * 6
	var end_index: int = selected + 1 if raiding else mini(start_index + 6, rats.size())
	for i in range(start_index, end_index):
		var r: Dictionary = rats[i]
		var point: Vector2 = Vector2(285,315) if raiding else spots[i-start_index]
		var pic = image_button(field, rat_texture(r), point - Vector2(63,80), Vector2(126,132), select_rat.bind(i), TYPES[int(r["kind"])])
		var tag = label_for(("%s  " % ("▼" if i == selected else "")) + "ур. " + str(r["level"]), 16)
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag.add_theme_color_override("font_shadow_color", Color.BLACK)
		tag.add_theme_constant_override("shadow_offset_x",2)
		tag.add_theme_constant_override("shadow_offset_y",2)
		place(tag,field,point+Vector2(-55,47),Vector2(110,24))
		if i == selected:
			tag.modulate = Color("#ffd15f")
		if not injured(r):
			var motion = pic.create_tween().set_loops()
			motion.tween_property(pic, "position:y", pic.position.y-5, 0.65).set_trans(Tween.TRANS_SINE)
			motion.tween_property(pic, "position:y", pic.position.y, 0.65).set_trans(Tween.TRANS_SINE)
	var r: Dictionary = rats[selected]
	notice.text = message + "\n" + TYPES[int(r["kind"])] + " | Уровень " + str(r["level"]) + " | Кормлений: " + str(r["feeds"]) + " | Воровство: " + str(r["skills"][0])
	if raiding:
		image_button(field, CHEESE, Vector2(670,270), Vector2(130,110), steal, "Украсть сыр")
		actions.add_child(button_for("Украсть сыр", steal))
		actions.add_child(button_for("В логово", go_home))
	else:
		image_button(field, ATTACK_ICON, Vector2(22,345), Vector2(82,82), go_raid, "Набег")
		if int(data.get("pending_cheese",0)) > 0:
			image_button(field, BARREL, Vector2(745,335), Vector2(100,96), collect_barrel, "Собрать сыр")
			actions.add_child(button_for("Бочка", collect_barrel))
		actions.add_child(button_for("Набег", go_raid))
		actions.add_child(button_for("Кормить", feed))
		actions.add_child(button_for("Умения", skill_menu))
		actions.add_child(button_for("Скрестить", breed))
		actions.add_child(button_for("За души", create_rat))
		actions.add_child(button_for("Сундук", daily))
		actions.add_child(button_for("Лечить", heal))
		if rats.size() > 6:
			place(button_for("◀",change_page.bind(-1)),field,Vector2(110,390),Vector2(48,42))
			place(button_for("▶",change_page.bind(1)),field,Vector2(800,390),Vector2(48,42))

func select_rat(i: int) -> void:
	selected = i
	refresh()

func done(text: String) -> void:
	message = text
	save_game()
	refresh()

func go_raid() -> void:
	if injured(data["rats"][selected]):
		done("Эта крыса ранена. Выбери здоровую.")
		return
	raiding = true
	done("Выбери крысу и попробуй украсть сыр.")

func go_home() -> void:
	raiding = false
	done("Ты вернулся в логово.")

func steal() -> void:
	var r: Dictionary = data["rats"][selected]
	if injured(r):
		done("Крыса пока не может атаковать.")
		return
	if bool(r["hungry"]):
		done("Сначала покорми крысу в логове.")
		return
	var chance: float = clampf(0.35 + (int(r["level"])-1) * 0.011 + int(r["skills"][0]) * 0.01, 0.35, 0.95)
	raiding = false
	if randf() < chance:
		var reward: int = randi_range(10, 50)
		data["pending_cheese"] = int(data.get("pending_cheese",0)) + reward
		data["xp"] += 5
		r["hungry"] = true
		done("Успех! Украдено %s сыра. Забери бочку в логове." % reward)
	else:
		r["heal_until"] = int(Time.get_unix_time_from_system()) + 30
		done("Неудача. Крыса ранена на 30 секунд.")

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

func create_rat() -> void:
	if int(data["souls"]) < 15:
		done("Нужно 15 душ.")
		return
	data["souls"] -= 15
	data["rats"].append(make_rat())
	selected = data["rats"].size() - 1
	done("Новая крыса появилась в логове.")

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
