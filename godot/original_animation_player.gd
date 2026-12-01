extends Control

# Reconstruct the original display list from per-frame alpha and affine matrices.
var bank: RefCounted
var prefix: String
var clip_data: Dictionary = {}
var current_action: String = ""
var elapsed: float = 0.0
var frame_index: int = 0
var loop: bool = true
var fallback_action: String = "idle"
const ACTIONS = {"idle":"stand_nude_0","walk":"go_left","forward":"go_forward","eat":"chew","sleep":"sleep","injured":"injured_0","steal":"theft_success","fail":"theft_fail","attack":"attack_right","levelup":"level_up","birth":"birth","heal":"injured_0_treat"}

func setup(source: RefCounted, family: String, action: String) -> bool:
	bank = source
	prefix = family
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	fallback_action = action
	return play_action(action,true)

func play_action(action: String, repeat: bool = false) -> bool:
	var name = prefix+str(ACTIONS.get(action,action))
	var next: Dictionary = bank.clip(name)
	if next.is_empty() and action == "idle":
		next = bank.clip(prefix+"stand")
	if next.is_empty():
		return false
	clip_data = next
	current_action = action
	elapsed = 0.0
	frame_index = 0
	loop = repeat
	queue_redraw()
	return true

func _process(delta: float) -> void:
	if clip_data.is_empty():
		return
	elapsed += delta
	var count: int = int(clip_data["frames"])
	var next: int = int(elapsed*float(clip_data["fps"]))
	if next >= count and not loop:
		if current_action != fallback_action:
			play_action(fallback_action,true)
		else:
			frame_index = count-1
		return
	var f: int = next%count
	if f != frame_index:
		frame_index = f
		queue_redraw()

func _draw() -> void:
	if clip_data.is_empty():
		return
	var layers: Array = clip_data["layers"]
	var raw: PackedByteArray = clip_data["raw"]
	var parent_control = get_parent()
	var factor: float = minf(size.x/240.0,size.y/240.0)
	var flipped: bool = false
	if parent_control is TextureRect or parent_control is TextureButton:
		flipped = parent_control.flip_h
	var origin = Vector2(size.x*0.5,size.y*0.15)
	# Original rat coordinates use an origin above the feet; center the default body.
	origin.y += factor*50.0
	var sx: float = -factor if flipped else factor
	var offset: int = frame_index*layers.size()*28
	for i in range(layers.size()):
		var layer: Dictionary = layers[i]
		var p: int = offset+i*28
		var alpha: float = raw.decode_float(p)
		if layer.is_empty() or alpha <= 0.0 or not is_finite(alpha):
			continue
		var a: float = raw.decode_float(p+4)
		var b: float = raw.decode_float(p+8)
		var c: float = raw.decode_float(p+12)
		var d: float = raw.decode_float(p+16)
		var tx: float = raw.decode_float(p+20)
		var ty: float = raw.decode_float(p+24)
		if not (is_finite(a) and is_finite(b) and is_finite(c) and is_finite(d) and is_finite(tx) and is_finite(ty)):
			continue
		var rect: Rect2 = layer["rect"]
		var transform = Transform2D(Vector2(a*sx,b*factor),Vector2(c*sx,d*factor),origin+Vector2(tx*sx,ty*factor))
		draw_set_transform_matrix(transform)
		draw_texture_rect_region(layer["texture"],Rect2(layer["offset"],rect.size),rect,Color(1,1,1,clampf(alpha,0,1)))
	draw_set_transform_matrix(Transform2D.IDENTITY)
