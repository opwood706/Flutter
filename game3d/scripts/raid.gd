extends Node3D
## 3D 판 탐험 화면. 마을을 짓고 강아지와 카메라를 놓는다.
## 확인용 사진: godot --path game3d -- --shot=결과.png [--at=x,y] [--face=x,y] [--walk]

const CAM_OFFSET := Vector3(0, 8.5, 5.2)  # 비스듬히 내려다보는 쿼터뷰

var cam_offset := CAM_OFFSET

var player: Player3D
var cam: Camera3D


func _ready() -> void:
	_environment()
	WorldBuilder.build(self, 20261222)
	for e in MapData.ENEMY_SPAWNS:
		var m := EnemyModel.make(e[0])
		m.position = MapData.to3d(e[1])
		m.rotation.y = randf() * TAU
		add_child(m)
	player = Player3D.new()
	player.position = MapData.to3d(MapData.PLAYER_START)
	add_child(player)
	cam = Camera3D.new()
	cam.fov = 38.0
	add_child(cam)
	_follow(1.0)
	_maybe_shot()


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


func _physics_process(delta: float) -> void:
	_follow(minf(1.0, delta * 6.0))


func _process(_delta: float) -> void:
	WorldBuilder.update_cutaways(player.global_position, CAM_OFFSET.z / CAM_OFFSET.y)


func _follow(t: float) -> void:
	var target := player.global_position + cam_offset
	cam.global_position = cam.global_position.lerp(target, t)
	cam.look_at(cam.global_position - cam_offset + Vector3(0, 0.4, 0))


func _maybe_shot() -> void:
	var out := ""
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
	if out == "":
		return
	set_physics_process(false)
	player.set_physics_process(false)
	_follow(1.0)
	WorldBuilder.update_cutaways(player.global_position, CAM_OFFSET.z / CAM_OFFSET.y)
	for i in 8:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out)
	print("saved ", out)
	get_tree().quit()
