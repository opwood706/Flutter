extends SceneTree
## 주인공 마스코트를 네 방향(앞·왼쪽·오른쪽·뒤)으로 찍어 캐릭터 시트처럼 한 장에 모은다.
## 쓰는 법: godot --path game3d --resolution 1344x756 -s tools/mascot-sheet.gd -- --shot=파일.png [--weapon=bee_smg]
## --close 를 붙이면 앞모습 얼굴을 가까이 찍는다.

func _initialize() -> void:
	await process_frame
	var shot := "mascot-sheet.png"
	var weapon := "acorn_pistol"
	var close := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			shot = a.substr(7)
		elif a.begins_with("--weapon="):
			weapon = a.substr(9)
		elif a == "--close":
			close = true
	var world := Node3D.new()
	root.add_child(world)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.9, 0.9, 0.92)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 1, 1)
	env.ambient_light_energy = 0.55
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -30, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	world.add_child(sun)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(10, 4)
	floor_mi.mesh = pm
	floor_mi.material_override = Mats.color(Color(0.88, 0.88, 0.9))
	world.add_child(floor_mi)
	# 앞(0) · 왼쪽 옆(90) · 오른쪽 옆(-90) · 뒤(180). 앞이 -Z 라서 카메라 쪽(+Z)을 보게 180 을 더한다
	var turns := [180.0, 270.0, 90.0, 0.0]
	for i in turns.size():
		var m := DogModel.new()
		m.set_weapon(weapon)
		m.position = Vector3(-1.95 + i * 1.3, 0, 0)
		m.rotation_degrees.y = turns[i]
		world.add_child(m)
	var cam := Camera3D.new()
	cam.fov = 30
	cam.position = Vector3(0, 0.85, 5.6)
	world.add_child(cam)
	cam.look_at(Vector3(0, 0.5, 0))
	if close:
		cam.position = Vector3(-1.95 + 0.35, 0.8, 1.7)
		cam.look_at(Vector3(-1.95, 0.62, 0))
	for i in 10:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png(shot)
	print("saved ", shot)
	quit()
