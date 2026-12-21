class_name GameProgress
extends RefCounted
## 저장되는 진행 상황. Flutter 판 game_progress.dart 와 같은 칸과 같은 저장 이름을 쓴다.

const SAVE_VERSION := 1
const SOUND_LEVEL_NAMES := ["작게", "보통", "크게"]

var coins := 0
var stash := {}  # id -> 개수
var upgrades := {"bag": 0, "bed": 0, "workbench": 0}
var equipped_weapon := GameData.DEFAULT_WEAPON
var raids_played := 0
var raids_survived := 0
var active_raid_items = null  # 판 도중이면 가방 개수, 아니면 null
var sound_on := true
var sound_level := 1
var best_haul_value := 0
var fastest_escape_seconds := 0


func upgrade_level(key: String) -> int:
	return int(upgrades.get(key, 0))


func upgrade_value(key: String) -> int:
	return GameData.UPGRADES[key][2][upgrade_level(key)]


## 다음 단계 비용. 끝까지 올렸으면 -1.
func upgrade_cost(key: String) -> int:
	var costs: Array = GameData.UPGRADES[key][3]
	var lv := upgrade_level(key)
	return -1 if lv >= costs.size() else costs[lv]


var max_hp: int:
	get: return upgrade_value("bed")
var bag_slots: int:
	get: return upgrade_value("bag")


func is_weapon_unlocked(id: String) -> bool:
	if not GameData.WEAPONS.has(id):
		return false
	return upgrade_level("workbench") >= int(GameData.WEAPONS[id]["unlock_workbench"])


func stash_count() -> int:
	var n := 0
	for k in stash:
		n += stash[k]
	return n


func stash_value() -> int:
	var v := 0
	for k in stash:
		v += GameData.item_value(k) * stash[k]
	return v


func record_escape(haul_value: int, seconds: int) -> bool:
	var new_record := false
	if haul_value > best_haul_value:
		best_haul_value = haul_value
		new_record = true
	if seconds > 0 and (fastest_escape_seconds == 0 or seconds < fastest_escape_seconds):
		fastest_escape_seconds = seconds
		new_record = true
	return new_record


func sound_label() -> String:
	return "소리 %s" % SOUND_LEVEL_NAMES[sound_level] if sound_on else "소리 끔"


func cycle_sound() -> void:
	if not sound_on:
		sound_on = true
		sound_level = 0
	elif sound_level < SOUND_LEVEL_NAMES.size() - 1:
		sound_level += 1
	else:
		sound_on = false


func to_dict() -> Dictionary:
	var d := {
		"version": SAVE_VERSION,
		"coins": coins,
		"stash": stash,
		"upgrades": upgrades,
		"equipped_weapon": equipped_weapon,
		"raids_played": raids_played,
		"raids_survived": raids_survived,
		"sound_on": sound_on,
		"sound_level": sound_level,
		"best_haul_value": best_haul_value,
		"fastest_escape_seconds": fastest_escape_seconds,
	}
	if active_raid_items != null:
		d["active_raid_items"] = active_raid_items
	return d


## 저장 파일이 망가졌거나 손으로 고쳐졌어도 안전한 값만 받아들인다.
static func from_dict(data: Dictionary) -> GameProgress:
	var p := GameProgress.new()
	p.coins = clampi(_int(data.get("coins")), 0, 1 << 30)
	var saved_stash = data.get("stash")
	if saved_stash is Dictionary:
		for k in saved_stash:
			var n := _int(saved_stash[k])
			if GameData.ITEMS.has(str(k)) and n > 0:
				p.stash[str(k)] = n
	var saved_up = data.get("upgrades")
	if saved_up is Dictionary:
		for key in GameData.UPGRADE_KEYS:
			var mx: int = (GameData.UPGRADES[key][3] as Array).size()
			p.upgrades[key] = clampi(_int(saved_up.get(key)), 0, mx)
	var w := str(data.get("equipped_weapon", GameData.DEFAULT_WEAPON))
	p.equipped_weapon = w if p.is_weapon_unlocked(w) else GameData.DEFAULT_WEAPON
	p.raids_played = clampi(_int(data.get("raids_played")), 0, 1 << 30)
	p.raids_survived = clampi(_int(data.get("raids_survived")), 0, 1 << 30)
	p.sound_on = data.get("sound_on") != false
	var lv = data.get("sound_level")
	p.sound_level = clampi(int(lv), 0, 2) if (lv is int or lv is float) else 1
	p.best_haul_value = clampi(_int(data.get("best_haul_value")), 0, 1 << 30)
	p.fastest_escape_seconds = clampi(_int(data.get("fastest_escape_seconds")), 0, 24 * 3600)
	var active = data.get("active_raid_items")
	if active is int or active is float:
		p.active_raid_items = clampi(int(active), 0, 1 << 30)
	return p


static func _int(v) -> int:
	return int(v) if (v is int or v is float) else 0
