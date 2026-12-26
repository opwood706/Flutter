class_name EnemyModel
extends Node3D
## 적 세 종류의 모양. 기본 도형으로 만들고, 서 있는 동안 살짝 들썩인다. 앞은 -Z.

var kind := "rat"
var walk := 0.0  ## 0~1, 움직이는 정도(적이 매 프레임 넣는다)
var _t := 0.0
var _body: Node3D


static func make(k: String) -> EnemyModel:
	var e := EnemyModel.new()
	e.kind = k
	e._build()
	return e


func _build() -> void:
	_body = Node3D.new()
	add_child(_body)
	match kind:
		"rat":
			_rat()
		"magpie":
			_magpie()
		_:
			_hound()
	# 몸통 안 조각은 함께 움직이므로 재질마다 하나로 합친다(그리기 횟수 줄이기)
	WorldBuilder.merge_static(_body)
	var shadow := Mats.part(self, Mats.cylinder(0.3, 0.3, 0.01, 20),
			Mats.see_through(Color(0, 0, 0, 0.25)), Vector3(0, 0.01, 0))
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _rat() -> void:
	var fur := Color(0.5, 0.48, 0.47)
	var pink := Color(0.93, 0.62, 0.62)
	Mats.part(_body, Mats.capsule(0.16, 0.5), Mats.color(fur), Vector3(0, 0.3, 0), Vector3(90, 0, 0))
	Mats.part(_body, Mats.sphere(0.15), Mats.color(fur.lightened(0.1)), Vector3(0, 0.42, -0.25),
			Vector3.ZERO, Vector3(1, 0.9, 1.2))
	Mats.part(_body, Mats.sphere(0.03), Mats.color(pink), Vector3(0, 0.4, -0.42))
	for sx in [-1.0, 1.0]:
		Mats.part(_body, Mats.cylinder(0.08, 0.08, 0.02, 14), Mats.color(pink),
				Vector3(0.1 * sx, 0.56, -0.2), Vector3(90, 0, 0))
		Mats.part(_body, Mats.sphere(0.03), Mats.color(Color(0.9, 0.1, 0.1), 0.2),
				Vector3(0.07 * sx, 0.46, -0.36))
	# 빨간 두건
	Mats.part(_body, Mats.cylinder(0.14, 0.15, 0.06), Mats.color(Color(0.75, 0.18, 0.15)),
			Vector3(0, 0.5, -0.22), Vector3(-15, 0, 0))
	Mats.part(_body, Mats.cylinder(0.02, 0.03, 0.45), Mats.color(pink), Vector3(0, 0.22, 0.42),
			Vector3(70, 0, 0))
	# 몽둥이
	Mats.part(_body, Mats.cylinder(0.04, 0.06, 0.5), Mats.color(Color(0.45, 0.3, 0.18)),
			Vector3(0.22, 0.4, -0.15), Vector3(30, 0, -20))


func _magpie() -> void:
	var black := Color(0.08, 0.09, 0.12)
	Mats.part(_body, Mats.sphere(0.2), Mats.color(black, 0.4), Vector3(0, 0.45, 0),
			Vector3.ZERO, Vector3(0.9, 1.0, 1.2))
	Mats.part(_body, Mats.sphere(0.15), Mats.color(Color.WHITE), Vector3(0, 0.38, -0.08),
			Vector3.ZERO, Vector3(1.1, 1, 0.9))
	Mats.part(_body, Mats.sphere(0.13), Mats.color(black, 0.4), Vector3(0, 0.7, -0.12))
	Mats.part(_body, Mats.cylinder(0.0, 0.04, 0.14), Mats.color(Color(0.2, 0.2, 0.2)),
			Vector3(0, 0.68, -0.28), Vector3(-90, 0, 0))
	for sx in [-1.0, 1.0]:
		Mats.part(_body, Mats.box(0.05, 0.25, 0.3), Mats.color(Color(0.15, 0.2, 0.4), 0.3),
				Vector3(0.2 * sx, 0.45, 0.02), Vector3(0, 0, 15 * sx))
		Mats.part(_body, Mats.sphere(0.025), Mats.glow(Color(1, 0.9, 0.3), 1.0),
				Vector3(0.06 * sx, 0.74, -0.22))
	Mats.part(_body, Mats.box(0.12, 0.03, 0.4), Mats.color(black), Vector3(0, 0.35, 0.3),
			Vector3(-20, 0, 0))
	for sx in [-1.0, 1.0]:
		Mats.part(_body, Mats.cylinder(0.015, 0.015, 0.24), Mats.color(Color(0.3, 0.3, 0.3)),
				Vector3(0.07 * sx, 0.12, 0))
	# 새총
	Mats.part(_body, Mats.box(0.04, 0.2, 0.04), Mats.color(Color(0.5, 0.33, 0.2)),
			Vector3(0.22, 0.45, -0.2))


