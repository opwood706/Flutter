extends Node3D
## 3D 판 탐험 화면. 마을을 짓고 강아지·적·카메라를 놓고, 총알과 시야 판정을 맡는다.
## 확인용 사진: godot --path game3d -- --shot=결과.png [--at=x,y] [--face=x,y] [--walk] [--zoom=배율]
##   [--fire] [--enemy=종류,x,y] [--no-enemies]   (x,y 는 2D 판 픽셀 좌표)

const CAM_OFFSET := Vector3(0, 8.5, 5.2)  # 비스듬히 내려다보는 쿼터뷰

var cam_offset := CAM_OFFSET
var player: Player3D
var cam: Camera3D
var enemies: Array[Enemy3D] = []
var spawn_default_enemies := true


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--no-enemies" or a.begins_with("--enemy="):
			spawn_default_enemies = false
	_environment()
	WorldBuilder.build(self, 20261222)
	Nav.build()
	player = Player3D.new()
	player.raid = self
	player.position = MapData.to3d(MapData.PLAYER_START)
	add_child(player)
	if spawn_default_enemies:
		for e in MapData.ENEMY_SPAWNS:
			spawn_enemy(e[0], MapData.to3d(e[1]))
	cam = Camera3D.new()
	cam.fov = 38.0
	add_child(cam)
	_follow(1.0)
	_maybe_shot()


func spawn_enemy(kind: String, pos: Vector3) -> Enemy3D:
	var e := Enemy3D.make(self, kind, pos)
	add_child(e)
	enemies.append(e)
	return e


func spawn_bullet(pos: Vector3, dir: Vector3, speed: float, damage: int, max_range: float,
		from_player: bool) -> Bullet3D:
	var b := Bullet3D.make(self, pos, dir, speed, damage, max_range, from_player)
	add_child(b)
	return b


func on_enemy_killed(e: Enemy3D) -> void:
	enemies.erase(e)
	player.kills += 1


func on_player_died() -> void:
	pass  # 판 결과 화면은 다음 단계에서


## 두 점 사이를 건물·상자가 막지 않는지(눈높이 0.8미터에서 본다).
func line_of_sight(a: Vector3, b: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(Vector3(a.x, 0.8, a.z), Vector3(b.x, 0.8, b.z), 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## 몸 너비 r 로 곧장 걸어가도 막히지 않는지(양옆과 가운데 세 줄로 본다).
func clear_path(a: Vector3, b: Vector3, r: float) -> bool:
	var d := Vector3(b.x - a.x, 0, b.z - a.z)
	if d.length() < 0.01:
		return true
	var side := Vector3(-d.z, 0, d.x).normalized() * r
	var space := get_world_3d().direct_space_state
	for off in [Vector3.ZERO, side, -side]:
		var q := PhysicsRayQueryParameters3D.create(Vector3(a.x, 0.25, a.z) + off,
				Vector3(b.x, 0.25, b.z) + off, 1)
		if not space.intersect_ray(q).is_empty():
			return false
	return true


## 마우스가 가리키는 땅 위 점(없으면 null).
func mouse_ground():
	if cam == null or DisplayServer.get_name() == "headless":
		return null
	var mp := get_viewport().get_mouse_position()
	var from := cam.project_ray_origin(mp)
	var dir := cam.project_ray_normal(mp)
	if absf(dir.y) < 0.001:
		return null
	var t := (0.45 - from.y) / dir.y
	return from + dir * t if t > 0 else null


func _environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.08, 0.09, 0.13)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.52, 0.72)
	env.ambient_light_energy = 0.4
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.6
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	# 해 질 녘 노을빛
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.72, 0.5)
	sun.light_energy = 0.75
	sun.rotation_degrees = Vector3(-38, -40, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 30.0
	add_child(sun)


func _process(_delta: float) -> void:
	WorldBuilder.update_cutaways(player.global_position, CAM_OFFSET.z / CAM_OFFSET.y)


func _physics_process(delta: float) -> void:
	_follow(minf(1.0, delta * 6.0))


func _follow(t: float) -> void:
	var target := player.global_position + cam_offset
	cam.global_position = cam.global_position.lerp(target, t)
	cam.look_at(cam.global_position - cam_offset + Vector3(0, 0.4, 0))


func _maybe_shot() -> void:
	var out := ""
	var fire := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			out = a.substr(7)
		elif a.begins_with("--at="):
			var p := a.substr(5).split(",")
			player.position = MapData.to3d(Vector2(float(p[0]), float(p[1])))
		elif a.begins_with("--face="):
			var f := a.substr(7).split(",")
			player.face(Vector3(float(f[0]), 0, float(f[1])))
		elif a == "--walk":
			player.model.walk = 1.0
			player.model.set_process(false)
			player.model.animate(0.13)
		elif a.begins_with("--zoom="):
			cam_offset = CAM_OFFSET * float(a.substr(7))
		elif a.begins_with("--enemy="):
			var e := a.substr(8).split(",")
			var en := spawn_enemy(e[0], MapData.to3d(Vector2(float(e[1]), float(e[2]))))
			en.set_physics_process(false)
		elif a == "--fire":
			fire = true
	if out == "":
		return
	set_physics_process(false)
	player.set_physics_process(false)
	for e in enemies:
		e.set_physics_process(false)
		var to := player.position - e.position
		e.model.rotation.y = atan2(-to.x, -to.z)
	_follow(1.0)
	WorldBuilder.update_cutaways(player.global_position, CAM_OFFSET.z / CAM_OFFSET.y)
	await get_tree().physics_frame
	if fire:
		# 총알이 날아가는 중간 모습을 찍으려고 몇 번 쏘고 조금 움직인다
		for i in 3:
			player._fire_cd = 0
			player.try_fire()
			for b in get_children():
				if b is Bullet3D:
					b.set_physics_process(false)
					b.step(0.07)
		player._muzzle.light_energy = 3.0
	for i in 6:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out)
	print("saved ", out)
	get_tree().quit()
