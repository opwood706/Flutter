class_name DogModel
extends Node3D
## 주인공 마스코트(남색 여우). 사용자가 보내 준 캐릭터 시트(2026-12-28)를 따라 기본 도형으로 만든다.
## 두 발로 서서 두 손으로 총을 든다. 큰 머리, 파란 눈, 흰 볼과 가슴, 가슴의 파란 D,
## 하늘색 귀 안쪽과 앞머리, 파란 줄무늬에 끝이 흰 큰 꼬리, 올리브색 가방. 앞은 -Z 방향.
## (클래스 이름은 다른 파일과 맞추려고 DogModel 그대로 둔다)

const NAVY := Color(0.12, 0.17, 0.37)
const NAVY_DARK := Color(0.06, 0.08, 0.18)
const SKY := Color(0.33, 0.6, 1.0)
const BLUE := Color(0.13, 0.36, 0.86)
const WHITE := Color(0.95, 0.96, 0.98)
const PACK := Color(0.42, 0.42, 0.27)
const GUN := Color(0.12, 0.12, 0.13)
const GUN_GRIP := Color(0.36, 0.22, 0.14)
const EYE := Color(0.16, 0.45, 0.95)

var walk := 0.0  ## 0~1, 걷는 정도
var weapon_id := "acorn_pistol"
var _t := 0.0
var _legs: Array[Node3D] = []
var _ears: Array[Node3D] = []
var _tail: Node3D
var _body: Node3D
var _head: Node3D
var _gun: Node3D


func _init() -> void:
	_build()


func _build() -> void:
	_body = Node3D.new()
	add_child(_body)
	_build_legs()
	_build_torso()
	_build_tail()
	_build_head()
	_build_arms()
	set_weapon(weapon_id)
	# 그림자 위치를 잡아 주는 동그란 바닥 그림자
	var shadow := Mats.part(self, Mats.cylinder(0.3, 0.3, 0.01, 20),
			Mats.see_through(Color(0, 0, 0, 0.28)), Vector3(0, 0.01, 0))
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_legs() -> void:
	for sx in [-1.0, 1.0]:
		var hip := Node3D.new()
		hip.position = Vector3(0.085 * sx, 0.24, 0.0)
		_body.add_child(hip)
		Mats.part(hip, Mats.capsule(0.065, 0.24), Mats.color(NAVY), Vector3(0, -0.11, 0))
		# 흰 발
		Mats.part(hip, Mats.sphere(0.075), Mats.color(WHITE), Vector3(0, -0.21, -0.03),
				Vector3.ZERO, Vector3(1.0, 0.6, 1.35))
		_legs.append(hip)


func _build_torso() -> void:
	# 남색 몸통(아래가 조금 통통한 달걀)
	Mats.part(_body, Mats.sphere(0.17, 20), Mats.color(NAVY), Vector3(0, 0.39, 0),
			Vector3.ZERO, Vector3(1.0, 1.15, 0.9))
	# 흰 가슴과 배
	Mats.part(_body, Mats.sphere(0.13, 18), Mats.color(WHITE), Vector3(0, 0.37, -0.075),
			Vector3.ZERO, Vector3(0.95, 1.25, 0.6))
	# 가슴의 파란 D(세로 막대 + 반원 조각들)
	var d := Node3D.new()
	d.position = Vector3(0, 0.38, -0.155)
	_body.add_child(d)
	var blue := Mats.color(BLUE, 0.5)
	Mats.part(d, Mats.box(0.022, 0.1, 0.02), blue, Vector3(-0.03, 0, 0))
	for k in 7:
		var a := -PI / 2 + PI * k / 6.0
		Mats.part(d, Mats.box(0.022, 0.03, 0.02), blue,
				Vector3(-0.03 + cos(a) * 0.05, sin(a) * 0.05, 0), Vector3(0, 0, rad_to_deg(a)))
	# 올리브색 가방(등)과 주머니, 어깨끈
	var pack := Mats.color(PACK)
	var pack_dark := Mats.color(PACK.darkened(0.25))
	Mats.part(_body, Mats.box(0.26, 0.24, 0.14), pack, Vector3(0, 0.42, 0.17))
	Mats.part(_body, Mats.box(0.27, 0.07, 0.15), pack_dark, Vector3(0, 0.55, 0.17))
	Mats.part(_body, Mats.box(0.17, 0.1, 0.05), pack_dark, Vector3(0, 0.37, 0.255))
	for sx in [-1.0, 1.0]:
		Mats.part(_body, Mats.box(0.05, 0.12, 0.1), pack_dark, Vector3(0.15 * sx, 0.4, 0.17))
		Mats.part(_body, Mats.box(0.035, 0.26, 0.03), pack_dark, Vector3(0.09 * sx, 0.44, -0.12),
				Vector3(-8, 0, 0))


