class_name GameData
## 무기·적 숫자. Flutter 판 lib/game/models/game_data.dart 를 옮겼다.
## 거리·속도는 100픽셀 = 1미터로 바꿨다. 몸 크기(radius)만 3D 모델에 맞춰 키웠다.

const PLAYER_SPEED := 2.4
const PLAYER_RADIUS := 0.3
const PLAYER_HP := 100
const DODGE_SPEED := 6.5
const DODGE_TIME := 0.18
const DODGE_COOLDOWN := 0.8
const ENEMY_KNOCKBACK := 2.4
const DEFAULT_WEAPON := "acorn_pistol"

const WEAPONS := {
	"acorn_pistol": {"unlock_workbench": 0, "name": "도토리 권총", "damage": 12, "fire_interval": 0.35,
		"bullet_speed": 7.0, "spread_deg": 3.0, "pellets": 1, "range": 5.2, "mag": 12,
		"reload": 1.0},
	"pinecone_shotgun": {"unlock_workbench": 1, "name": "솔방울 산탄총", "damage": 8, "fire_interval": 0.8,
		"bullet_speed": 6.5, "spread_deg": 16.0, "pellets": 5, "range": 3.2, "mag": 5,
		"reload": 1.6},
	"bee_smg": {"unlock_workbench": 2, "name": "꿀벌 기관단총", "damage": 7, "fire_interval": 0.09,
		"bullet_speed": 7.5, "spread_deg": 7.0, "pellets": 1, "range": 4.5, "mag": 30,
		"reload": 1.4},
	"needle_rifle": {"unlock_workbench": 3, "name": "가시 저격총", "damage": 50, "fire_interval": 1.0,
		"bullet_speed": 13.0, "spread_deg": 0.5, "pellets": 1, "range": 9.0, "mag": 4,
		"reload": 2.0},
}

## attack: "melee" 또는 "ranged"
const ENEMIES := {
	"rat": {"name": "들쥐 약탈꾼", "hp": 30, "speed": 1.5, "radius": 0.3, "damage": 10,
		"attack": "melee", "attack_interval": 0.8, "reach": 0.25, "sight": 3.8,
		"keep_distance": 0.0, "bullet_speed": 0.0},
	"magpie": {"name": "까치 사수", "hp": 25, "speed": 1.1, "radius": 0.28, "damage": 8,
		"attack": "ranged", "attack_interval": 1.4, "reach": 0.0, "sight": 5.2,
		"keep_distance": 2.6, "bullet_speed": 4.2},
	"hound": {"name": "들개 경비대장", "hp": 140, "speed": 1.2, "radius": 0.45, "damage": 20,
		"attack": "melee", "attack_interval": 1.0, "reach": 0.3, "sight": 4.2,
		"keep_distance": 0.0, "bullet_speed": 0.0},
}

# ---------- 물건과 판 규칙 ----------

const RARITY_NAMES := ["흔함", "귀함", "희귀"]
const RARITY_COLORS := [Color("d9d9d9"), Color("73bfff"), Color("ffc74d")]
const RARITY_WEIGHTS := [60, 30, 10]
const RICH_RARITY_WEIGHTS := [20, 45, 35]

## id: [이름, 값(코인), 등급]
const ITEMS := {
	"scrap": ["고철 조각", 5, 0],
	"cloth": ["헝겊", 6, 0],
	"can": ["통조림", 12, 0],
	"battery": ["건전지", 25, 1],
	"gear": ["톱니바퀴", 30, 1],
	"honey": ["꿀단지", 40, 1],
	"radio": ["고장 난 라디오", 80, 2],
	"gold_acorn": ["황금 도토리", 150, 2],
}

## 판 안에서만 쓰는 소모품. 가방 칸을 차지하지 않고, 탈출해도 가져가지 않는다.
const HEAL_ID := "berry_juice"
const HEAL_NAME := "열매 주스"
const HEAL_AMOUNT := 30
const HEAL_MAX_CARRY := 3
const HEAL_START := 1
const HEAL_CRATE_CHANCE := 0.3
const HEAL_RICH_CHANCE := 0.6
const HEAL_DROP_CHANCE := 0.15

