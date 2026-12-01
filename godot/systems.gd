extends RefCounted

const ITEMS = {"medicine":["Лекарство",20,"cheese"],"elixir":["Эликсир любви",5,"bucks"],"energy":["Энергия +3",8,"bucks"],"boost":["Тренировка",40,"cheese"]}
const REWARDS = [30,100,250,450,700,1000,1500]

static func init_data(data: Dictionary) -> void:
	var defaults = {"inventory":{},"collection_claims":[],"room_count":2,"dungeon_stage":1,"dungeon":{},"raid_wins":0,"dungeon_wins":0,"quests_claimed":[],"discovered_kinds":[]}
	for key in defaults:
		if not data.has(key):
			data[key] = defaults[key]
	data["room_count"] = maxi(int(data["room_count"]),ceili(float(data["rats"].size())/3.0))
	discovered(data)

static func buy(data: Dictionary,key: String) -> bool:
	if not ITEMS.has(key):
		return false
	var item: Array = ITEMS[key]
	if int(data[item[2]]) < int(item[1]):
		return false
	data[item[2]] -= int(item[1])
	data["inventory"][key] = int(data["inventory"].get(key,0))+1
	return true

static func use(data: Dictionary,key: String,index: int,now: int) -> bool:
	var inv: Dictionary = data["inventory"]
	if not ITEMS.has(key) or int(inv.get(key,0)) <= 0 or index < 0 or index >= data["rats"].size():
		return false
	var r: Dictionary = data["rats"][index]
	match key:
		"medicine":
			if int(r.get("heal_until",0)) <= now:
				return false
			r["heal_until"] = 0
		"elixir":
			data["elixirs"] += 1
		"energy":
			if int(data.get("energy",10)) >= 10:
				return false
			data["energy"] = mini(10,int(data.get("energy",10))+3)
		"boost":
			r["skills"][0] += 1
	inv[key] -= 1
	return true

static func expand_room(data: Dictionary) -> bool:
	var count: int = int(data["room_count"])
	if count >= 12 or int(data["cheese"]) < count*150:
		return false
	data["cheese"] -= count*150
	data["room_count"] = count+1
	return true

static func discovered(data: Dictionary) -> Array:
	var kinds: Array = data["discovered_kinds"]
	for r in data["rats"]:
		var k: int = int(r["kind"])
		if not kinds.has(k):
			kinds.append(k)
	return kinds

static func claim_collection(data: Dictionary,kind: int) -> bool:
	if kind < 0 or kind >= REWARDS.size() or not discovered(data).has(kind) or data["collection_claims"].has(kind):
		return false
	data["collection_claims"].append(kind)
	data["cheese"] += REWARDS[kind]
	return true

static func begin_dungeon(data: Dictionary,index: int,now: int) -> bool:
	if not data["dungeon"].is_empty() or index < 0 or index >= data["rats"].size():
		return false
	var r: Dictionary = data["rats"][index]
	if int(r.get("heal_until",0)) > now or bool(r["hungry"]):
		return false
	var stage: int = int(data["dungeon_stage"])
	var hp: int = 20+int(r["level"])*6+int(r["skills"][2])*2
	var enemy: int = (15+stage*8)*(2 if stage%5 == 0 else 1)
	data["dungeon"] = {"rat":index,"stage":stage,"hp":hp,"max_hp":hp,"enemy":enemy,"max_enemy":enemy,"result":""}
	return true

static func dungeon_turn(data: Dictionary,guard: bool,now: int) -> String:
	var d: Dictionary = data["dungeon"]
	if d.is_empty() or not str(d.get("result","")).is_empty():
		return "invalid"
	var r: Dictionary = data["rats"][int(d["rat"])]
	var stage: int = int(d["stage"])
	if not guard:
		d["enemy"] = maxi(0,int(d["enemy"])-6-int(r["level"])*3-int(r["skills"][3])*2)
	if int(d["enemy"]) == 0:
		d["result"] = "win"
		data["dungeon_wins"] += 1
		data["dungeon_stage"] = stage+1
		data["cheese"] += 20+stage*10
		data["souls"] += stage+2
		r["hungry"] = true
		return "win"
	var incoming: int = maxi(1,4+stage*2-int(r["skills"][2]))
	if guard:
		incoming = maxi(1,int(incoming/3))
		d["hp"] = mini(int(d["max_hp"]),int(d["hp"])+3)
	d["hp"] = maxi(0,int(d["hp"])-incoming)
	if int(d["hp"]) == 0:
		d["result"] = "loss"
		r["heal_until"] = now+30
		return "loss"
	return "continue"

static func claim_quest(data: Dictionary,key: String) -> bool:
	var goals = {"raid":3,"dungeon":1,"rats":3}
	if not goals.has(key) or data["quests_claimed"].has(key):
		return false
	var progress: int = int(data["raid_wins"]) if key == "raid" else (int(data["dungeon_wins"]) if key == "dungeon" else data["rats"].size())
	if progress < int(goals[key]):
		return false
	data["quests_claimed"].append(key)
	data["bucks"] += 10
	return true
