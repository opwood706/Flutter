class_name DogModel
extends Node3D
## 주인공 마스코트(남색 여우). 사용자가 보내 준 캐릭터 시트(2026-12-28)를 따른다.
## 모양은 tools/make-mascot-model.py 가 거리 함수로 조각해 만든 assets/models/mascot.glb.
## 두 발로 서서 두 손으로 총을 든다. 큰 머리, 파란 눈, 흰 볼과 가슴, 가슴의 파란 D,
## 하늘색 귀 안쪽과 앞머리, 지그재그 줄무늬에 끝이 흰 큰 꼬리, 올리브색 가방. 앞은 -Z 방향.
## (클래스 이름은 다른 파일과 맞추려고 DogModel 그대로 둔다)
## assets/models/mascot-meshy.glb 가 있으면(Meshy 같은 이미지→3D 도구에서 받은 모델) 그것을 먼저 쓴다.


var walk := 0.0  ## 0~1, 걷는 정도
var weapon_id := "acorn_pistol"
var _t := 0.0
var _legs: Array[Node3D] = []
var _ears: Array[Node3D] = []
var _tail: Node3D
var _body: Node3D
var _head: Node3D
var _gun: Node3D
var _ear_rest: Array = []

const MODEL := preload("res://assets/models/mascot.glb")
## 이미지→3D 도구에서 받은 모델을 이 이름으로 넣으면 조각 모델 대신 쓴다
const IMPORTED_PATH := "res://assets/models/mascot-meshy.glb"
## 받은 모델을 맞출 키(귀 끝까지, 미터). 받은 모델은 몸이 가늘어 위에서 보면 작아 보여서
## 조각 모델(1.04m)보다 10% 크게 둔다
const HEIGHT := 1.15
## glTF 모델은 보통 +Z 를 앞으로 만든다. 게임은 -Z 가 앞이라 반 바퀴 돌린다
const IMPORTED_TURN := 180.0
var imported := false
var _hand_slot: Node3D  ## 받은 모델의 손에 붙은 총 자리(뼈를 따라 움직임)
var _anim: AnimationPlayer
var _walk_anim := ""
var _idle_anim := ""
var _run_anim := ""
var _shoot_anim := ""
var _shoot_left := 0.0  ## 쏘기 동작이 남은 시간(초)
var _recoil := 0.0  ## 0~1, 총이 뒤로 튀는 정도
var _gun_base := Vector3.ZERO
const WEAPONS := preload("res://assets/models/weapons.glb")


func _init() -> void:
	_build()


func _build() -> void:
	if ResourceLoader.exists(IMPORTED_PATH):
		use_imported(load(IMPORTED_PATH))
		return
	_build_sculpted()


