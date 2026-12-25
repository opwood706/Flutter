class_name Crate3D
extends Node3D
## 상자 하나(또는 적이 떨어뜨린 자루). Flutter 판 loot_crate.dart 와 같은 규칙:
## 줍기는 들 수 있는 만큼, 가방이 차면 더 값진 것과 바꿔 담기.

const WOOD := Color(0.55, 0.38, 0.22)
const RARE := Color(0.45, 0.75, 1.0)
const SACK := Color(0.8, 0.7, 0.45)

var items: Array[String] = []
var rich := false
var is_drop := false
var highlighted := false:
	set(v):
		highlighted = v
		if _ring:
			_ring.visible = v and has_items()

var _lid: Node3D
var _ring: MeshInstance3D
var _juice: MeshInstance3D
var _body: Node3D


static func make(pos: Vector3, contents: Array[String], is_rich: bool, drop: bool) -> Crate3D:
	var c := Crate3D.new()
	c.position = pos
	c.items = contents.duplicate()
	c.rich = is_rich
	c.is_drop = drop
	c._build()
	return c


func has_items() -> bool:
	return not items.is_empty()


func _build() -> void:
	_body = Node3D.new()
	add_child(_body)
	if is_drop:
		Mats.part(_body, Mats.sphere(0.2, 12), Mats.color(SACK), Vector3(0, 0.16, 0),
				Vector3.ZERO, Vector3(1, 0.8, 1))
		Mats.part(_body, Mats.cylinder(0.06, 0.09, 0.1), Mats.color(SACK.darkened(0.3)),
				Vector3(0, 0.33, 0))
	else:
		var wood := WOOD.darkened(0.15) if rich else WOOD
		Mats.part(_body, Mats.box(0.7, 0.4, 0.5), Mats.color(wood), Vector3(0, 0.2, 0))
		for x in [-0.3, 0.3]:
			Mats.part(_body, Mats.box(0.08, 0.4, 0.54), Mats.color(wood.darkened(0.3)), Vector3(x, 0.2, 0))
		Mats.part(_body, Mats.box(0.74, 0.07, 0.54), Mats.color(wood.darkened(0.3)), Vector3(0, 0.04, 0))
		# 뚜껑(열 때 들썩인다)
		_lid = Node3D.new()
		_lid.position = Vector3(0, 0.4, 0.25)
		_body.add_child(_lid)
		Mats.part(_lid, Mats.box(0.74, 0.1, 0.54), Mats.color(wood.darkened(0.1)), Vector3(0, 0.05, -0.25))
		if rich:
			Mats.part(_lid, Mats.box(0.5, 0.04, 0.3), Mats.glow(RARE, 2.5), Vector3(0, 0.11, -0.25))
			var light := OmniLight3D.new()
			light.light_color = RARE
			light.light_energy = 0.8
			light.omni_range = 2.0
			light.position = Vector3(0, 0.8, 0)
			add_child(light)
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(0.7, 0.5, 0.5)
		shape.shape = b
		shape.position = Vector3(0, 0.25, 0)
		body.add_child(shape)
		add_child(body)
	# 움직이지 않는 몸통 조각은 재질마다 하나로 합친다(뚜껑은 따로 남아 들썩인다)
	WorldBuilder.merge_static(_body)
	# 주스가 들어 있으면 빨간 병 표시
	_juice = Mats.part(self, Mats.capsule(0.06, 0.2), Mats.glow(Color(0.95, 0.3, 0.45), 1.2),
			Vector3(0.3, 0.62, 0))
	# 가까이 가면 보이는 노란 고리
	var ring := TorusMesh.new()
	ring.inner_radius = 0.55
	ring.outer_radius = 0.6
	_ring = Mats.part(self, ring, Mats.glow(Color(1, 1, 0.4), 1.5), Vector3(0, 0.03, 0))
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.visible = false
	_refresh()


func _refresh() -> void:
	_juice.visible = items.has(GameData.HEAL_ID)
	if _ring:
		_ring.visible = highlighted and has_items()
	# 빈 상자는 어둡게
	if not has_items() and not is_drop:
		for mi in _meshes(_body):
			mi.transparency = 0.0
			mi.material_overlay = Mats.see_through(Color(0, 0, 0, 0.45))


func _meshes(n: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for c in n.get_children():
		if c is MeshInstance3D:
			out.append(c)
		out.append_array(_meshes(c))
	return out


func pop_lid() -> void:
	if _lid == null:
		return
	var tw := create_tween()
	tw.tween_property(_lid, "rotation:x", deg_to_rad(-55), 0.12)
	tw.tween_property(_lid, "rotation:x", 0.0, 0.25)


func has_room_for(p) -> bool:
	for id in items:
		if p.can_carry(id):
			return true
	return false


func can_swap_better(p) -> bool:
	if p.bag.is_empty():
		return false
	var cheapest := 1 << 30
	for id in p.bag:
		cheapest = mini(cheapest, GameData.item_value(id))
	for id in items:
		if id != GameData.HEAL_ID and GameData.item_value(id) > cheapest:
			return true
	return false


func swap_better(p) -> int:
	var swaps := 0
	while can_swap_better(p):
		var best := ""
		for id in items:
			if id != GameData.HEAL_ID and (best == "" or GameData.item_value(id) > GameData.item_value(best)):
				best = id
		var cheap: String = p.bag[0]
		for id in p.bag:
			if GameData.item_value(id) < GameData.item_value(cheap):
				cheap = id
		items.erase(best)
		p.bag.erase(cheap)
		items.append(cheap)
		p.bag.append(best)
		swaps += 1
	if swaps > 0:
		pop_lid()
	_refresh()
	return swaps


func take_items(p) -> int:
	var taken := 0
	for i in range(items.size() - 1, -1, -1):
		if p.add_to_bag(items[i]):
			items.remove_at(i)
			taken += 1
	if taken > 0:
		pop_lid()
	_refresh()
	if is_drop and not has_items():
		queue_free()
	return taken
