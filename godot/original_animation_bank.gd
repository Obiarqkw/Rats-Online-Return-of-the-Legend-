extends RefCounted

# Local, read-only data archive. No AIR bytecode is executed.
var archive: ZIPReader
var defs: Dictionary = {}
var clips: Dictionary = {}
var textures: Dictionary = {}
var cache: Dictionary = {}
var sounds: Dictionary = {}
var fps: float = 24.0

func open_pack(path: String) -> bool:
	var file = FileAccess.open(path,FileAccess.READ)
	if file == null or file.get_length() > 96*1024*1024:
		return false
	file.close()
	var reader = ZIPReader.new()
	if reader.open(path) != OK:
		return false
	if not reader.file_exists("animation_index.json"):
		reader.close()
		return false
	var bytes: PackedByteArray = reader.read_file("animation_index.json")
	if bytes.size() > 4*1024*1024:
		reader.close()
		return false
	var index = JSON.parse_string(bytes.get_string_from_utf8())
	if not index is Dictionary or int(index.get("schema",0)) != 1 or not index.get("parts") is Dictionary or not index.get("clips") is Dictionary:
		reader.close()
		return false
	if index["clips"].size() > 2000 or index["parts"].size() > 4000:
		reader.close()
		return false
	archive = reader
	defs = index["parts"]
	clips = index["clips"]
	fps = clampf(float(index.get("fps",24)),12,60)
	return true

func atlas(name: String) -> Texture2D:
	if textures.has(name):
		return textures[name]
	if name.contains("/") or name.contains("\\") or not name.ends_with(".png"):
		return null
	var path = "atlases/"+name
	if not archive.file_exists(path):
		return null
	var bytes = archive.read_file(path)
	if bytes.size() < 24 or bytes.size() > 8*1024*1024:
		return null
	var w: int = (int(bytes[16])<<24)|(int(bytes[17])<<16)|(int(bytes[18])<<8)|int(bytes[19])
	var h: int = (int(bytes[20])<<24)|(int(bytes[21])<<16)|(int(bytes[22])<<8)|int(bytes[23])
	if w <= 0 or h <= 0 or w > 2048 or h > 2048:
		return null
	var image = Image.new()
	if image.load_png_from_buffer(bytes) != OK:
		return null
	var tex = ImageTexture.create_from_image(image)
	textures[name] = tex
	return tex

func clip(name: String) -> Dictionary:
	if cache.has(name):
		return cache[name]
	if not clips.has(name):
		return {}
	var info = clips[name]
	if not info is Dictionary or not info.get("parts") is Array:
		return {}
	var names: Array = info["parts"]
	var frames: int = int(info.get("frames",0))
	if frames <= 0 or frames > 1000 or names.is_empty() or names.size() > 160:
		return {}
	var file: String = str(info.get("file",""))
	if file != "animations/"+name+".bin" or not archive.file_exists(file):
		return {}
	var raw = archive.read_file(file)
	if raw.size() != frames*names.size()*28:
		return {}
	var layers: Array = []
	for key in names:
		var layer: Dictionary = {}
		var d = defs.get(key,{})
		if d is Dictionary and d.has("atlas") and d.get("rect") is Array and d.get("offset") is Array:
			var r: Array = d["rect"]
			var off: Array = d["offset"]
			if r.size() == 4 and off.size() == 2:
				var tex = atlas(str(d["atlas"]))
				var rect = Rect2(float(r[0]),float(r[1]),float(r[2]),float(r[3]))
				if tex != null and rect.size.x > 0 and rect.size.y > 0 and Rect2(Vector2.ZERO,tex.get_size()).encloses(rect):
					layer = {"texture":tex,"rect":rect,"offset":Vector2(float(off[0]),float(off[1]))}
		layers.append(layer)
	var result = {"frames":frames,"layers":layers,"raw":raw,"fps":fps}
	cache[name] = result
	return result

func sound(name: String) -> AudioStreamMP3:
	if sounds.has(name):
		return sounds[name]
	if name.contains("/") or name.contains("\\"):
		return null
	var path = "sounds/"+name+".mp3"
	if not archive.file_exists(path):
		return null
	var bytes = archive.read_file(path)
	if bytes.is_empty() or bytes.size() > 5*1024*1024:
		return null
	var stream = AudioStreamMP3.new()
	stream.data = bytes
	sounds[name] = stream
	return stream