func _build_sculpted() -> void:
	# 매끈한 조각 모델(tools/make-mascot-model.py 가 만든 mascot.glb)을 불러와 움직일 부위를 찾는다
	var scene: Node3D = MODEL.instantiate()
	add_child(scene)
	_body = scene.find_child("Body", true, false)
	_head = _body.find_child("Head", true, false)
	_tail = _body.find_child("Tail", true, false)
	_legs = [_body.find_child("LegR", true, false), _body.find_child("LegL", true, false)]
	_ears = [_head.find_child("EarL", true, false), _head.find_child("EarR", true, false)]
	_ear_rest = [_ears[0].rotation, _ears[1].rotation]
	_use_vertex_colors(scene)
	set_weapon(weapon_id)
	# 그림자 위치를 잡아 주는 동그란 바닥 그림자
	var shadow := Mats.part(self, Mats.cylinder(0.3, 0.3, 0.01, 20),
			Mats.see_through(Color(0, 0, 0, 0.28)), Vector3(0, 0.01, 0))
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## 이미지→3D 도구에서 받은 모델(한 덩어리, 자체 텍스처)을 주인공으로 쓴다.
## 키를 HEIGHT 에 맞추고, 발을 바닥에, 가운데를 원점에 두고, 앞이 -Z 를 보게 돌린다.
## 모델에 걷기·서 있기 동작이 들어 있으면 그것을 틀고, 없으면 몸 전체를 살짝 흔든다.
func use_imported(packed: PackedScene, turn_deg := IMPORTED_TURN) -> void:
	for c in get_children():
		remove_child(c)
		c.free()
	_legs.clear()
	_ears.clear()
	_ear_rest.clear()
	_tail = null
	_head = null
	_gun = null
	_hand_slot = null
	imported = true
	_body = Node3D.new()
	_body.name = "Body"
	add_child(_body)
	var fit := Node3D.new()
	fit.name = "Fit"
	_body.add_child(fit)
	var scene: Node3D = packed.instantiate()
	fit.add_child(scene)
	var box := _bounds(scene, Transform3D.IDENTITY)
	var s := HEIGHT / maxf(box.size.y, 0.001)
	var basis := Basis(Vector3.UP, deg_to_rad(turn_deg))
	var anchor := Vector3(box.get_center().x, box.position.y, box.get_center().z) * s
	fit.transform = Transform3D(basis.scaled(Vector3.ONE * s), -(basis * anchor))
	# 모델에 총이 손에 붙어 있으면(Pistol) 그 자리를 총 자리로 쓰고, 원래 총은 뺀다.
	# 받은 총은 +Z 가 앞이고 게임 총은 -Z 가 앞이라 반 바퀴 돌리고, 모델을 줄인 만큼 총은 되돌려 키운다.
	var baked := scene.find_child("Pistol", true, false) as Node3D
	if baked:
		_hand_slot = Node3D.new()
		_hand_slot.name = "HandSlot"
		baked.get_parent().add_child(_hand_slot)
		_hand_slot.transform = Transform3D(baked.transform.basis.orthonormalized() * Basis(Vector3.UP, PI) / s,
				baked.transform.origin)
		baked.get_parent().remove_child(baked)
		baked.free()
	_anim = null
	for n in scene.find_children("*", "AnimationPlayer", true, false):
		_anim = n
		break
	_walk_anim = ""
	_idle_anim = ""
	_run_anim = ""
	_shoot_anim = ""
	if _anim:
		for a in _anim.get_animation_list():
			var low := String(a).to_lower()
			if _walk_anim == "" and low.contains("walk"):
				_walk_anim = a
			elif _run_anim == "" and low.contains("run"):
				_run_anim = a
			elif _idle_anim == "" and low.contains("idle"):
				_idle_anim = a
			elif _shoot_anim == "" and (low.contains("shoot") or low.contains("fire")):
				_shoot_anim = a
		if _walk_anim == "":
			_walk_anim = _run_anim
		for a in [_walk_anim, _idle_anim, _run_anim]:
			if a != "":
				_anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	set_weapon(weapon_id)
	var shadow := Mats.part(self, Mats.cylinder(0.3, 0.3, 0.01, 20),
			Mats.see_through(Color(0, 0, 0, 0.28)), Vector3(0, 0.01, 0))
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## 아직 트리에 붙지 않은 장면의 메시 전체를 감싸는 상자(장면 기준 좌표)
static func _bounds(n: Node, xf: Transform3D) -> AABB:
	var out := AABB()
	var first := true
	for c in n.get_children():
		var cx := xf
		if c is Node3D:
			cx = xf * (c as Node3D).transform
		var sub := AABB()
		var has := false
		if c is MeshInstance3D and (c as MeshInstance3D).mesh:
			sub = cx * (c as MeshInstance3D).mesh.get_aabb()
			has = true
		var deep := _bounds(c, cx)
		if deep.size != Vector3.ZERO:
			sub = deep if not has else sub.merge(deep)
			has = true
		if has:
			out = sub if first else out.merge(sub)
			first = false
	return out


## glb 의 털 색은 꼭짓점 색(선형)에 들어 있어서, 그 색을 바탕색으로 쓰는 재질로 바꾼다.
## 재질은 거칠기마다 하나씩 만들어 모든 주인공이 나눠 쓴다.
static var _vc_mats := {}


func _use_vertex_colors(n: Node) -> void:
	for c in n.get_children():
		if c is MeshInstance3D:
			var rough := 0.6
			var src = c.mesh.surface_get_material(0) if c.mesh and c.mesh.get_surface_count() > 0 else null
			if src is BaseMaterial3D:
				rough = (src as BaseMaterial3D).roughness
			var key := snappedf(rough, 0.01)
			if not _vc_mats.has(key):
				var m := StandardMaterial3D.new()
				m.vertex_color_use_as_albedo = true
				m.vertex_color_is_srgb = false
				m.roughness = rough
				m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
				_vc_mats[key] = m
			c.material_override = _vc_mats[key]
		_use_vertex_colors(c)