func _build_tail() -> void:
	# 크고 푹신한 꼬리: 엉덩이에서 뒤로 나와 위로 말려 올라간다. 하늘색 띠 두 줄, 끝은 흰색
	_tail = Node3D.new()
	_tail.position = Vector3(0, 0.22, 0.12)
	_body.add_child(_tail)
	var navy := Mats.color(NAVY)
	var pts := [Vector3(0, 0.0, 0.08), Vector3(0, 0.06, 0.22), Vector3(0, 0.2, 0.31), Vector3(0, 0.35, 0.31)]
	var sizes := [0.085, 0.125, 0.13, 0.11]
	for i in 3:
		Mats.part(_tail, Mats.sphere(sizes[i], 14), navy, pts[i])
	# 하늘색 띠: 꼬리 마디 사이를 감싸는 짧은 원통
	for i in [1, 2]:
		var dir: Vector3 = (pts[i + 1] - pts[i - 1]).normalized()
		var band := Mats.part(_tail, Mats.cylinder(sizes[i] * 1.01, sizes[i] * 1.01, 0.035, 16),
				Mats.color(SKY), (pts[i] + pts[i + 1]) * 0.5 if i == 2 else pts[i])
		band.basis = _basis_along(dir)
	# 흰 끝(위를 향함)
	Mats.part(_tail, Mats.sphere(0.1, 14), Mats.color(WHITE), pts[3], Vector3.ZERO, Vector3(0.9, 1.15, 0.9))


## y 축을 dir 쪽으로 돌린 회전(원통·캡슐을 두 점 사이에 놓을 때 쓴다).
static func _basis_along(dir: Vector3) -> Basis:
	var y := dir.normalized()
	var x := y.cross(Vector3.FORWARD)
	if x.length() < 0.01:
		x = y.cross(Vector3.RIGHT)
	x = x.normalized()
	var z := x.cross(y).normalized()
	return Basis(x, y, z)


## a 에서 b 까지 이어지는 팔다리 하나.
static func _limb(parent: Node3D, a: Vector3, b: Vector3, r: float, mat: Material) -> MeshInstance3D:
	var mi := Mats.part(parent, Mats.capsule(r, a.distance_to(b) + r * 2.0), mat, (a + b) * 0.5)
	mi.basis = _basis_along(b - a)
	return mi


