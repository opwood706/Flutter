extends Node3D
## 3D 판 탐험 화면. 마을을 짓고 강아지·적·카메라를 놓고, 총알과 시야 판정을 맡는다.
## 확인용 사진: godot --path game3d raid.tscn -- --shot=결과.png [--at=x,y] [--face=x,y] [--walk] [--zoom=배율]
##   [--fire] [--enemy=종류,x,y] [--no-enemies]   (x,y 는 2D 판 픽셀 좌표)

const CAM_OFFSET := Vector3(0, 8.5, 5.2)  # 비스듬히 내려다보는 쿼터뷰

var cam_offset := CAM_OFFSET
var game: Node  ## 은신처 흐름(없으면 판만 따로 실행)
var progress: GameProgress
var player: Player3D
var cam: Camera3D
var hud: Hud
var enemies: Array[Enemy3D] = []
var crates: Array[Crate3D] = []
var spawn_default_enemies := true
var spawn_default_crates := true
var weather := ""  ## 은신처가 정해 준 날씨("day"/"night"/"rain"), 비어 있으면 여기서 정한다
var night := false  ## 밤 판이면 어둡고 적이 덜 멀리 본다
var sight_scale := 1.0
var rain := false  ## 비 오는 판이면 빗줄기와 흐린 하늘, 적 시야가 조금 준다
var _rain_fx: CPUParticles3D
var rain_sound: AudioStreamPlayer

## 판 진행
signal finished(result: Dictionary)
signal message(text: String, seconds: float)
var time_left := GameData.RAID_SECONDS
var warnings_given := 0
var extract_progress := 0.0
var ended := false
var last_result := {}
var near_crate: Crate3D
var tutorial := RaidTutorial.new()
var _trauma := 0.0  ## 카메라 흔들림(0~1). 쏠 때 조금, 다칠 때 크게.
var _start_pos := Vector3.ZERO
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--no-enemies" or a.begins_with("--enemy="):
			spawn_default_enemies = false
	rng.randomize()
	var args := OS.get_cmdline_user_args()
	if "--night" in args:
		weather = "night"
	elif "--rain" in args:
		weather = "rain"
	elif "--day" in args or "--dry" in args:
		weather = "day"
	elif weather == "" and game != null:
		weather = GameData.roll_weather(rng)
	night = weather == "night"
	rain = weather == "rain"
	sight_scale = 1.0
	if night:
		sight_scale *= GameData.NIGHT_SIGHT_SCALE
	if rain:
		sight_scale *= GameData.RAIN_SIGHT_SCALE
	_environment()
	WorldBuilder.build(self, 20261222)
	Nav.build()
	if progress == null:
		progress = GameProgress.new()
	Sounds.apply(progress)
	player = Player3D.new()
	player.raid = self
	player.weapon_id = progress.equipped_weapon
	player.max_hp = progress.max_hp
	player.hp = progress.max_hp
	player.bag_slots = progress.bag_slots
	player.position = MapData.to3d(MapData.PLAYER_START)
	add_child(player)
	rng.randomize()
	for a in OS.get_cmdline_user_args():
		if a == "--no-crates":
			spawn_default_crates = false
	if spawn_default_crates:
		for c in MapData.CRATES:
			spawn_crate(MapData.to3d(c[0]), GameData.roll_contents(c[1], rng), c[1], false)
		for c in MapData.INSIDE_CRATES:
			spawn_crate(MapData.to3d(c[0]), GameData.roll_contents(c[1], rng), c[1], false)
	if spawn_default_enemies:
		for e in MapData.roll_enemy_spawns(rng) + MapData.WAREHOUSE_ENEMIES + MapData.HOUSE_ENEMIES:
			spawn_enemy(e[0], MapData.to3d(e[1]))
	cam = Camera3D.new()
	cam.fov = 38.0
	add_child(cam)
	_follow(1.0)
	hud = Hud.new()
	hud.raid = self
	add_child(hud)
	_start_pos = player.position
	if night:
		_flashlight()
		message.emit.call_deferred("밤이에요. 적이 덜 멀리 봐요", 2.5)
	elif rain:
		message.emit.call_deferred("비가 와요. 적이 조금 덜 멀리 봐요", 2.5)
	if rain:
		_rain_effect()
	if progress.raids_played == 0 and game != null:
		tutorial.start(DisplayServer.is_touchscreen_available())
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


func spawn_crate(pos: Vector3, contents: Array[String], rich: bool, drop: bool) -> Crate3D:
	var c := Crate3D.make(pos, contents, rich, drop)
	add_child(c)
	crates.append(c)
	return c


