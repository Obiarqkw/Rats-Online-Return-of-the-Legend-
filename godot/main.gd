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
var data: Dictionary = {}
var selected: int = 0
var mate: int = -1
var raiding: bool = false
var message: String = "Добро пожаловать в логово!"
var root: VBoxContainer
var header: Label
var notice: Label
var background: TextureRect
var field: HBoxContainer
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
	style.bg_color = Color("#d9241a12")
	style.border_color = Color("#b38a50")
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style

func build_ui() -> void:
	background = TextureRect.new()
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	var shade = ColorRect.new()
	shade.color = Color(0.10, 0.07, 0.05, 0.38)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var margin = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left","right","top","bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 12)
	add_child(margin)
	root = VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	margin.add_child(root)
	var top = PanelContainer.new()
	top.add_theme_stylebox_override("panel", panel_style())
	root.add_child(top)
	header = label_for("", 22)
	top.add_child(header)
	var scroller = ScrollContainer.new()
	scroller.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroller.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroller)
	field = HBoxContainer.new()
	field.add_theme_constant_override("separation", 12)
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroller.add_child(field)
	var bottom = PanelContainer.new()
	bottom.add_theme_stylebox_override("panel", panel_style())
	root.add_child(bottom)
	details = VBoxContainer.new()
	bottom.add_child(details)
	notice = label_for("", 18)
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.add_child(notice)
	actions = HBoxContainer.new()
	details.add_child(actions)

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
	background.texture = ENEMY if raiding else HOME
	header.text = "%s   |   Сыр %s    Души %s    Крысобаксы %s    Эликсиры %s" % ["Набег" if raiding else "Логово", data["cheese"], data["souls"], data["bucks"], data["elixirs"]]
	clear_children(field)
	clear_children(actions)
	for i in range(rats.size()):
		var r: Dictionary = rats[i]
		var card = PanelContainer.new()
		card.custom_minimum_size = Vector2(174, 220)
		card.add_theme_stylebox_override("panel", panel_style())
		field.add_child(card)
		var column = VBoxContainer.new()
		card.add_child(column)
		var pic = TextureButton.new()
		pic.texture_normal = rat_texture(r)
		pic.ignore_texture_size = true
		pic.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size = Vector2(150, 145)
		pic.size_flags_vertical = Control.SIZE_EXPAND_FILL
		pic.pressed.connect(select_rat.bind(i))
		column.add_child(pic)
		var name = label_for("%s · ур. %s" % [TYPES[int(r["kind"])],r["level"]], 16)
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(name)
		var state = "Лечение" if injured(r) else ("Голодна" if r["hungry"] else "Готова")
		column.add_child(button_for(("▶ " if i == selected else "") + state, select_rat.bind(i)))
	var r: Dictionary = rats[selected]
	notice.text = message + "\n" + TYPES[int(r["kind"])] + " | Уровень " + str(r["level"]) + " | Кормлений: " + str(r["feeds"]) + " | Воровство: " + str(r["skills"][0])
	if raiding:
		actions.add_child(button_for("Украсть сыр", steal))
		actions.add_child(button_for("В логово", go_home))
	else:
		actions.add_child(button_for("Набег", go_raid))
		actions.add_child(button_for("Кормить", feed))
		actions.add_child(button_for("Умения", skill_menu))
		actions.add_child(button_for("Скрестить", breed))
		actions.add_child(button_for("Крыса за души", create_rat))
		actions.add_child(button_for("Сундук", daily))
		actions.add_child(button_for("Лечить", heal))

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
		data["cheese"] += reward
		data["xp"] += 5
		r["hungry"] = true
		done("Успех! Украдено %s сыра." % reward)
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
