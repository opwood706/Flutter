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
	"acorn_pistol": {"name": "도토리 권총", "damage": 12, "fire_interval": 0.35,
		"bullet_speed": 7.0, "spread_deg": 3.0, "pellets": 1, "range": 5.2, "mag": 12,
		"reload": 1.0},
	"pinecone_shotgun": {"name": "솔방울 산탄총", "damage": 8, "fire_interval": 0.8,
		"bullet_speed": 6.5, "spread_deg": 16.0, "pellets": 5, "range": 3.2, "mag": 5,
		"reload": 1.6},
	"bee_smg": {"name": "꿀벌 기관단총", "damage": 7, "fire_interval": 0.09,
		"bullet_speed": 7.5, "spread_deg": 7.0, "pellets": 1, "range": 4.5, "mag": 30,
		"reload": 1.4},
	"needle_rifle": {"name": "가시 저격총", "damage": 50, "fire_interval": 1.0,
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
