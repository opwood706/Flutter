class_name DogModel
extends Node3D
## 주인공 강아지. 사용자가 보내 준 참고 그림의 털색(황갈색 + 검정 안장)과 비율(큰 귀, 큰 눈)만 따르고
## 기본 도형으로 새로 만든다. 앞은 -Z 방향.

const TAN := Color(0.86, 0.6, 0.33)
const TAN_LIGHT := Color(0.97, 0.83, 0.62)
const BLACK := Color(0.13, 0.11, 0.1)
const PINK := Color(0.95, 0.6, 0.62)
const PACK := Color(0.33, 0.45, 0.3)
const WOOD := Color(0.5, 0.32, 0.17)

var walk := 0.0  ## 0~1, 걷는 정도
var _t := 0.0
var _legs: Array[Node3D] = []
var _ears: Array[Node3D] = []
var _tail: Node3D
var _body: Node3D
var _head: Node3D


func _init() -> void:
	_build()


func _build() -> void:
	_body = Node3D.new()
	_body.position.y = 0.42
	add_child(_body)
	# 몸통: 앞뒤로 긴 캡슐, 등은 검정 안장
	Mats.part(_body, Mats.capsule(0.2, 0.62), Mats.color(TAN), Vector3.ZERO, Vector3(90, 0, 0))
	Mats.part(_body, Mats.capsule(0.185, 0.5), Mats.color(BLACK), Vector3(0, 0.05, 0.03),
			Vector3(90, 0, 0), Vector3(1.04, 1.0, 0.9))
	Mats.part(_body, Mats.sphere(0.15), Mats.color(TAN_LIGHT), Vector3(0, -0.04, -0.2),
			Vector3.ZERO, Vector3(1.0, 1.0, 0.8))
	# 가방(탐험대 느낌)
	Mats.part(_body, Mats.box(0.3, 0.2, 0.26), Mats.color(PACK), Vector3(0, 0.22, 0.05))
	Mats.part(_body, Mats.box(0.32, 0.05, 0.1), Mats.color(PACK.darkened(0.3)), Vector3(0, 0.33, 0.05))
	# 다리 네 개
	for p in [Vector3(-0.11, -0.12, -0.17), Vector3(0.11, -0.12, -0.17),
			Vector3(-0.11, -0.12, 0.18), Vector3(0.11, -0.12, 0.18)]:
		var hip := Node3D.new()
		hip.position = p
		_body.add_child(hip)
		Mats.part(hip, Mats.capsule(0.055, 0.28), Mats.color(TAN), Vector3(0, -0.12, 0))
		Mats.part(hip, Mats.sphere(0.06), Mats.color(TAN_LIGHT), Vector3(0, -0.25, -0.02),
				Vector3.ZERO, Vector3(1, 0.7, 1.2))
		_legs.append(hip)
	# 꼬리: 위로 말린 검정 꼬리
	_tail = Node3D.new()
	_tail.position = Vector3(0, 0.08, 0.3)
	_body.add_child(_tail)
	Mats.part(_tail, Mats.capsule(0.045, 0.3), Mats.color(BLACK), Vector3(0, 0.12, 0.04),
			Vector3(-25, 0, 0))
	Mats.part(_tail, Mats.sphere(0.05), Mats.color(TAN), Vector3(0, 0.26, 0.1))
	# 머리: 몸에 비해 크게(귀여운 비율)
	_head = Node3D.new()
	_head.position = Vector3(0, 0.28, -0.3)
	_body.add_child(_head)
	Mats.part(_head, Mats.sphere(0.24, 24), Mats.color(TAN), Vector3.ZERO, Vector3.ZERO,
			Vector3(1.0, 0.92, 0.95))
	# 이마 위 검정 무늬
	Mats.part(_head, Mats.sphere(0.2, 20), Mats.color(BLACK), Vector3(0, 0.08, 0.05),
			Vector3.ZERO, Vector3(1.05, 0.75, 0.95))
	# 주둥이와 코
	Mats.part(_head, Mats.sphere(0.11, 16), Mats.color(TAN_LIGHT), Vector3(0, -0.07, -0.19),
			Vector3.ZERO, Vector3(1.1, 0.8, 1.0))
	Mats.part(_head, Mats.sphere(0.045), Mats.color(BLACK, 0.3), Vector3(0, -0.03, -0.29))
	# 눈: 크고 반짝이게
	for sx in [-1.0, 1.0]:
		Mats.part(_head, Mats.sphere(0.06), Mats.color(Color(0.06, 0.05, 0.05), 0.15),
				Vector3(0.1 * sx, 0.02, -0.19))
		Mats.part(_head, Mats.sphere(0.02), Mats.glow(Color.WHITE, 1.2),
				Vector3(0.1 * sx + 0.02, 0.05, -0.245))
		# 볼 위 황갈색 눈썹 점
		Mats.part(_head, Mats.sphere(0.03), Mats.color(TAN_LIGHT),
				Vector3(0.09 * sx, 0.1, -0.17))
	# 큰 귀: 바깥은 검정, 안쪽은 분홍
	for sx in [-1.0, 1.0]:
		var ear := Node3D.new()
		ear.position = Vector3(0.15 * sx, 0.17, 0.0)
		ear.rotation_degrees = Vector3(0, 0, -28.0 * sx)
		_head.add_child(ear)
		Mats.part(ear, Mats.prism(0.24, 0.34, 0.05), Mats.color(BLACK), Vector3(0, 0.15, 0))
		Mats.part(ear, Mats.prism(0.15, 0.24, 0.02), Mats.color(PINK), Vector3(0, 0.12, -0.03))
		_ears.append(ear)
	# 도토리 권총(오른쪽 앞)
	var gun := Node3D.new()
	gun.position = Vector3(0.2, 0.0, -0.3)
	_body.add_child(gun)
	Mats.part(gun, Mats.box(0.07, 0.08, 0.32), Mats.color(WOOD, 0.6), Vector3(0, 0, -0.05))
	Mats.part(gun, Mats.cylinder(0.03, 0.03, 0.14), Mats.color(Color(0.25, 0.25, 0.27), 0.4, 0.6),
			Vector3(0, 0.02, -0.25), Vector3(90, 0, 0))
	Mats.part(gun, Mats.sphere(0.06), Mats.color(Color(0.62, 0.42, 0.2)), Vector3(0, 0.07, 0.02))
	# 그림자 위치를 잡아 주는 동그란 바닥 그림자
	var shadow := Mats.part(self, Mats.cylinder(0.32, 0.32, 0.01, 20),
			Mats.see_through(Color(0, 0, 0, 0.28)), Vector3(0, 0.01, 0))
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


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
		var side := 1.0 if i in [0, 3] else -1.0
		_legs[i].rotation_degrees.x = sin(phase) * 35.0 * walk * side
	_body.position.y = 0.42 + abs(sin(phase)) * 0.04 * walk
	_tail.rotation_degrees.z = sin(_t * (14.0 if walk > 0.1 else 6.0)) * 25.0
	for i in _ears.size():
		var sx := -1.0 if i == 0 else 1.0
		_ears[i].rotation_degrees.z = -28.0 * sx + sin(phase + i) * 6.0 * walk
	_head.rotation_degrees.x = sin(_t * 2.0) * 3.0
