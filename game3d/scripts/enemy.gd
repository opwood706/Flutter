class_name Enemy3D
extends CharacterBody3D
## 적 하나. Flutter 판 enemy.dart 와 같은 순서로 움직인다:
## 보이면 쫓거나(근접) 거리를 두고 쏜다(원거리), 놓치면 마지막 본 곳을 찾아가고, 아니면 집 근처를 어슬렁댄다.

var kind := "rat"
var data: Dictionary
var hp := 1
var radius := 0.3
var home := Vector3.ZERO
var dead := false
var raid: Node
var model: EnemyModel

var _rng := RandomNumberGenerator.new()
var _wander_to := Vector3.ZERO
var _wander_wait := 0.0
var _wander_time := 0.0
var _attack_cd := 0.0
var _alert := 0.0
var _spot_flash := 0.0
var _hit_flash := 0.0
var _last_seen = null  # Vector3 또는 null
var _path := PackedVector3Array()
var _path_goal := Vector3.INF
var _repath_in := 0.0
var _strafe := 1.0
var _knock := Vector3.ZERO
var _mark: Label3D
var _flash_mat: StandardMaterial3D


static func make(r: Node, k: String, pos: Vector3) -> Enemy3D:
	var e := Enemy3D.new()
	e.raid = r
	e.kind = k if GameData.ENEMIES.has(k) else "rat"
	e.data = GameData.ENEMIES[e.kind]
	e.hp = e.data["hp"]
	e.radius = e.data["radius"]
	e.position = pos
	e.home = pos
	e._wander_to = pos
	return e


func _ready() -> void:
	_rng.randomize()
	_strafe = 1.0 if _rng.randf() < 0.5 else -1.0
	_wander_wait = _rng.randf() * 2.0
	collision_layer = 4
	collision_mask = 1 | 2 | 4
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = radius
	cap.height = maxf(0.8, radius * 2.0)
	shape.shape = cap
	shape.position.y = cap.height / 2.0
	add_child(shape)
	model = EnemyModel.make(kind)
	model.rotation.y = _rng.randf() * TAU
	add_child(model)
	_mark = Label3D.new()
	_mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_mark.font_size = 96
	_mark.pixel_size = 0.006
	_mark.outline_size = 18
	_mark.modulate = Color(1, 0.85, 0.2)
	_mark.position.y = 1.2 if kind != "hound" else 1.8
	_mark.no_depth_test = true
	add_child(_mark)
	_flash_mat = Mats.glow(Color.WHITE, 1.0)


func _physics_process(delta: float) -> void:
	think(delta)


func think(delta: float) -> void:
	if dead:
		return
	_attack_cd = maxf(_attack_cd - delta, 0)
	var was_hunting := _alert > 0 or _last_seen != null
	_alert = maxf(_alert - delta, 0)
	_spot_flash = maxf(_spot_flash - delta, 0)
	_repath_in -= delta
	_set_flash(_hit_flash > 0)
	_hit_flash = maxf(_hit_flash - delta, 0)

	var p = raid.player
	var can_see := false
	var to_target := Vector3.ZERO
	var dist := INF
	if p.alive:
		to_target = p.position - position
		to_target.y = 0
		dist = to_target.length()
		if dist <= float(data["sight"]) * raid.sight_scale and raid.line_of_sight(position, p.position):
			can_see = true
			if not was_hunting:
				_spot_flash = 0.8
			_alert = 3.0
			_last_seen = p.position
	else:
		_alert = 0
		_last_seen = null

	var want := Vector3.ZERO
	if _alert > 0 and dist < INF:
		want = _act_ranged(to_target, dist, can_see) if data["attack"] == "ranged" \
				else _act_melee(to_target, dist, can_see)
	elif _last_seen != null:
		want = _search()
	else:
		want = _wander(delta)

	velocity = want + _knock
	_knock *= maxf(0.0, 1.0 - delta * 12.0)
	if _knock.length() < 0.05:
		_knock = Vector3.ZERO
	move_and_slide()
	position.y = 0
	model.walk = move_toward(model.walk, clampf(want.length() / maxf(float(data["speed"]), 0.01), 0.0, 1.0), 0.1)
	if want.length() > 0.05:
		model.rotation.y = atan2(-want.x, -want.z)
	if can_see and dist > 0:
		model.rotation.y = atan2(-to_target.x, -to_target.z)
	_mark.text = "!" if _spot_flash > 0 else ("?" if _alert <= 0 and _last_seen != null else "")