func on_enemy_killed(e: Enemy3D) -> void:
	enemies.erase(e)
	player.kills += 1
	if rng.randf() < GameData.ENEMY_DROP_CHANCE:
		var drop: Array[String] = [GameData.roll_item(false, rng)]
		if rng.randf() < GameData.HEAL_DROP_CHANCE:
			drop.append(GameData.HEAL_ID)
		spawn_crate(Vector3(e.position.x, 0, e.position.z), drop, false, true)


func on_player_died() -> void:
	finish(false, "쓰러짐")


## 일시정지: 판 안의 모든 것이 멈추고 화면 글씨만 움직인다.
var paused := false


func set_paused(on: bool) -> void:
	if ended and on:
		return
	paused = on
	get_tree().paused = on
	if hud:
		hud.release_all()
		hud.show_pause(on)


## 탐험 포기: 은신처로 돌아가지만 가방 속 물건은 잃는다.
func give_up() -> void:
	set_paused(false)
	finish(false, "탐험 포기")


func _exit_tree() -> void:
	if paused:
		get_tree().paused = false


func _notification(what: int) -> void:
	# 휴대폰에서 다른 앱으로 가면 멈추고, 뒤로 가기는 앱을 끄지 않고 멈춤을 켜고 끈다
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if not ended and is_inside_tree() and not OS.get_cmdline_user_args().has("--no-autopause"):
			set_paused(true)
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if not ended and is_inside_tree():
			set_paused(not paused)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo \
			and (event.physical_keycode == KEY_ESCAPE or event.physical_keycode == KEY_P):
		if not ended:
			set_paused(not paused)
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F3:
		hud.toggle_fps()


## 판 규칙: 시간, 가까운 상자, 탈출 지점. Flutter 판 raid_game.dart 의 _raidUpdate 와 같다.
func raid_tick(delta: float) -> void:
	if ended:
		return
	var moved := Vector2(player.position.x - _start_pos.x, player.position.z - _start_pos.z).length()
	tutorial.update(delta, moved, player.aim_input.length() > GameData.AIM_DEADZONE or player._key_fire,
			player.bag.size())
	time_left -= delta
	_check_time_warning()
	if time_left <= 0:
		time_left = 0
		finish(false, "시간 초과")
		return
	crates = crates.filter(func(c): return is_instance_valid(c))
	var best: Crate3D = null
	var best_d := GameData.INTERACT_RANGE
	for c in crates:
		if not c.has_items():
			continue
		var d := Vector2(c.position.x - player.position.x, c.position.z - player.position.z).length()
		if d < best_d:
			best_d = d
			best = c
	if best != near_crate:
		if is_instance_valid(near_crate):
			near_crate.highlighted = false
		near_crate = best
		if best:
			best.highlighted = true
			if not best.has_room_for(player) and not best.can_swap_better(player):
				message.emit("가방이 가득 찼어요", 1.5)
	var in_zone := false
	for z in MapData.EXTRACTS:
		var zp := MapData.to3d(z)
		if Vector2(zp.x - player.position.x, zp.z - player.position.z).length() <= GameData.EXTRACT_RADIUS:
			in_zone = true
	if in_zone and player.alive:
		extract_progress += delta
		if extract_progress >= GameData.EXTRACT_SECONDS:
			finish(true, "탈출 성공")
	else:
		extract_progress = 0


## 가장 가까운 탈출 지점(방향 화살표용).
func nearest_extract() -> Vector3:
	var best := Vector3.ZERO
	var best_d := INF
	for z in MapData.EXTRACTS:
		var zp := MapData.to3d(z)
		var d := zp.distance_to(player.position)
		if d < best_d:
			best_d = d
			best = zp
	return best


func interact() -> void:
	var crate := near_crate
	if ended or crate == null or not is_instance_valid(crate):
		return
	var before := crate.items.duplicate()
	var taken := crate.take_items(player)
	var swapped := crate.swap_better(player) if player.is_bag_full and is_instance_valid(crate) else 0
	if taken > 0 or swapped > 0:
		var after: Array = crate.items.duplicate() if is_instance_valid(crate) else []
		_show_picked(crate.position, before, after)
		Sounds.play(Sounds.PICKUP, 0.6)
		if game:
			game.update_raid_items(player.bag.size())
		if swapped > 0:
			message.emit(("%d개를 줍고 %d개를 더 값진 것으로 바꿨어요" % [taken, swapped]) if taken > 0
					else ("%d개를 더 값진 것으로 바꿔 담았어요" % swapped), 1.5)
		else:
			message.emit("%d개를 주웠어요" % taken, 1.5)
	elif player.is_bag_full:
		message.emit("가방이 가득 찼어요", 1.5)
	else:
		message.emit("주스는 %d개까지만 들 수 있어요" % GameData.HEAL_MAX_CARRY, 1.5)
	if not is_instance_valid(crate) or not crate.has_items():
		if is_instance_valid(crate):
			crate.highlighted = false
		near_crate = null


