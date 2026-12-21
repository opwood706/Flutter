class_name Bullet3D
extends Node3D
## 총알 하나. 건물·상자에 닿거나 상대에 맞으면 사라진다. 높이는 늘 0.45미터.

const HEIGHT := 0.45
const RADIUS := 0.08

var velocity := Vector3.ZERO
var damage := 0
var from_player := true
var _life := 1.0
var raid: Node


static func make(r: Node, pos: Vector3, dir: Vector3, speed: float, dmg: int, max_range: float,
		player_side: bool) -> Bullet3D:
	var b := Bullet3D.new()
	b.raid = r
	b.position = Vector3(pos.x, HEIGHT, pos.z)
	b.velocity = Vector3(dir.x, 0, dir.z).normalized() * speed
	b.damage = dmg
	b._life = max_range / maxf(speed, 0.01)
	b.from_player = player_side
	var c := Color(1.0, 0.9, 0.4) if player_side else Color(1.0, 0.35, 0.3)
	var tracer := Mats.part(b, Mats.capsule(0.05, 0.32), Mats.glow(c, 3.0), Vector3.ZERO,
			Vector3(90, 0, 0))
	tracer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.look_at_from_position(b.position, b.position + b.velocity, Vector3.UP)
	return b


func _physics_process(delta: float) -> void:
	step(delta)


func step(delta: float) -> void:
	var prev := position
	var next := position + velocity * delta
	_life -= delta
	# 건물·상자(1번 층)
	var q := PhysicsRayQueryParameters3D.create(prev, next, 1)
	var wall := get_world_3d().direct_space_state.intersect_ray(q)
	if _life <= 0 or not wall.is_empty():
		queue_free()
		return
	if from_player:
		for e in raid.enemies:
			if e.dead:
				continue
			if _seg_hits(prev, next, e.position, e.radius + RADIUS):
				e.take_damage(damage, velocity)
				queue_free()
				return
	else:
		var p = raid.player
		if p.alive and _seg_hits(prev, next, p.position, GameData.PLAYER_RADIUS + RADIUS):
			p.take_damage(damage)
			queue_free()
			return
	position = next


## 땅 위(xz)에서 선분이 원에 닿는지.
static func _seg_hits(a: Vector3, b: Vector3, c: Vector3, r: float) -> bool:
	var a2 := Vector2(a.x, a.z)
	var b2 := Vector2(b.x, b.z)
	var c2 := Vector2(c.x, c.z)
	var ab := b2 - a2
	var t := 0.0
	if ab.length_squared() > 0.0:
		t = clampf((c2 - a2).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return (a2 + ab * t).distance_to(c2) <= r
