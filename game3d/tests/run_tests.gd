extends SceneTree
## 3D 판 자동 시험. 실행: godot --headless --fixed-fps 60 --path game3d -s tests/run_tests.gd
## 실패가 있으면 종료 코드 1.

var _fails := 0
var _passes := 0
var raid: Node3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await _test_nav_goes_around_building()
	await _test_pistol_kills_rat()
	await _test_rat_chases_and_bites()
	await _test_magpie_shoots()
	await _test_rat_goes_around_building()
	await _test_dodge_is_invulnerable()
	await _test_bullet_stops_at_building()
	await _test_cutaway_when_behind_building()
	print("결과: 통과 %d, 실패 %d" % [_passes, _fails])
	quit(1 if _fails > 0 else 0)


func _check(ok: bool, name: String) -> void:
	if ok:
		_passes += 1
		print("  통과  ", name)
	else:
		_fails += 1
		print("  실패  ", name)


func _fresh(player_px: Vector2) -> void:
	if raid:
		raid.queue_free()
		await process_frame
	raid = load("res://main.tscn").instantiate()
	raid.spawn_default_enemies = false
	root.add_child(raid)
	raid.player.position = MapData.to3d(player_px)
	await physics_frame
	await physics_frame


func _wait(seconds: float) -> void:
	for i in int(seconds * 60):
		await physics_frame


func _test_nav_goes_around_building() -> void:
	await _fresh(Vector2(150, 1100))
	# 건물(1000,850)-(1380,1150) 위쪽 길에서 아래쪽 길로
	var a := MapData.to3d(Vector2(1190, 760))
	var b := MapData.to3d(Vector2(1190, 1450))
	var path: PackedVector3Array = Nav.find_path(a, b)
	var ok := path.size() > 3
	for p in path:
		if Nav.is_blocked(p):
			ok = false
	_check(ok, "길 찾기는 건물을 돌아간다")


func _test_pistol_kills_rat() -> void:
	await _fresh(Vector2(1050, 750))
	var rat: Node = raid.spawn_enemy("rat", MapData.to3d(Vector2(1350, 750)))
	rat.set_physics_process(false)
	raid.player.aim_input = Vector2(1, 0)
	var mag_at_kill := -1
	for i in 120:
		await physics_frame
		if rat.dead:
			mag_at_kill = raid.player.mag
			raid.player.aim_input = Vector2.ZERO
			break
	_check(rat.dead, "도토리 권총으로 들쥐(체력 30)를 쓰러뜨린다")
	_check(raid.player.kills == 1, "쓰러뜨린 수가 1 늘어난다")
	_check(mag_at_kill == 12 - 3, "12씩 세 발이면 쓰러진다")


func _test_rat_chases_and_bites() -> void:
	await _fresh(Vector2(1050, 750))
	raid.player.set_physics_process(false)
	var rat: Node = raid.spawn_enemy("rat", MapData.to3d(Vector2(1300, 750)))
	var start: float = rat.position.distance_to(raid.player.position)
	await _wait(3.0)
	var now: float = rat.position.distance_to(raid.player.position)
	_check(now < start - 1.0, "들쥐가 강아지를 보면 쫓아온다")
	_check(raid.player.hp < 100, "들쥐가 닿으면 물어서 체력이 준다")


func _test_rat_goes_around_building() -> void:
	await _fresh(Vector2(1190, 1450))
	raid.player.set_physics_process(false)
	# 들쥐는 건물 건너편(위쪽 길)에 있고, 강아지를 마지막으로 본 곳을 안다
	var rat: Node = raid.spawn_enemy("rat", MapData.to3d(Vector2(1190, 760)))
	rat._last_seen = raid.player.position
	rat._alert = 0.0
	var start: float = rat.position.distance_to(raid.player.position)
	await _wait(10.0)
	var now: float = rat.position.distance_to(raid.player.position)
	print("    (처음 %.1fm → 10초 뒤 %.1fm, 위치 %s)" % [start, now, rat.position])
	_check(now < 2.5, "들쥐가 건물을 돌아서 찾아온다")


func _test_magpie_shoots() -> void:
	await _fresh(Vector2(1050, 750))
	raid.player.set_physics_process(false)
	raid.spawn_enemy("magpie", MapData.to3d(Vector2(1400, 750)))
	await _wait(4.0)
	_check(raid.player.hp < 100, "까치가 거리를 두고 쏴서 맞힌다")


func _test_dodge_is_invulnerable() -> void:
	await _fresh(Vector2(1050, 750))
	raid.player.dodge()
	raid.player.take_damage(10)
	_check(raid.player.hp == 100, "구르는 동안에는 다치지 않는다")
	await _wait(0.5)
	raid.player.take_damage(10)
	_check(raid.player.hp == 90, "구르기가 끝나면 다친다")


func _test_bullet_stops_at_building() -> void:
	await _fresh(Vector2(1190, 780))
	# 바로 아래(남쪽)는 건물(1000,850)
	var b: Node = raid.spawn_bullet(raid.player.position, Vector3(0, 0, 1), 7.0, 10, 5.0, true)
	await _wait(0.4)
	_check(not is_instance_valid(b), "총알은 건물 벽에서 멈춘다")


func _test_cutaway_when_behind_building() -> void:
	await _fresh(Vector2(1190, 820))
	await process_frame
	var hidden := false
	for bd in WorldBuilder.buildings:
		var r: Rect2 = bd["rect"]
		if r.has_point(Vector2(11.9, 10.0)):
			hidden = not (bd["full"] as Node3D).visible
	_check(hidden, "강아지를 가리는 건물은 지붕을 걷는다")
