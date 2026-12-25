class_name WorldBuilder
## MapData 의 숫자로 3D 마을을 만든다. 건물·길·상자·장식·탈출 지점.

const GROUND := Color(0.36, 0.42, 0.27)
const ROAD := Color(0.42, 0.38, 0.33)
const WALLS := [Color(0.78, 0.69, 0.55), Color(0.62, 0.5, 0.42), Color(0.7, 0.72, 0.66),
		Color(0.56, 0.6, 0.66)]
const ROOFS := [Color(0.45, 0.24, 0.2), Color(0.28, 0.32, 0.38), Color(0.35, 0.3, 0.26)]
const CARDBOARD := Color(0.72, 0.55, 0.36)
const WOOD := Color(0.55, 0.38, 0.22)
const RARE := Color(0.45, 0.75, 1.0)
const EXIT := Color(0.35, 1.0, 0.5)

## 지은 건물들. 강아지를 가리면 지붕과 벽 윗부분을 숨긴다(쿼터뷰에서 주인공이 안 보이는 일을 막으려고).
static var buildings: Array[Dictionary] = []
## 골판지 더미가 차지한 땅(미터). 길 찾기에서 막는다.
static var piles: Array[Rect2] = []


static func build(root: Node3D, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	_ground(root)
	for r in MapData.ROADS:
		_road(root, r)
	buildings.clear()
	piles.clear()
	var i := 0
	for r in MapData.BUILDINGS:
		if i == MapData.WAREHOUSE_INDEX:
			_warehouse(root, r)
		elif i == MapData.HOUSE_INDEX:
			_house(root, r)
		else:
			_building(root, r, i, rng)
		i += 1
	for e in MapData.EXTRACTS:
		_extract(root, MapData.to3d(e))
	_lamps(root)
	_fences(root, rng)
	_trees(root, rng)
	_edges(root)
	merge_static(root)


static func _ground(root: Node3D) -> void:
	var size := MapData.SIZE / MapData.PX
	var p := PlaneMesh.new()
	p.size = size + Vector2(20, 20)
	Mats.part(root, p, Mats.color(GROUND, 1.0), Vector3(size.x / 2, 0, size.y / 2))
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(size.x + 20, 1, size.y + 20)
	shape.shape = b
	shape.position = Vector3(size.x / 2, -0.5, size.y / 2)
	body.add_child(shape)
	root.add_child(body)


static func _road(root: Node3D, r: Rect2) -> void:
	var s := MapData.rect_size_m(r)
	var mi := Mats.part(root, Mats.box(s.x, 0.02, s.y), Mats.color(ROAD, 0.95),
			MapData.rect_center3d(r, 0.01))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# 가운데 점선
	var long := s.x > s.y
	var length := s.x if long else s.y
	var n := int(length / 2.0)
	for k in n:
		var t := -length / 2 + 1.0 + k * 2.0
		var pos := MapData.rect_center3d(r, 0.025) + (Vector3(t, 0, 0) if long else Vector3(0, 0, t))
		var dash := Mats.part(root, Mats.box(0.8 if long else 0.08, 0.01, 0.08 if long else 0.8),
				Mats.color(Color(0.85, 0.8, 0.6), 0.9), pos)
		dash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _building(root: Node3D, r: Rect2, index: int, rng: RandomNumberGenerator) -> void:
	var s := MapData.rect_size_m(r)
	var h := 2.4 + rng.randf() * 1.0
	var center := MapData.rect_center3d(r)
	var wall: Color = WALLS[index % WALLS.size()]
	var roof: Color = ROOFS[index % ROOFS.size()]
	var node := Node3D.new()
	node.position = center
	root.add_child(node)
	var full := Node3D.new()
	node.add_child(full)
	_cutaway(node, s, wall)
	buildings.append({"rect": Rect2(r.position / MapData.PX, s), "h": h, "full": full,
			"cut": node.get_child(node.get_child_count() - 1)})
	node = full
	Mats.part(node, Mats.box(s.x, h, s.y), Mats.color(wall), Vector3(0, h / 2, 0))
	# 바닥 띠(더러워진 아랫부분)
	Mats.part(node, Mats.box(s.x + 0.04, 0.4, s.y + 0.04), Mats.color(wall.darkened(0.35)),
			Vector3(0, 0.2, 0))
	# 지붕: 처마가 나온 판 + 가운데 용마루
	Mats.part(node, Mats.box(s.x + 0.5, 0.22, s.y + 0.5), Mats.color(roof), Vector3(0, h + 0.11, 0))
	Mats.part(node, Mats.box(s.x * 0.7, 0.35, s.y * 0.5), Mats.color(roof.darkened(0.2)),
			Vector3(0, h + 0.38, 0))
	# 지붕 위 환풍기와 물통
	Mats.part(node, Mats.cylinder(0.3, 0.3, 0.5), Mats.color(Color(0.55, 0.57, 0.6), 0.5, 0.5),
			Vector3(s.x * 0.25, h + 0.47, -s.y * 0.15))
	# 창문: 몇 개는 불이 켜져 있다(저녁 분위기)
	var lit := Color(1.0, 0.78, 0.4)
	var dark := Color(0.16, 0.2, 0.26)
	var cols := maxi(1, int(s.x / 1.6))
	for c in cols:
		var x := -s.x / 2 + (c + 0.5) * s.x / cols
		for side in [-1.0, 1.0]:
			var on := rng.randf() < 0.35
			var mat := Mats.glow(lit, 1.5) if on else Mats.color(dark, 0.2)
			Mats.part(node, Mats.box(0.7, 0.6, 0.04), mat, Vector3(x, h * 0.6, side * (s.y / 2 + 0.02)))
			Mats.part(node, Mats.box(0.8, 0.08, 0.1), Mats.color(wall.darkened(0.4)),
					Vector3(x, h * 0.6 - 0.34, side * (s.y / 2 + 0.05)))
	# 앞문
	Mats.part(node, Mats.box(0.9, 1.6, 0.06), Mats.color(Color(0.3, 0.2, 0.14)),
			Vector3(-s.x * 0.2, 0.8, s.y / 2 + 0.03))
	node = full.get_parent()
	# 벽에 기대 둔 골판지 상자 더미
	for k in 2 + rng.randi() % 3:
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var along := (rng.randf() - 0.5) * s.x * 0.8
		var base := Vector3(along, 0, side * (s.y / 2 + 0.45))
		_box_pile(node, base, rng)
	# 충돌
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(s.x, h, s.y)
	shape.shape = b
	shape.position = Vector3(0, h / 2, 0)
	body.add_child(shape)
	node.add_child(body)


## 들어갈 수 있는 창고. 남쪽 벽 가운데에 문이 있고, 안에는 선반·지게차·상자 더미와 매달린 전등.
## 강아지가 안에 있거나 뒤에 있으면 지붕과 남쪽 벽 윗부분을 걷는다.
const WAREHOUSE_H := 3.0
const WALL_T := 0.2


static func _warehouse(root: Node3D, r: Rect2) -> void:
	var s := MapData.rect_size_m(r)
	var node := Node3D.new()
	node.position = MapData.rect_center3d(r)
	root.add_child(node)
	var wall := Color(0.55, 0.58, 0.62)
	var h := WAREHOUSE_H
	var door := MapData.WAREHOUSE_DOOR / MapData.PX
	var side := (s.x - door) / 2.0
	# 바닥(콘크리트)과 바닥 노란 선
	Mats.part(node, Mats.box(s.x, 0.03, s.y), Mats.color(Color(0.42, 0.42, 0.44), 0.9), Vector3(0, 0.015, 0))
	Mats.part(node, Mats.box(s.x - 0.8, 0.005, 0.08), Mats.color(Color(0.9, 0.75, 0.2)), Vector3(0, 0.035, 0.6))
	var body := StaticBody3D.new()
	node.add_child(body)
	# 늘 보이는 벽: 북·서·동
	for spec in [[Vector3(0, h / 2, -s.y / 2 + WALL_T / 2), Vector3(s.x, h, WALL_T)],
			[Vector3(-s.x / 2 + WALL_T / 2, h / 2, 0), Vector3(WALL_T, h, s.y)],
			[Vector3(s.x / 2 - WALL_T / 2, h / 2, 0), Vector3(WALL_T, h, s.y)]]:
		Mats.part(node, Mats.box(spec[1].x, spec[1].y, spec[1].z), Mats.color(wall), spec[0])
		_wall_shape(body, spec[0], spec[1])
	# 골함석 줄무늬(바깥 벽)
	for k in int(s.x / 0.5):
		Mats.part(node, Mats.box(0.05, h, 0.02), Mats.color(wall.darkened(0.15)),
				Vector3(-s.x / 2 + 0.25 + k * 0.5, h / 2, -s.y / 2 - 0.01))
	# 남쪽 벽(문 양옆): 충돌은 늘, 모양은 높은 판(full)과 낮은 판(cut)
	var full := Node3D.new()
	node.add_child(full)
	var cut := Node3D.new()
	cut.visible = false
	node.add_child(cut)
	for sx in [-1.0, 1.0]:
		var cx: float = sx * (door / 2 + side / 2)
		var pos := Vector3(cx, h / 2, s.y / 2 - WALL_T / 2)
		Mats.part(full, Mats.box(side, h, WALL_T), Mats.color(wall), pos)
		Mats.part(cut, Mats.box(side, 0.55, WALL_T), Mats.color(wall), Vector3(cx, 0.275, s.y / 2 - WALL_T / 2))
		_wall_shape(body, pos, Vector3(side, h, WALL_T))
	# 문 위 들보와 노란 경고 띠, 열린 셔터
	Mats.part(full, Mats.box(door, 0.6, WALL_T), Mats.color(wall.darkened(0.1)), Vector3(0, h - 0.3, s.y / 2 - WALL_T / 2))
	Mats.part(full, Mats.box(door, 0.08, WALL_T + 0.02), Mats.color(Color(0.95, 0.78, 0.15)), Vector3(0, h - 0.62, s.y / 2 - WALL_T / 2))
	Mats.part(full, Mats.box(door, 0.35, 0.3), Mats.color(Color(0.4, 0.42, 0.45), 0.5, 0.5), Vector3(0, h - 0.15, s.y / 2 - 0.25))
	# 지붕
	Mats.part(full, Mats.box(s.x + 0.4, 0.18, s.y + 0.4), Mats.color(Color(0.3, 0.33, 0.38)), Vector3(0, h + 0.09, 0))
	for k in int(s.x / 0.8):
		Mats.part(full, Mats.box(0.06, 0.05, s.y + 0.4), Mats.color(Color(0.24, 0.26, 0.3)), Vector3(-s.x / 2 + 0.4 + k * 0.8, h + 0.2, 0))
	# 안: 북쪽 벽 선반 두 줄과 상자
	var rng := RandomNumberGenerator.new()
	rng.seed = 33
	for x in [-s.x / 4, s.x / 4]:
		var shelf := Vector3(x, 0, -s.y / 2 + 0.55)
		for y in [0.05, 0.85, 1.65]:
			Mats.part(node, Mats.box(1.9, 0.06, 0.6), Mats.color(Color(0.3, 0.45, 0.6), 0.5, 0.4), shelf + Vector3(0, y, 0))
		for px in [-0.92, 0.92]:
			Mats.part(node, Mats.box(0.06, 2.2, 0.06), Mats.color(Color(0.25, 0.35, 0.5), 0.5, 0.4), shelf + Vector3(px, 1.1, 0.27))
			Mats.part(node, Mats.box(0.06, 2.2, 0.06), Mats.color(Color(0.25, 0.35, 0.5), 0.5, 0.4), shelf + Vector3(px, 1.1, -0.27))
		for y in [0.08, 0.88, 1.68]:
			for k in 3:
				if rng.randf() < 0.8:
					var sz := 0.38 + rng.randf() * 0.12
					Mats.part(node, Mats.box(sz, sz * 0.85, 0.45), Mats.color(CARDBOARD.darkened(rng.randf() * 0.25)),
							shelf + Vector3(-0.6 + k * 0.6, y + sz * 0.43, 0), Vector3(0, rng.randf_range(-8, 8), 0))
		_wall_shape(body, shelf + Vector3(0, 1.1, 0), Vector3(1.9, 2.2, 0.6))
		piles.append(Rect2(node.position.x + x - 0.95, node.position.z + shelf.z - 0.3, 1.9, 0.6))
	# 지게차(서쪽 앞)
	var fl := Node3D.new()
	fl.position = Vector3(-s.x / 2 + 0.9, 0, s.y / 2 - 1.0)
	fl.rotation_degrees.y = 25
	node.add_child(fl)
	Mats.part(fl, Mats.box(0.8, 0.6, 1.1), Mats.color(Color(0.95, 0.7, 0.15)), Vector3(0, 0.45, 0))
	Mats.part(fl, Mats.box(0.7, 0.06, 0.7), Mats.color(Color(0.2, 0.2, 0.22)), Vector3(0, 1.35, 0.15))
	for px in [-0.3, 0.3]:
		Mats.part(fl, Mats.box(0.05, 1.0, 0.05), Mats.color(Color(0.2, 0.2, 0.22)), Vector3(px, 1.0, 0.45))
		Mats.part(fl, Mats.box(0.05, 1.0, 0.05), Mats.color(Color(0.2, 0.2, 0.22)), Vector3(px, 1.0, -0.15))
		Mats.part(fl, Mats.box(0.08, 1.9, 0.08), Mats.color(Color(0.3, 0.3, 0.32), 0.5, 0.5), Vector3(px, 0.95, -0.6))
		Mats.part(fl, Mats.box(0.08, 0.04, 0.7), Mats.color(Color(0.3, 0.3, 0.32), 0.5, 0.5), Vector3(px, 0.12, -0.95))
		Mats.part(fl, Mats.cylinder(0.16, 0.16, 0.12, 12), Mats.color(Color(0.1, 0.1, 0.1)), Vector3(px * 1.45, 0.16, 0.35), Vector3(0, 0, 90))
	var fpos := node.position + fl.position
	_wall_shape(body, fl.position + Vector3(0, 0.5, 0), Vector3(1.0, 1.0, 1.3))
	piles.append(Rect2(fpos.x - 0.6, fpos.z - 0.8, 1.2, 1.6))
	# 동쪽 앞 상자 더미
	_box_pile(node, Vector3(s.x / 2 - 0.9, 0, s.y / 2 - 0.9), rng)
	# 매달린 전등 두 개
	for x in [-s.x / 4, s.x / 4]:
		Mats.part(full, Mats.cylinder(0.01, 0.01, 0.6), Mats.color(Color(0.1, 0.1, 0.1)), Vector3(x, h - 0.3, 0))
		Mats.part(node, Mats.cylinder(0.12, 0.25, 0.15, 14), Mats.color(Color(0.2, 0.25, 0.22), 0.5, 0.4), Vector3(x, h - 0.65, 0))
		Mats.part(node, Mats.sphere(0.08), Mats.glow(Color(1, 0.85, 0.55), 3.0), Vector3(x, h - 0.75, 0))
		var light := OmniLight3D.new()
		light.light_color = Color(1, 0.82, 0.55)
		light.light_energy = 1.8
		light.omni_range = 4.5
		light.position = Vector3(x, h - 0.9, 0)
		node.add_child(light)
	buildings.append({"rect": Rect2(r.position / MapData.PX, s), "h": h, "full": full, "cut": cut})


## 들어갈 수 있는 강변 집: 나무 바닥, 침대, 식탁과 의자, 소파, 부엌 조리대, 둥근 깔개, 천장 전등.
static func _house(root: Node3D, r: Rect2) -> void:
	var s := MapData.rect_size_m(r)
	var node := Node3D.new()
	node.position = MapData.rect_center3d(r)
	root.add_child(node)
	var wall := Color(0.86, 0.78, 0.64)
	var wood := Color(0.6, 0.42, 0.26)
	var h := 2.7
	var door := MapData.WAREHOUSE_DOOR / MapData.PX
	var side := (s.x - door) / 2.0
	Mats.part(node, Mats.box(s.x, 0.03, s.y), Mats.color(wood), Vector3(0, 0.015, 0))
	for k in int(s.y / 0.4):
		Mats.part(node, Mats.box(s.x, 0.004, 0.02), Mats.color(wood.darkened(0.3)), Vector3(0, 0.033, -s.y / 2 + 0.2 + k * 0.4))
	var body := StaticBody3D.new()
	node.add_child(body)
	for spec in [[Vector3(0, h / 2, -s.y / 2 + WALL_T / 2), Vector3(s.x, h, WALL_T)],
			[Vector3(-s.x / 2 + WALL_T / 2, h / 2, 0), Vector3(WALL_T, h, s.y)],
			[Vector3(s.x / 2 - WALL_T / 2, h / 2, 0), Vector3(WALL_T, h, s.y)]]:
		Mats.part(node, Mats.box(spec[1].x, spec[1].y, spec[1].z), Mats.color(wall), spec[0])
		_wall_shape(body, spec[0], spec[1])
	# 북쪽 벽 창문 둘(불 켜짐)
	for x in [-s.x / 4, s.x / 4]:
		Mats.part(node, Mats.box(0.8, 0.6, 0.03), Mats.glow(Color(1, 0.8, 0.45), 1.2), Vector3(x, 1.6, -s.y / 2 + WALL_T + 0.01))
	var full := Node3D.new()
	node.add_child(full)
	var cut := Node3D.new()
	cut.visible = false
	node.add_child(cut)
	for sx in [-1.0, 1.0]:
		var cx: float = sx * (door / 2 + side / 2)
		var pos := Vector3(cx, h / 2, s.y / 2 - WALL_T / 2)
		Mats.part(full, Mats.box(side, h, WALL_T), Mats.color(wall), pos)
		Mats.part(full, Mats.box(0.7, 0.6, 0.03), Mats.glow(Color(1, 0.8, 0.45), 1.2), Vector3(cx, 1.6, s.y / 2 + 0.01))
		Mats.part(cut, Mats.box(side, 0.55, WALL_T), Mats.color(wall), Vector3(cx, 0.275, s.y / 2 - WALL_T / 2))
		_wall_shape(body, pos, Vector3(side, h, WALL_T))
	Mats.part(full, Mats.box(door, h - 2.0, WALL_T), Mats.color(wall.darkened(0.1)), Vector3(0, 2.0 + (h - 2.0) / 2, s.y / 2 - WALL_T / 2))
	# 활짝 열린 나무 문짝
	Mats.part(node, Mats.box(0.06, 2.0, door * 0.5), Mats.color(Color(0.42, 0.26, 0.16)), Vector3(-door / 2 + 0.03, 1.0, s.y / 2 + door * 0.25))
	# 지붕: 빨간 박공 느낌(두 장)
	var roof := Color(0.62, 0.24, 0.2)
	for sz in [-1.0, 1.0]:
		Mats.part(full, Mats.box(s.x + 0.5, 0.15, s.y / 2 + 0.35), Mats.color(roof),
				Vector3(0, h + 0.45, sz * (s.y / 4 + 0.1)), Vector3(sz * 18.0, 0, 0))
	Mats.part(full, Mats.box(s.x + 0.6, 0.18, 0.25), Mats.color(roof.darkened(0.3)), Vector3(0, h + 0.85, 0))
	# 둥근 깔개
	Mats.part(node, Mats.cylinder(0.9, 0.9, 0.02, 28), Mats.color(Color(0.35, 0.5, 0.62)), Vector3(0.2, 0.04, 0.1))
	# 침대(서북쪽)
	var bed := Vector3(-s.x / 2 + 0.75, 0, -s.y / 2 + 1.1)
	Mats.part(node, Mats.box(1.1, 0.35, 1.9), Mats.color(wood.darkened(0.2)), bed + Vector3(0, 0.18, 0))
	Mats.part(node, Mats.box(1.0, 0.12, 1.4), Mats.color(Color(0.85, 0.45, 0.4)), bed + Vector3(0, 0.41, 0.2))
	Mats.part(node, Mats.box(0.8, 0.12, 0.35), Mats.color(Color(0.95, 0.93, 0.88)), bed + Vector3(0, 0.42, -0.7))
	_wall_shape(body, bed + Vector3(0, 0.25, 0), Vector3(1.1, 0.5, 1.9))
	piles.append(Rect2(node.position.x + bed.x - 0.55, node.position.z + bed.z - 0.95, 1.1, 1.9))
	# 식탁과 의자(가운데 동쪽)
	var tb := Vector3(s.x / 4 + 0.3, 0, -0.2)
	Mats.part(node, Mats.box(1.0, 0.06, 0.7), Mats.color(wood), tb + Vector3(0, 0.75, 0))
	for px in [-0.42, 0.42]:
		for pz in [-0.28, 0.28]:
			Mats.part(node, Mats.box(0.06, 0.75, 0.06), Mats.color(wood.darkened(0.3)), tb + Vector3(px, 0.37, pz))
	for pz in [-0.6, 0.6]:
		Mats.part(node, Mats.box(0.4, 0.05, 0.4), Mats.color(wood.lightened(0.1)), tb + Vector3(0, 0.45, pz))
		Mats.part(node, Mats.box(0.4, 0.45, 0.05), Mats.color(wood.lightened(0.1)), tb + Vector3(0, 0.7, pz + signf(pz) * 0.18))
	Mats.part(node, Mats.cylinder(0.08, 0.06, 0.14), Mats.color(Color(0.9, 0.9, 0.95)), tb + Vector3(0.2, 0.85, 0))
	_wall_shape(body, tb + Vector3(0, 0.4, 0), Vector3(1.0, 0.8, 0.7))
	piles.append(Rect2(node.position.x + tb.x - 0.5, node.position.z + tb.z - 0.35, 1.0, 0.7))
	# 부엌 조리대(동북쪽)
	var kc := Vector3(s.x / 2 - 0.5, 0, -s.y / 2 + 0.6)
	Mats.part(node, Mats.box(0.7, 0.9, 1.2), Mats.color(Color(0.92, 0.92, 0.9)), kc + Vector3(0, 0.45, 0))
	Mats.part(node, Mats.box(0.72, 0.05, 1.22), Mats.color(Color(0.3, 0.3, 0.32)), kc + Vector3(0, 0.92, 0))
	Mats.part(node, Mats.box(0.4, 0.05, 0.4), Mats.color(Color(0.6, 0.65, 0.7), 0.3, 0.6), kc + Vector3(0, 0.95, 0.2))
	_wall_shape(body, kc + Vector3(0, 0.45, 0), Vector3(0.7, 0.9, 1.2))
	piles.append(Rect2(node.position.x + kc.x - 0.35, node.position.z + kc.z - 0.6, 0.7, 1.2))
	# 소파(서남쪽)
	var sf := Vector3(-s.x / 2 + 0.6, 0, s.y / 2 - 0.9)
	Mats.part(node, Mats.box(0.8, 0.4, 1.5), Mats.color(Color(0.45, 0.6, 0.4)), sf + Vector3(0, 0.2, 0))
	Mats.part(node, Mats.box(0.25, 0.45, 1.5), Mats.color(Color(0.4, 0.55, 0.36)), sf + Vector3(-0.28, 0.6, 0))
	_wall_shape(body, sf + Vector3(0, 0.3, 0), Vector3(0.8, 0.6, 1.5))
	piles.append(Rect2(node.position.x + sf.x - 0.4, node.position.z + sf.z - 0.75, 0.8, 1.5))
	# 천장 전등
	Mats.part(node, Mats.sphere(0.1), Mats.glow(Color(1, 0.88, 0.6), 3.0), Vector3(0, h - 0.4, 0))
	var light := OmniLight3D.new()
	light.light_color = Color(1, 0.82, 0.58)
	light.light_energy = 1.6
	light.omni_range = 4.5
	light.position = Vector3(0, h - 0.5, 0)
	node.add_child(light)
	buildings.append({"rect": Rect2(r.position / MapData.PX, s), "h": h, "full": full, "cut": cut})


static func _wall_shape(body: StaticBody3D, pos: Vector3, size: Vector3) -> void:
	var shape := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	shape.shape = b
	shape.position = pos
	body.add_child(shape)


## 건물이 가릴 때 대신 보이는 낮은 벽과 바닥(덕코프식 지붕 걷기와 같은 원리).
static func _cutaway(node: Node3D, s: Vector2, wall: Color) -> void:
	var cut := Node3D.new()
	cut.visible = false
	node.add_child(cut)
	var low := 0.55
	var t := 0.15
	var m := Mats.color(wall.darkened(0.1))
	Mats.part(cut, Mats.box(s.x, 0.02, s.y), Mats.color(Color(0.3, 0.27, 0.24)), Vector3(0, 0.02, 0))
	Mats.part(cut, Mats.box(s.x, low, t), m, Vector3(0, low / 2, -s.y / 2 + t / 2))
	Mats.part(cut, Mats.box(s.x, low, t), m, Vector3(0, low / 2, s.y / 2 - t / 2))
	Mats.part(cut, Mats.box(t, low, s.y), m, Vector3(-s.x / 2 + t / 2, low / 2, 0))
	Mats.part(cut, Mats.box(t, low, s.y), m, Vector3(s.x / 2 - t / 2, low / 2, 0))
	# 안에 쌓인 짐(창고 느낌)
	Mats.part(cut, Mats.box(s.x * 0.3, 0.5, 0.6), Mats.color(CARDBOARD), Vector3(-s.x * 0.2, 0.25, -s.y * 0.25))
	Mats.part(cut, Mats.box(0.8, 0.9, 0.8), Mats.color(WOOD), Vector3(s.x * 0.25, 0.45, s.y * 0.1))


## 쿼터뷰에서 pos 를 가리는 건물은 윗부분을 숨긴다. view 는 카메라 쪽 방향(높이 1당 앞으로 나오는 거리).
static func update_cutaways(pos: Vector3, view: float) -> void:
	for b in buildings:
		var r: Rect2 = b["rect"]
		var reach: float = (b["h"] as float) * view + 0.6
		var hide := pos.x > r.position.x - 0.6 and pos.x < r.end.x + 0.6 \
				and r.end.y > pos.z - 0.2 and r.position.y < pos.z + reach
		(b["full"] as Node3D).visible = not hide
		(b["cut"] as Node3D).visible = hide


static func _box_pile(parent: Node3D, base: Vector3, rng: RandomNumberGenerator) -> void:
	var layers := 1 + rng.randi() % 3
	# 총알과 몸이 지나가지 못하게
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(1.5, layers * 0.48, 0.55)
	shape.shape = b
	shape.position = base + Vector3(0, b.size.y / 2, 0)
	body.add_child(shape)
	parent.add_child(body)
	var world := parent.position + base
	piles.append(Rect2(world.x - 0.75, world.z - 0.28, 1.5, 0.55))
	for l in layers:
		var count := 3 - l
		for k in count:
			var sz := 0.42 + rng.randf() * 0.12
			var pos := base + Vector3((k - (count - 1) / 2.0) * 0.5, sz / 2 + l * 0.48, 0)
			var mi := Mats.part(parent, Mats.box(sz, sz * 0.9, sz),
					Mats.color(CARDBOARD.darkened(rng.randf() * 0.2)), pos,
					Vector3(0, rng.randf_range(-12, 12), 0))
			# 테이프 줄
			Mats.part(mi, Mats.box(sz + 0.005, 0.06, 0.08), Mats.color(Color(0.82, 0.7, 0.5)),
					Vector3(0, sz * 0.45, 0))


static func _extract(root: Node3D, pos: Vector3) -> void:
	var node := Node3D.new()
	node.position = pos
	root.add_child(node)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.82
	ring.outer_radius = 0.92
	var mi := Mats.part(node, ring, Mats.glow(EXIT, 2.0), Vector3(0, 0.03, 0))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var disk := Mats.part(node, Mats.cylinder(0.85, 0.85, 0.01, 32),
			Mats.see_through(Color(EXIT, 0.18)), Vector3(0, 0.02, 0))
	disk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# 깃대와 초록 깃발
	Mats.part(node, Mats.cylinder(0.03, 0.03, 2.2), Mats.color(Color(0.8, 0.8, 0.8), 0.4, 0.6),
			Vector3(0.7, 1.1, 0))
	Mats.part(node, Mats.box(0.5, 0.32, 0.02), Mats.glow(EXIT, 1.2), Vector3(0.96, 1.98, 0))
	var light := OmniLight3D.new()
	light.light_color = EXIT
	light.light_energy = 1.5
	light.omni_range = 3.5
	light.position = Vector3(0, 1.2, 0)
	node.add_child(light)


static func _lamps(root: Node3D) -> void:
	# 큰길이 만나는 네 곳에 가로등
	for x in [875.0, 2175.0]:
		for y in [750.0, 1450.0]:
			var base := MapData.to3d(Vector2(x + 90, y - 90))
			Mats.part(root, Mats.cylinder(0.06, 0.08, 3.0), Mats.color(Color(0.2, 0.22, 0.24), 0.5, 0.6),
					base + Vector3(0, 1.5, 0))
			Mats.part(root, Mats.box(0.5, 0.08, 0.2), Mats.color(Color(0.2, 0.22, 0.24)),
					base + Vector3(-0.2, 3.0, 0))
			Mats.part(root, Mats.sphere(0.12), Mats.glow(Color(1.0, 0.85, 0.55), 3.0),
					base + Vector3(-0.38, 2.9, 0))
			var light := OmniLight3D.new()
			light.light_color = Color(1.0, 0.8, 0.5)
			light.light_energy = 2.0
			light.omni_range = 6.0
			light.position = base + Vector3(-0.38, 2.7, 0)
			root.add_child(light)


static func _fences(root: Node3D, rng: RandomNumberGenerator) -> void:
	# 큰길 가장자리를 따라 끊긴 나무 울타리
	for r in MapData.ROADS:
		var s := MapData.rect_size_m(r)
		if s.x < s.y:
			continue
		for side in [-1.0, 1.0]:
			var z: float = r.get_center().y / MapData.PX + side * (s.y / 2 + 0.25)
			var x: float = 0.5
			while x < s.x - 0.5:
				if rng.randf() < 0.55 and not _near_cross(x):
					Mats.part(root, Mats.box(1.6, 0.06, 0.05), Mats.color(WOOD.darkened(0.25)),
							Vector3(x + 0.8, 0.45, z))
					Mats.part(root, Mats.box(1.6, 0.06, 0.05), Mats.color(WOOD.darkened(0.25)),
							Vector3(x + 0.8, 0.25, z))
					for px in [x, x + 1.6]:
						Mats.part(root, Mats.box(0.08, 0.6, 0.08), Mats.color(WOOD.darkened(0.4)),
								Vector3(px, 0.3, z))
				x += 2.0


static func _near_cross(x: float) -> bool:
	return abs(x - 8.75) < 1.5 or abs(x - 21.75) < 1.5


static func _trees(root: Node3D, rng: RandomNumberGenerator) -> void:
	var size := MapData.SIZE / MapData.PX
	var placed := 0
	var tries := 0
	while placed < 26 and tries < 400:
		tries += 1
		var p := Vector2(rng.randf() * size.x, rng.randf() * size.y)
		if not _free(p * MapData.PX, 140.0):
			continue
		placed += 1
		var base := Vector3(p.x, 0, p.y)
		var h := 1.2 + rng.randf() * 0.8
		Mats.part(root, Mats.cylinder(0.12, 0.16, h), Mats.color(Color(0.36, 0.25, 0.17)),
				base + Vector3(0, h / 2, 0))
		var leaf := Color(0.25, 0.42, 0.22).lightened(rng.randf() * 0.15)
		Mats.part(root, Mats.sphere(0.8, 12), Mats.color(leaf), base + Vector3(0, h + 0.5, 0),
				Vector3.ZERO, Vector3(1, 0.85, 1))
		Mats.part(root, Mats.sphere(0.55, 12), Mats.color(leaf.lightened(0.1)),
				base + Vector3(0.35, h + 0.95, 0.2))


## 건물·길·상자·탈출 지점에서 떨어진 빈터인지.
static func _free(p: Vector2, margin: float) -> bool:
	for r in MapData.BUILDINGS:
		if (r as Rect2).grow(margin).has_point(p):
			return false
	for r in MapData.ROADS:
		if (r as Rect2).grow(margin * 0.5).has_point(p):
			return false
	for c in MapData.CRATES:
		if (c[0] as Vector2).distance_to(p) < margin:
			return false
	for e in MapData.EXTRACTS:
		if (e as Vector2).distance_to(p) < margin * 1.5:
			return false
	if MapData.PLAYER_START.distance_to(p) < margin * 2:
		return false
	return true


static func _edges(root: Node3D) -> void:
	# 맵 바깥으로 못 나가게 보이지 않는 벽
	var size := MapData.SIZE / MapData.PX
	var body := StaticBody3D.new()
	root.add_child(body)
	for spec in [[Vector3(size.x / 2, 1, -0.5), Vector3(size.x, 2, 1)],
			[Vector3(size.x / 2, 1, size.y + 0.5), Vector3(size.x, 2, 1)],
			[Vector3(-0.5, 1, size.y / 2), Vector3(1, 2, size.y)],
			[Vector3(size.x + 0.5, 1, size.y / 2), Vector3(1, 2, size.y)]]:
		var shape := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = spec[1]
		shape.shape = b
		shape.position = spec[0]
		body.add_child(shape)


## 움직이지 않는 조각을 재질·그림자·8m 칸마다 한 덩어리로 합친다(휴대폰 그리기 횟수 줄이기).
## 건물의 지붕(full)·잘린 벽(cut)처럼 켜고 끄는 묶음은 따로 합쳐서 지붕 걷기는 그대로 된다.
const MERGE_TILE := 8.0


static func merge_static(container: Node3D) -> void:
	for child in container.get_children():
		if child is Node3D and not (child is MeshInstance3D) and not (child is CollisionObject3D) \
				and not (child is Light3D) and not (child is Camera3D):
			merge_static(child)
	var groups := {}
	var originals: Array[MeshInstance3D] = []
	for child in container.get_children():
		if child is MeshInstance3D:
			_collect(child, Transform3D.IDENTITY, groups, originals, container)
	if originals.size() < 2:
		return
	for key in groups:
		var g: Dictionary = groups[key]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for item in g["items"]:
			st.append_from(item[0], 0, item[1])
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = g["mat"]
		mi.cast_shadow = g["shadow"]
		container.add_child(mi)
	for o in originals:
		container.remove_child(o)
		o.free()


static func _collect(mi: MeshInstance3D, parent_xf: Transform3D, groups: Dictionary,
		originals: Array[MeshInstance3D], top: Node3D) -> void:
	var xf := parent_xf * mi.transform
	if mi.get_parent() == top:
		originals.append(mi)
	if mi.mesh != null and mi.material_override != null and mi.visible:
		var world_pos := (top.global_transform * xf).origin if top.is_inside_tree() else xf.origin
		var tile := Vector2i(floori(world_pos.x / MERGE_TILE), floori(world_pos.z / MERGE_TILE))
		var key := "%d|%d|%d|%d" % [mi.material_override.get_instance_id(), mi.cast_shadow, tile.x, tile.y]
		if not groups.has(key):
			groups[key] = {"mat": mi.material_override, "shadow": mi.cast_shadow, "items": []}
		groups[key]["items"].append([mi.mesh, xf])
	for c in mi.get_children():
		if c is MeshInstance3D:
			_collect(c, xf, groups, originals, top)
