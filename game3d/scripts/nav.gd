class_name Nav
## 적 길 찾기. 맵을 0.5미터 칸으로 나누고 건물·상자 칸을 막은 뒤 AStarGrid2D 로 찾는다.
## (Flutter 판 pathfinding.dart 와 같은 방식)

const CELL := 0.5

static var grid: AStarGrid2D


static func build() -> void:
	var size := MapData.SIZE / MapData.PX
	grid = AStarGrid2D.new()
	grid.region = Rect2i(0, 0, int(ceil(size.x / CELL)), int(ceil(size.y / CELL)))
	grid.cell_size = Vector2(CELL, CELL)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	for i in MapData.BUILDINGS.size():
		var rm := Rect2((MapData.BUILDINGS[i] as Rect2).position / MapData.PX,
				(MapData.BUILDINGS[i] as Rect2).size / MapData.PX)
		if i == MapData.WAREHOUSE_INDEX:
			_block_warehouse(rm)
		else:
			_block(rm.grow(0.35))
	for c in MapData.CRATES + MapData.WAREHOUSE_CRATES.map(func(v): return [v, true]):
		var p: Vector2 = c[0] / MapData.PX
		_block(Rect2(p - Vector2(0.35, 0.25), Vector2(0.7, 0.5)).grow(0.3))
	for r in WorldBuilder.piles:
		_block(r.grow(0.3))


## 그 점이 막힌 칸인지.
static func is_blocked(p: Vector3) -> bool:
	var c := cell_of(Vector2(p.x, p.z))
	return not grid.is_in_boundsv(c) or grid.is_point_solid(c)


## 창고는 벽만 막고 안과 문은 비운다.
static func _block_warehouse(r: Rect2) -> void:
	var t := WorldBuilder.WALL_T + 0.3
	var door := MapData.WAREHOUSE_DOOR / MapData.PX
	_block(Rect2(r.position.x - 0.3, r.position.y - 0.3, r.size.x + 0.6, t))  # 북
	_block(Rect2(r.position.x - 0.3, r.position.y - 0.3, t, r.size.y + 0.6))  # 서
	_block(Rect2(r.end.x - t + 0.3, r.position.y - 0.3, t, r.size.y + 0.6))  # 동
	var side := (r.size.x - door) / 2.0
	_block(Rect2(r.position.x - 0.3, r.end.y - t + 0.3, side + 0.3 - 0.25, t))  # 남쪽 문 왼쪽
	_block(Rect2(r.end.x - side + 0.25, r.end.y - t + 0.3, side + 0.05, t))  # 남쪽 문 오른쪽


static func _block(r: Rect2) -> void:
	var a := cell_of(r.position)
	var b := cell_of(r.end)
	for x in range(a.x, b.x + 1):
		for y in range(a.y, b.y + 1):
			var c := Vector2i(x, y)
			if grid.is_in_boundsv(c):
				grid.set_point_solid(c, true)


static func cell_of(p: Vector2) -> Vector2i:
	return Vector2i(int(floor(p.x / CELL)), int(floor(p.y / CELL)))


static func center_of(c: Vector2i) -> Vector3:
	return Vector3((c.x + 0.5) * CELL, 0, (c.y + 0.5) * CELL)


## 막히지 않은 가장 가까운 칸.
static func _open_near(c: Vector2i) -> Vector2i:
	if grid.is_in_boundsv(c) and not grid.is_point_solid(c):
		return c
	for r in range(1, 4):
		for dx in range(-r, r + 1):
			for dy in range(-r, r + 1):
				var n := c + Vector2i(dx, dy)
				if grid.is_in_boundsv(n) and not grid.is_point_solid(n):
					return n
	return c


## from 에서 to 까지 지나갈 땅 위 점들. 못 찾으면 빈 배열.
static func find_path(from: Vector3, to: Vector3) -> PackedVector3Array:
	if grid == null:
		build()
	var a := _open_near(cell_of(Vector2(from.x, from.z)))
	var b := _open_near(cell_of(Vector2(to.x, to.z)))
	var cells := grid.get_id_path(a, b)
	var out := PackedVector3Array()
	for i in range(1, cells.size()):
		out.append(center_of(cells[i]))
	if not out.is_empty():
		out[out.size() - 1] = Vector3(to.x, 0, to.z)
	return out