func use_heal() -> void:
	if ended:
		return
	if player.heals <= 0:
		message.emit("주스가 없어요", 1.2)
	elif player.hp >= player.max_hp:
		message.emit("체력이 가득 차 있어요", 1.2)
	else:
		player.use_heal()


## 상자에서 빠진 물건 이름을 하나씩 조금씩 늦게 띄운다.
func _show_picked(at: Vector3, before: Array, after: Array) -> void:
	var left := after.duplicate()
	var i := 0
	for id in before:
		if left.has(id):
			left.erase(id)
			continue
		var t := Label3D.new()
		t.text = GameData.item_name(id)
		t.modulate = GameData.item_color(id)
		t.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		t.font_size = 64
		t.pixel_size = 0.005
		t.outline_size = 14
		t.no_depth_test = true
		var y0 := at.y + 0.9
		t.offset = Vector2(0, i * 80)  # 화면에서 줄마다 위로 쌓아 겹치지 않게
		t.position = Vector3(at.x, y0, at.z)
		t.visible = false
		add_child(t)
		var tw := t.create_tween()
		tw.tween_interval(i * 0.18)
		tw.tween_callback(func(): t.visible = true)
		tw.tween_property(t, "position:y", y0 + 0.6, 1.2)
		tw.parallel().tween_property(t, "modulate:a", 0.0, 0.6).set_delay(0.7)
		tw.parallel().tween_property(t, "outline_modulate:a", 0.0, 0.6).set_delay(0.7)
		tw.tween_callback(t.queue_free)
		i += 1


func _check_time_warning() -> void:
	while warnings_given < GameData.TIME_WARNINGS.size() and time_left <= GameData.TIME_WARNINGS[warnings_given]:
		var mark: int = GameData.TIME_WARNINGS[warnings_given]
		warnings_given += 1
		if time_left <= 0:
			return
		Sounds.play(Sounds.WARNING, 0.7 if mark <= 10 else 0.5)
		message.emit("1분 남았어요" if mark >= 60 else "%d초! 탈출구로!" % mark, 2.0 if mark >= 60 else 2.5)


func finish(survived: bool, reason: String) -> void:
	if ended:
		return
	ended = true
	last_result = {
		"survived": survived,
		"reason": reason,
		"items": player.bag.duplicate() if survived else [],
		"kills": player.kills,
		"seconds": GameData.RAID_SECONDS - time_left,
		"lost": 0 if survived else player.bag.size(),
	}
	player.set_physics_process(false)
	player.model.walk = 0
	Sounds.play(Sounds.EXTRACT if survived else Sounds.FAIL, 0.7)
	finished.emit(last_result)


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
	if cam == null or DisplayServer.get_name() == "headless" or DisplayServer.is_touchscreen_available():
		return null
	var mp := get_viewport().get_mouse_position()
	var from := cam.project_ray_origin(mp)
	var dir := cam.project_ray_normal(mp)
	if absf(dir.y) < 0.001:
		return null
	var t := (0.45 - from.y) / dir.y
	return from + dir * t if t > 0 else null


## 강아지 머리 앞의 손전등(밤 판).
func _flashlight() -> void:
	var spot := SpotLight3D.new()
	spot.light_color = Color(1.0, 0.95, 0.8)
	spot.light_energy = 3.0
	spot.spot_range = 8.0
	spot.spot_angle = 32.0
	spot.position = Vector3(0, 0.75, -0.3)
	spot.rotation_degrees = Vector3(-12, 0, 0)
	spot.name = "Flashlight"
	player.model.add_child(spot)