func _move_toward(goal: Vector3, speed: float) -> Vector3:
	var flat_goal := Vector3(goal.x, 0, goal.z)
	if raid.clear_path(position, flat_goal, radius):
		_path = PackedVector3Array()
		_path_goal = Vector3.INF
		var to := flat_goal - position
		to.y = 0
		return Vector3.ZERO if to.length() < 0.05 else to.normalized() * speed
	var moved := _path_goal == Vector3.INF or _path_goal.distance_to(flat_goal) > 0.8
	if moved or _repath_in <= 0:
		_path = Nav.find_path(position, flat_goal)
		_path_goal = flat_goal
		_repath_in = 0.5 + _rng.randf() * 0.3
	while not _path.is_empty() and Vector2(position.x - _path[0].x, position.z - _path[0].z).length() < 0.15:
		_path.remove_at(0)
	if _path.is_empty():
		return Vector3.ZERO
	var d := _path[0] - position
	d.y = 0
	return d.normalized() * speed


func _search() -> Vector3:
	var goal: Vector3 = _last_seen
	if Vector2(position.x - goal.x, position.z - goal.z).length() < 0.25:
		_last_seen = null
		_path = PackedVector3Array()
		_wander_wait = 1.0 + _rng.randf()
		return Vector3.ZERO
	return _move_toward(goal, data["speed"] * 0.8)


func _act_melee(to_target: Vector3, dist: float, can_see: bool) -> Vector3:
	var touch: float = radius + GameData.PLAYER_RADIUS + data["reach"]
	if dist > touch or not can_see:
		return _move_toward(raid.player.position, data["speed"])
	if _attack_cd <= 0:
		_attack_cd = data["attack_interval"]
		raid.player.take_damage(data["damage"])
		model.lunge()
	return Vector3.ZERO


func _act_ranged(to_target: Vector3, dist: float, can_see: bool) -> Vector3:
	var dir := to_target.normalized() if dist > 0 else Vector3(1, 0, 0)
	var keep: float = data["keep_distance"]
	var v := Vector3.ZERO
	if not can_see:
		v = _move_toward(raid.player.position, data["speed"])
	elif dist > keep + 0.6:
		v = dir * data["speed"]
	elif dist < keep - 0.6:
		v = -dir * data["speed"]
	else:
		v = Vector3(dir.z, 0, -dir.x) * data["speed"] * 0.5 * _strafe
	if can_see and _attack_cd <= 0:
		_attack_cd = data["attack_interval"]
		Sounds.play(Sounds.ENEMY_SHOOT, 0.35)
		raid.spawn_bullet(position + dir * (radius + 0.1), dir, data["bullet_speed"], data["damage"],
				data["sight"] + 1.0, false)
	return v


func _wander(delta: float) -> Vector3:
	if _wander_wait > 0:
		_wander_wait -= delta
		return Vector3.ZERO
	_wander_time += delta
	var far := position.distance_to(home) > 2.5
	if far and _wander_to.distance_to(home) > 0.01:
		_wander_to = home
		_path = PackedVector3Array()
	var to := _wander_to - position
	to.y = 0
	if to.length() < 0.1 or (_wander_time > 4.0 and not far):
		_wander_wait = 1.0 + _rng.randf() * 2.0
		_wander_time = 0
		var a := _rng.randf() * TAU
		var d := 0.3 + _rng.randf() * 1.2
		_wander_to = home + Vector3(cos(a) * d, 0, sin(a) * d)
		return Vector3.ZERO
	return _move_toward(_wander_to, data["speed"] * 0.4)


func take_damage(amount: int, from := Vector3.ZERO) -> void:
	if dead:
		return
	hp -= amount
	_hit_flash = 0.1
	if amount > 0:
		raid.show_damage(position, amount)
	if amount > 0:
		Sounds.play(Sounds.HIT, 0.45)
	if _alert <= 0 and _last_seen == null:
		_spot_flash = 0.8
	if from.length() > 0:
		_knock = Vector3(from.x, 0, from.z).normalized() * GameData.ENEMY_KNOCKBACK
	_alert = 4.0
	if raid.player.alive:
		_last_seen = raid.player.position
	if hp <= 0:
		dead = true
		Sounds.play(Sounds.ENEMY_DOWN, 0.6)
		_mark.text = ""
		_set_flash(false)
		collision_layer = 0
		collision_mask = 0
		raid.on_enemy_killed(self)
		var tw := create_tween()
		tw.tween_property(model, "rotation:z", PI / 2, 0.25)
		tw.tween_interval(0.8)
		tw.tween_property(model, "position:y", -0.6, 0.6)
		tw.tween_callback(queue_free)


func _set_flash(on: bool) -> void:
	for mi in model.meshes():
		mi.material_overlay = _flash_mat if on else null