func _build_head() -> void:
	_head = Node3D.new()
	_head.position = Vector3(0, 0.74, -0.01)
	_body.add_child(_head)
	var navy := Mats.color(NAVY)
	var white := Mats.color(WHITE)
	# 큰 머리(몸보다 크게, 귀여운 비율)
	Mats.part(_head, Mats.sphere(0.23, 24), navy, Vector3.ZERO, Vector3.ZERO, Vector3(1.08, 0.95, 1.0))
	# 흰 볼털(양옆으로 삐죽)과 주둥이
	for sx in [-1.0, 1.0]:
		Mats.part(_head, Mats.sphere(0.11, 14), white, Vector3(0.14 * sx, -0.09, -0.08),
				Vector3.ZERO, Vector3(1.2, 0.8, 0.9))
		Mats.part(_head, Mats.prism(0.08, 0.1, 0.05), white, Vector3(0.25 * sx, -0.08, -0.04),
				Vector3(0, 0, -100.0 * sx))
	Mats.part(_head, Mats.sphere(0.11, 16), white, Vector3(0, -0.1, -0.15), Vector3.ZERO,
			Vector3(1.15, 0.75, 0.9))
	# 작은 검은 코와 웃는 입
	Mats.part(_head, Mats.sphere(0.028), Mats.color(Color(0.05, 0.05, 0.07), 0.3),
			Vector3(0, -0.07, -0.245), Vector3.ZERO, Vector3(1.3, 0.9, 1.0))
	for sx in [-1.0, 1.0]:
		Mats.part(_head, Mats.box(0.035, 0.008, 0.01), Mats.color(NAVY_DARK),
				Vector3(0.017 * sx, -0.115, -0.243), Vector3(0, 0, 25.0 * sx))
	# 큰 파란 눈: 흰자 → 파란 눈동자 → 검은 동공 → 반짝이
	for sx in [-1.0, 1.0]:
		var e := Vector3(0.085 * sx, 0.0, -0.19)
		Mats.part(_head, Mats.sphere(0.062, 16), white, e, Vector3.ZERO, Vector3(0.85, 1.05, 0.5))
		Mats.part(_head, Mats.sphere(0.05, 16), Mats.color(EYE, 0.25), e + Vector3(0, -0.005, -0.02),
				Vector3.ZERO, Vector3(0.85, 1.0, 0.5))
		Mats.part(_head, Mats.sphere(0.025, 12), Mats.color(Color(0.03, 0.04, 0.1), 0.2),
				e + Vector3(0, -0.005, -0.035), Vector3.ZERO, Vector3(0.9, 1.0, 0.5))
		Mats.part(_head, Mats.sphere(0.013), Mats.glow(Color.WHITE, 1.4),
				e + Vector3(0.016 * sx, 0.02, -0.045))
		# 흰 눈썹
		Mats.part(_head, Mats.box(0.06, 0.014, 0.02), white, e + Vector3(0.005 * sx, 0.085, 0.005),
				Vector3(0, 0, 8.0 * sx))
	# 앞머리 털과 하늘색 브리지
	Mats.part(_head, Mats.prism(0.16, 0.12, 0.1), navy, Vector3(0.02, 0.2, -0.1), Vector3(-30, 0, 15))
	Mats.part(_head, Mats.prism(0.05, 0.1, 0.03), Mats.color(SKY), Vector3(0.06, 0.2, -0.155),
			Vector3(-30, 0, 15))
	# 큰 세모 귀: 남색 바깥, 하늘색 안쪽, 아래쪽 흰 털
	for sx in [-1.0, 1.0]:
		var ear := Node3D.new()
		ear.position = Vector3(0.14 * sx, 0.15, 0.0)
		ear.rotation_degrees = Vector3(0, 0, -22.0 * sx)
		_head.add_child(ear)
		# 뾰족한 원뿔을 앞뒤로 눌러 두툼한 세모 귀로
		Mats.part(ear, Mats.cylinder(0.0, 0.1, 0.32, 10), navy, Vector3(0, 0.15, 0),
				Vector3.ZERO, Vector3(1.0, 1.0, 0.55))
		Mats.part(ear, Mats.cylinder(0.0, 0.065, 0.22, 10), Mats.color(SKY), Vector3(0, 0.12, -0.03),
				Vector3.ZERO, Vector3(1.0, 1.0, 0.35))
		Mats.part(ear, Mats.sphere(0.04, 10), white, Vector3(0.01 * sx, 0.04, -0.04),
				Vector3.ZERO, Vector3(1.0, 1.3, 0.5))
		_ears.append(ear)