func _hound() -> void:
	var fur := Color(0.42, 0.3, 0.22)
	var s := 1.5
	Mats.part(_body, Mats.capsule(0.22 * s, 0.7 * s), Mats.color(fur), Vector3(0, 0.45 * s, 0),
			Vector3(90, 0, 0))
	Mats.part(_body, Mats.sphere(0.2 * s), Mats.color(fur.lightened(0.05)),
			Vector3(0, 0.72 * s, -0.33 * s))
	Mats.part(_body, Mats.sphere(0.11 * s), Mats.color(fur.lightened(0.2)),
			Vector3(0, 0.65 * s, -0.5 * s), Vector3.ZERO, Vector3(1, 0.8, 1.2))
	Mats.part(_body, Mats.sphere(0.04 * s), Mats.color(Color(0.05, 0.05, 0.05)),
			Vector3(0, 0.68 * s, -0.63 * s))
	# 철모와 갑옷
	Mats.part(_body, Mats.sphere(0.21 * s, 16), Mats.color(Color(0.3, 0.36, 0.28), 0.5, 0.4),
			Vector3(0, 0.82 * s, -0.31 * s), Vector3.ZERO, Vector3(1.05, 0.6, 1.05))
	Mats.part(_body, Mats.box(0.5 * s, 0.25 * s, 0.5 * s), Mats.color(Color(0.3, 0.36, 0.28), 0.5, 0.4),
			Vector3(0, 0.62 * s, 0))
	for sx in [-1.0, 1.0]:
		Mats.part(_body, Mats.prism(0.1 * s, 0.14 * s, 0.04 * s), Mats.color(fur.darkened(0.3)),
				Vector3(0.14 * s * sx, 0.9 * s, -0.25 * s))
		Mats.part(_body, Mats.sphere(0.03 * s), Mats.glow(Color(1, 0.3, 0.2), 1.5),
				Vector3(0.08 * s * sx, 0.76 * s, -0.48 * s))
	for p in [Vector3(-0.15, 0, -0.25), Vector3(0.15, 0, -0.25), Vector3(-0.15, 0, 0.25),
			Vector3(0.15, 0, 0.25)]:
		Mats.part(_body, Mats.capsule(0.07 * s, 0.4 * s), Mats.color(fur.darkened(0.15)),
				p * s + Vector3(0, 0.18 * s, 0))


## 깜빡임 효과를 줄 모양들(바닥 그림자는 뺀다).
func meshes() -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	_collect(_body, out)
	return out


func _collect(n: Node, out: Array[MeshInstance3D]) -> void:
	for c in n.get_children():
		if c is MeshInstance3D:
			out.append(c)
		_collect(c, out)


## 물 때 앞으로 살짝 튀어나간다.
func lunge() -> void:
	var tw := create_tween()
	tw.tween_property(_body, "position:z", -0.18, 0.08)
	tw.tween_property(_body, "position:z", 0.0, 0.15)


func _process(delta: float) -> void:
	_t += delta
	# 서 있을 땐 숨쉬듯 살짝, 걸을 땐 통통 튀며 좌우로 뒤뚱
	var step := _t * (14.0 if kind == "rat" else 10.0)
	var idle := absf(sin(_t * 3.0 + position.x)) * 0.03
	_body.position.y = lerpf(idle, absf(sin(step)) * 0.07, walk)
	_body.rotation.z = sin(step) * 0.12 * walk