const BAG_SLOTS := 6
## 밤 판: 이 확률로 밤이 되고, 적은 덜 멀리 본다(강아지는 손전등을 켠다). 3D 판에만 있다.
const NIGHT_CHANCE := 0.3
const NIGHT_SIGHT_SCALE := 0.75
## 비 오는 판: 밤이 아닐 때 이 확률로 비가 오고, 적 시야가 조금 준다. 3D 판에만 있다.
const RAIN_CHANCE := 0.25
const RAIN_SIGHT_SCALE := 0.85
## 날씨: "day"(노을), "night", "rain". 은신처에서 다음 판 날씨를 미리 보여 준다.
const WEATHER_LABELS := {
	"day": "노을 진 저녁",
	"night": "밤 (적이 덜 멀리 봐요, 손전등)",
	"rain": "비 (적이 조금 덜 멀리 봐요)",
}


static func roll_weather(rng: RandomNumberGenerator) -> String:
	if rng.randf() < NIGHT_CHANCE:
		return "night"
	if rng.randf() < RAIN_CHANCE:
		return "rain"
	return "day"
const RAID_SECONDS := 300.0
const EXTRACT_SECONDS := 3.0
const EXTRACT_RADIUS := 0.9
const INTERACT_RANGE := 1.0
const TIME_WARNINGS := [60, 30, 10]
const ENEMY_DROP_CHANCE := 0.6


## 한 발에 실제로 들어가는 피해. 퍼지는 산탄은 가까이서도 80%만 맞는다고 본다.
static func hit_damage(w: Dictionary) -> float:
	return float(w["damage"]) * int(w["pellets"]) * (0.8 if float(w["spread_deg"]) > 10.0 else 1.0)


## 계속 쏠 때 초당 피해(재장전 포함). Flutter 판 sustainedDps 와 같은 식.
static func sustained_dps(w: Dictionary) -> float:
	var mag := float(w["mag"])
	return mag * hit_damage(w) / (mag * float(w["fire_interval"]) + float(w["reload"]))


## 사거리를 짧은 말로.
static func range_label(w: Dictionary) -> String:
	var r := float(w["range"])
	return "멀리" if r >= 7.0 else ("보통" if r >= 4.2 else "가까이")


static func item_value(id: String) -> int:
	return ITEMS[id][1] if ITEMS.has(id) else 0


static func item_name(id: String) -> String:
	if id == HEAL_ID:
		return HEAL_NAME
	return ITEMS[id][0] if ITEMS.has(id) else id


static func item_color(id: String) -> Color:
	if id == HEAL_ID:
		return Color(0.9, 0.25, 0.4)
	return RARITY_COLORS[ITEMS[id][2]] if ITEMS.has(id) else Color.WHITE


## 등급 비율에 따라 물건 하나를 뽑는다.
static func roll_item(rich: bool, rng: RandomNumberGenerator) -> String:
	var weights: Array = RICH_RARITY_WEIGHTS if rich else RARITY_WEIGHTS
	var total := 0
	for w in weights:
		total += w
	var r := rng.randi_range(1, total)
	var rarity := 0
	for i in weights.size():
		r -= weights[i]
		if r <= 0:
			rarity = i
			break
	var pool: Array[String] = []
	for id in ITEMS:
		if ITEMS[id][2] == rarity:
			pool.append(id)
	return pool[rng.randi_range(0, pool.size() - 1)]


static func roll_contents(rich: bool, rng: RandomNumberGenerator) -> Array[String]:
	var count := rng.randi_range(2, 4) if rich else rng.randi_range(1, 3)
	var out: Array[String] = []
	for i in count:
		out.append(roll_item(rich, rng))
	if rng.randf() < (HEAL_RICH_CHANCE if rich else HEAL_CRATE_CHANCE):
		out.append(HEAL_ID)
	return out

# ---------- 터치 조작(갤럭시 S21에서 직접 눌러 보고 조정) ----------
const STICK_RADIUS := 90.0
const BUTTON_RADIUS := 46.0
const MOVE_DEADZONE := 0.12
const AIM_DEADZONE := 0.35
const STICK_REGION_TOP := 0.3
const STICK_REGION_WIDTH := 0.45

# ---------- 은신처 시설 ----------
const UPGRADE_KEYS := ["bag", "bed", "workbench"]
## key: [이름, 무엇이 늘어나는지, 단계별 값, 다음 단계로 올리는 비용]
const UPGRADES := {
	"bag": ["가방 공방", "가방 칸", [6, 8, 10, 12], [60, 200, 450]],
	"bed": ["침낭", "최대 체력", [100, 120, 140, 160], [50, 160, 380]],
	"workbench": ["작업대", "무기 해금 단계", [0, 1, 2, 3], [80, 260, 600]],
}