func _build_arms() -> void:
	# 두 팔을 앞으로 모아 가슴 앞에서 총을 든다(흰 손)
	for sx in [-1.0, 1.0]:
		var shoulder := Vector3(0.15 * sx, 0.52, -0.03)
		var hand := Vector3(0.045 * sx, 0.42, -0.25)
		_limb(_body, shoulder, hand + (shoulder - hand).normalized() * 0.04, 0.048, Mats.color(NAVY))
		Mats.part(_body, Mats.sphere(0.05), Mats.color(WHITE), hand)


## 든 총 모양을 장착한 무기에 맞춘다(권총·산탄총·기관단총·저격총).
func set_weapon(id: String) -> void:
	weapon_id = id
	if _gun:
		_gun.queue_free()
	_gun = Node3D.new()
	_gun.position = Vector3(0.0, 0.44, -0.27)
	_body.add_child(_gun)
	var black := Mats.color(GUN, 0.4, 0.5)
	var grip := Mats.color(GUN_GRIP)
	match id:
		"bee_smg":
			# 기관단총: 긴 몸통, 아래로 꽂힌 탄창, 앞 손잡이
			Mats.part(_gun, Mats.box(0.07, 0.08, 0.34), black, Vector3(0, 0.02, -0.06))
			Mats.part(_gun, Mats.cylinder(0.022, 0.022, 0.1), black, Vector3(0, 0.03, -0.27), Vector3(90, 0, 0))
			Mats.part(_gun, Mats.box(0.04, 0.16, 0.05), black, Vector3(0, -0.08, -0.08), Vector3(-10, 0, 0))
			Mats.part(_gun, Mats.box(0.045, 0.09, 0.05), black, Vector3(0, -0.04, 0.06))
			Mats.part(_gun, Mats.box(0.02, 0.03, 0.04), black, Vector3(0, 0.08, -0.15))
		"pinecone_shotgun":
			# 산탄총: 굵은 쌍열 총열과 나무 개머리
			for sx in [-1.0, 1.0]:
				Mats.part(_gun, Mats.cylinder(0.026, 0.026, 0.36), black, Vector3(0.026 * sx, 0.03, -0.12),
						Vector3(90, 0, 0))
			Mats.part(_gun, Mats.box(0.08, 0.08, 0.16), grip, Vector3(0, 0.0, 0.1))
		"needle_rifle":
			# 저격총: 아주 긴 총열과 조준경
			Mats.part(_gun, Mats.box(0.06, 0.07, 0.3), grip, Vector3(0, 0.0, 0.05))
			Mats.part(_gun, Mats.cylinder(0.018, 0.018, 0.42), black, Vector3(0, 0.02, -0.3), Vector3(90, 0, 0))
			Mats.part(_gun, Mats.cylinder(0.025, 0.025, 0.14), black, Vector3(0, 0.08, -0.02), Vector3(90, 0, 0))
		_:
			# 권총: 검은 슬라이드와 갈색 손잡이
			Mats.part(_gun, Mats.box(0.055, 0.06, 0.2), black, Vector3(0, 0.03, -0.06))
			Mats.part(_gun, Mats.box(0.05, 0.11, 0.06), grip, Vector3(0, -0.04, 0.02), Vector3(-12, 0, 0))
	WorldBuilder.merge_static(_gun)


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


func animate(delta: float) -> void:
	_t += delta
	var phase := _t * 12.0
	for i in _legs.size():
		var side := 1.0 if i == 0 else -1.0
		_legs[i].rotation_degrees.x = sin(phase) * 40.0 * walk * side
	_body.position.y = absf(sin(phase)) * 0.035 * walk + sin(_t * 2.2) * 0.006 * (1.0 - walk)
	_body.rotation_degrees.z = sin(phase) * 4.0 * walk
	_tail.rotation_degrees.y = sin(_t * (12.0 if walk > 0.1 else 4.0)) * 18.0
	for i in _ears.size():
		var sx := -1.0 if i == 0 else 1.0
		_ears[i].rotation_degrees.z = -22.0 * sx + sin(phase + i) * 5.0 * walk
	_head.rotation_degrees.x = sin(_t * 2.0) * 3.0