## 강아지 둘레에 내리는 빗줄기. 강아지를 따라다닌다.
func _rain_effect() -> void:
	var p := CPUParticles3D.new()
	p.name = "Rain"
	p.amount = Graphics.rain_drops()
	p.lifetime = 0.7
	p.preprocess = 0.7
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(9, 0.1, 7)
	p.direction = Vector3(0.15, -1, 0.1)
	p.spread = 3.0
	p.gravity = Vector3(0, -9.8, 0)
	p.initial_velocity_min = 11.0
	p.initial_velocity_max = 14.0
	var drop := BoxMesh.new()
	drop.size = Vector3(0.015, 0.4, 0.015)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.75, 0.85, 1.0, 0.45)
	drop.material = m
	p.mesh = drop
	p.position = player.position + Vector3(0, 7, 0)
	add_child(p)
	_rain_fx = p
	rain_sound = Sounds.make_loop(Sounds.RAIN)
	if rain_sound != null:
		add_child(rain_sound)


func _environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.04, 0.08) if night else Color(0.08, 0.09, 0.13)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.35, 0.42, 0.7) if night else Color(0.45, 0.52, 0.72)
	env.ambient_light_energy = 0.16 if night else 0.4
	if rain:
		env.background_color = Color(0.1, 0.11, 0.13)
		env.ambient_light_color = Color(0.55, 0.6, 0.68)
		env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = Graphics.shadows()
	env.glow_intensity = 0.6
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	# 해 질 녘 노을빛, 밤에는 푸른 달빛
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(0.6, 0.7, 1.0) if night else Color(1.0, 0.72, 0.5)
	sun.light_energy = 0.22 if night else 0.75
	if rain:
		sun.light_color = Color(0.75, 0.8, 0.88)
		sun.light_energy = 0.4
	sun.rotation_degrees = Vector3(-38, -40, 0)
	sun.shadow_enabled = Graphics.shadows()
	sun.directional_shadow_max_distance = 18.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS  # 4분할보다 그리기 적음
	add_child(sun)


func _process(_delta: float) -> void:
	if _rain_fx != null:
		_rain_fx.position = player.position + Vector3(0, 7, 0)
	WorldBuilder.update_cutaways(player.global_position, CAM_OFFSET.z / CAM_OFFSET.y)


func _physics_process(delta: float) -> void:
	raid_tick(delta)
	_follow(minf(1.0, delta * 6.0))


func _follow(t: float) -> void:
	var target := player.global_position + cam_offset
	cam.global_position = cam.global_position.lerp(target, t)
	cam.look_at(cam.global_position - cam_offset + Vector3(0, 0.4, 0))
	if _trauma > 0.0:
		var amp := _trauma * _trauma * 0.25
		cam.h_offset = rng.randf_range(-amp, amp)
		cam.v_offset = rng.randf_range(-amp, amp)
		_trauma = maxf(_trauma - 0.05, 0.0)
	else:
		cam.h_offset = 0.0
		cam.v_offset = 0.0


func shake(amount: float) -> void:
	_trauma = minf(_trauma + amount, 1.0)


## 맞은 자리에 피해 숫자를 띄운다.
func show_damage(at: Vector3, amount: int) -> void:
	var t := Label3D.new()
	t.text = str(amount)
	t.modulate = Color(1, 0.95, 0.75)
	t.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	t.font_size = 56
	t.pixel_size = 0.005
	t.outline_size = 12
	t.no_depth_test = true
	t.position = Vector3(at.x + rng.randf_range(-0.15, 0.15), 1.0, at.z)
	add_child(t)
	var tw := t.create_tween()
	tw.tween_property(t, "position:y", 1.5, 0.5)
	tw.parallel().tween_property(t, "modulate:a", 0.0, 0.3).set_delay(0.25)
	tw.parallel().tween_property(t, "outline_modulate:a", 0.0, 0.3).set_delay(0.25)
	tw.tween_callback(t.queue_free)


func _maybe_shot() -> void:
	var out := ""
	var fire := false
	var pick := false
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
		elif a.begins_with("--extracting="):
			extract_progress = float(a.substr(13))
		elif a.begins_with("--bag="):
			for id in a.substr(6).split(","):
				player.bag.append(id)
		elif a.begins_with("--time="):
			time_left = float(a.substr(7))
		elif a == "--tutorial":
			tutorial.start(false)
			tutorial.step_time = 1.0
		elif a == "--paused":
			set_paused.call_deferred(true)
		elif a.begins_with("--hp="):
			player.hp = int(a.substr(5))
		elif a == "--pick":
			var ids: Array[String] = ["gold_acorn", "honey", "can"]
			spawn_crate(player.position + player.facing * 0.95, ids, true, false)
			pick = true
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
	if pick:
		raid_tick(0.0)
		interact()
		await get_tree().create_timer(0.45).timeout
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
