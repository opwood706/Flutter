class_name MapData
## 첫 맵 "버려진 강변 마을". Flutter 판 lib/game/raid/map_data.dart 의 숫자를 그대로 옮기고
## 2D 픽셀을 3D 미터로 바꾼다(100픽셀 = 1미터, 2D의 y는 3D의 z).

const PX := 100.0

const SIZE := Vector2(3200, 2200)
const PLAYER_START := Vector2(150, 1100)
const EXTRACTS := [Vector2(3050, 150), Vector2(3050, 2050)]

const BUILDINGS := [
	Rect2(300, 300, 420, 300),
	Rect2(900, 250, 360, 260),
	Rect2(1500, 300, 500, 300),
	Rect2(2300, 250, 520, 380),
	Rect2(350, 900, 300, 420),
	Rect2(1000, 850, 380, 300),
	Rect2(1700, 900, 300, 300),
	Rect2(2300, 1000, 450, 300),
	Rect2(400, 1600, 500, 300),
	Rect2(1200, 1550, 420, 360),
	Rect2(2000, 1600, 380, 320),
]

const ROADS := [
	Rect2(0, 690, 3200, 120),
	Rect2(0, 1390, 3200, 120),
	Rect2(820, 0, 110, 2200),
	Rect2(2120, 0, 110, 2200),
]

## 들어갈 수 있는 창고: BUILDINGS 의 몇 번째인지, 남쪽 벽 문의 너비(픽셀).
## 들개 경비대장이 문 앞을 지킨다. 3D 판에만 있다.
const WAREHOUSE_INDEX := 3
const WAREHOUSE_DOOR := 180.0
## 2D 판에서 창고 문 앞에 있던 귀한 상자 셋은 3D 판에서 창고 안으로 옮겼다(CRATES 참고).
const WAREHOUSE_CRATES := []
## 창고 안에서 서성이는 들쥐
const WAREHOUSE_ENEMIES := [["rat", Vector2(2525, 525)]]

## 들어갈 수 있는 강변 집(남서쪽). 문은 창고처럼 남쪽 벽 가운데.
const HOUSE_INDEX := 8
const ENTERABLE := [WAREHOUSE_INDEX, HOUSE_INDEX]
## 집 안 상자와 적: [위치, 귀한 상자인지], [종류, 위치]
const INSIDE_CRATES := [[Vector2(820, 1840), false]]
const HOUSE_ENEMIES := [["magpie", Vector2(600, 1690)]]


## [위치, 귀한 상자인지]
const CRATES := [
	[Vector2(760, 400), false], [Vector2(250, 650), false], [Vector2(1300, 560), false],
	[Vector2(1450, 650), false], [Vector2(2100, 450), false], [Vector2(2250, 700), false],
	[Vector2(2880, 500), false], [Vector2(2400, 400), true], [Vector2(2560, 400), true],
	[Vector2(2720, 400), true], [Vector2(700, 1000), false], [Vector2(900, 1250), false],
	[Vector2(1420, 900), false], [Vector2(1650, 1250), false], [Vector2(2100, 1100), false],
	[Vector2(2800, 1350), false], [Vector2(300, 1450), false], [Vector2(950, 1500), false],
	[Vector2(1100, 2000), false], [Vector2(1700, 1700), false], [Vector2(2500, 1700), false],
	[Vector2(2700, 2000), false],
]

## [적 종류, 위치]
const ENEMY_SPAWNS := [
	["rat", Vector2(1200, 750)], ["rat", Vector2(675, 725)], ["rat", Vector2(1975, 725)],
	["rat", Vector2(1475, 1375)], ["rat", Vector2(800, 1450)], ["rat", Vector2(2175, 1425)],
	["rat", Vector2(2800, 1600)], ["rat", Vector2(1800, 2050)],
	["magpie", Vector2(1350, 200)], ["magpie", Vector2(2950, 900)],
	["magpie", Vector2(300, 2050)], ["magpie", Vector2(2600, 1450)],
	["hound", Vector2(2560, 780)],
]


## 판마다 적 자리를 조금씩 바꾸려고 쓰는 빈 자리(길과 빈터).
const SPARE_ENEMY_SPOTS := [
	Vector2(1400, 750), Vector2(2600, 760), Vector2(870, 1100), Vector2(2125, 575),
	Vector2(2170, 2080), Vector2(1725, 1425), Vector2(870, 1950), Vector2(2900, 1200),
	Vector2(1800, 230),
]


## 이번 판의 적 배치. 경비대장은 늘 창고 앞에 두고,
## 나머지는 반쯤 확률로 남는 빈 자리 하나로 옮긴다(같은 자리 두 번은 안 씀). Flutter 판과 같다.
static func roll_enemy_spawns(rng: RandomNumberGenerator) -> Array:
	var spares := SPARE_ENEMY_SPOTS.duplicate()
	for i in range(spares.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = spares[i]
		spares[i] = spares[j]
		spares[j] = t
	var out := []
	for e in ENEMY_SPAWNS:
		if e[0] != "hound" and not spares.is_empty() and rng.randf() < 0.5:
			out.append([e[0], spares.pop_back()])
		else:
			out.append([e[0], e[1]])
	return out


## 2D 픽셀 좌표를 땅 위 3D 좌표(미터)로.
static func to3d(p: Vector2, y := 0.0) -> Vector3:
	return Vector3(p.x / PX, y, p.y / PX)


static func rect_center3d(r: Rect2, y := 0.0) -> Vector3:
	return to3d(r.get_center(), y)


static func rect_size_m(r: Rect2) -> Vector2:
	return r.size / PX