## 든 총 모양을 장착한 무기에 맞춘다(권총·산탄총·기관단총·저격총).
func set_weapon(id: String) -> void:
	# 총도 tools/make-mascot-model.py 가 조각한 weapons.glb 에서 무기 이름의 노드를 골라 쓴다
	weapon_id = id
	if _gun:
		_gun.queue_free()
	var all: Node3D = WEAPONS.instantiate()
	var pick: Node3D = all.find_child(id, true, false)
	if pick == null:
		pick = all.find_child("acorn_pistol", true, false)
	pick.get_parent().remove_child(pick)
	all.free()
	pick.transform = Transform3D.IDENTITY
	_gun = Node3D.new()
	_gun.add_child(pick)
	if _hand_slot:
		_hand_slot.add_child(_gun)
	else:
		_gun.position = Vector3(0.0, 0.43, -0.29)
		_body.add_child(_gun)
	_gun_base = _gun.position
	_use_vertex_colors(_gun)


func meshes() -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	_collect(_body, out)
	return out


func _collect(n: Node, out: Array[MeshInstance3D]) -> void:
	for c in n.get_children():
		if c is MeshInstance3D:
			out.append(c)
		_collect(c, out)


func _process(delta: float) -> void:
	animate(delta)


## 한 발 쏠 때 부른다. 총이 뒤로 살짝 튀고, 서 있으면 받은 모델의 쏘기 동작을 튼다
## (걷는 중에는 다리 동작을 지키려고 쏘기 동작은 틀지 않는다)
func shoot() -> void:
	_recoil = 1.0
	if imported and _anim and _shoot_anim != "" and walk < 0.2:
		_anim.speed_scale = 1.0
		_anim.play(_shoot_anim, 0.05)
		_shoot_left = minf(_anim.get_animation(_shoot_anim).length, 0.6)


func animate(delta: float) -> void:
	_t += delta
	var phase := _t * 12.0
	_recoil = move_toward(_recoil, 0.0, delta * 8.0)
	if _gun:
		_gun.position = _gun_base + Vector3(0, 0.01, 0.04) * _recoil
		_gun.rotation.x = 0.3 * _recoil
	if imported:
		_animate_imported(phase, delta)
		return
	for i in _legs.size():
		var side := 1.0 if i == 0 else -1.0
		_legs[i].rotation_degrees.x = sin(phase) * 40.0 * walk * side
	_body.position.y = absf(sin(phase)) * 0.035 * walk + sin(_t * 2.2) * 0.006 * (1.0 - walk)
	_body.rotation_degrees.z = sin(phase) * 4.0 * walk
	_tail.rotation_degrees.y = sin(_t * (12.0 if walk > 0.1 else 4.0)) * 18.0
	for i in _ears.size():
		_ears[i].rotation = _ear_rest[i] + Vector3(0, 0, deg_to_rad(sin(phase + i) * 5.0 * walk))
	_head.rotation_degrees.x = sin(_t * 2.0) * 3.0


func _animate_imported(phase: float, delta: float) -> void:
	# 받은 모델: 들어 있는 동작을 틀고, 걷기 동작이 없으면 몸을 통통 튀기며 기울인다
	if _shoot_left > 0.0:
		_shoot_left -= delta
		if walk < 0.2:
			return  # 쏘기 동작이 끝날 때까지 둔다
		_shoot_left = 0.0
	var want := ""
	if walk > 0.8 and _run_anim != "":
		want = _run_anim
	elif walk > 0.1 and _walk_anim != "":
		want = _walk_anim
	elif _idle_anim != "":
		want = _idle_anim
	if _anim:
		if want == "":
			_anim.stop()
		elif _anim.current_animation != want:
			_anim.play(want, 0.15)
		_anim.speed_scale = 0.6 + walk * 0.6 if want == _walk_anim else 1.0
	if _walk_anim == "":
		_body.position.y = absf(sin(phase)) * 0.035 * walk + sin(_t * 2.2) * 0.006 * (1.0 - walk)
		_body.rotation_degrees.z = sin(phase) * 4.0 * walk


## 총구가 몸 가운데에서 옆으로 얼마나 벗어났는지(주인공 기준 오른쪽 +, 미터). 총알을 총 끝에서 내보내려고 쓴다
func muzzle_side() -> float:
	if _gun == null or not _gun.is_inside_tree() or not is_inside_tree():
		return 0.0
	return to_local(_gun.global_position).x
