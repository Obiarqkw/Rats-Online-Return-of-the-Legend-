extends RefCounted

const REQUIRED = ["floor","enemy_floor","wall","enemy_wall","side","front","attack_button","back_button","go_button","arrow","rat_button","skills_button","collection_button","shop_button","cheese_counter","bucks_counter","souls_counter","cheese","cheese_loot","barrel"]
const OPTIONAL = ["coins","orange","orange_big","green","green_big","back","tick","attack","energy","rat_list","skills","collection","shop","clan","journal","pyramid","friends","indicator","level","cheese_pack","souls","chest","gray_icon","premium_icon","angel_icon","demon_icon","vampire_icon","joker_icon","ratman_icon","chance","chance_back","sound_on","sound_off","slot","clan_button","journal_button","pyramid_button","friends_button","chest_button"]

static func read_pack(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file = FileAccess.open(path,FileAccess.READ)
	if file == null or file.get_length() > 96*1024*1024:
		return {}
	file.close()
	var zip = ZIPReader.new()
	if zip.open(path) != OK:
		return {}
	var entries = zip.get_files()
	if entries.size() > 1600 or not zip.file_exists("manifest.json"):
		zip.close()
		return {}
	var metadata = JSON.parse_string(zip.read_file("manifest.json").get_string_from_utf8())
	if not metadata is Dictionary or int(metadata.get("schema",0)) != 1:
		zip.close()
		return {}
	var defs = metadata.get("sprites",{})
	if not defs is Dictionary:
		zip.close()
		return {}
	var textures: Dictionary = {}
	var allowed = REQUIRED + OPTIONAL
	for key in allowed:
		if not defs.has(key):
			continue
		var name: String = "sprites/"+key+".png"
		if not zip.file_exists(name):
			continue
		var bytes: PackedByteArray = zip.read_file(name)
		if bytes.size() > 2*1024*1024 or bytes.size() < 24:
			continue
		# PNG dimensions are big-endian integers at offsets 16 and 20.
		var w: int = (int(bytes[16])<<24)|(int(bytes[17])<<16)|(int(bytes[18])<<8)|int(bytes[19])
		var h: int = (int(bytes[20])<<24)|(int(bytes[21])<<16)|(int(bytes[22])<<8)|int(bytes[23])
		if w <= 0 or h <= 0 or w > 2048 or h > 2048:
			continue
		var image = Image.new()
		if image.load_png_from_buffer(bytes) == OK:
			textures[key] = ImageTexture.create_from_image(image)
	zip.close()
	for key in REQUIRED:
		if not textures.has(key):
			return {}
	return textures
