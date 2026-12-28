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
	await _test_pick_up_crate()
	await _test_full_bag_swaps_better()
	await _test_juice_limit_and_heal()
	await _test_time_out_loses_bag()
	await _test_extract_keeps_bag()
	await _test_enemies_drop_sacks()
	await _test_touch_sticks()
	await _test_touch_buttons_and_result()
	await _test_pause_and_give_up()
	_test_enemy_spots_roll()
	_test_progress_rules()
	_test_weapon_numbers()
	await _test_first_raid_tutorial()
	await _test_feel()
	await _test_warehouse()
	await _test_night()
	await _test_house()
	await _test_rain()
	await _test_house_walls()
	await _test_weather_roll()
	await _test_balance()
	await _test_graphics()
	await _test_mascot()
	_test_save_is_safe()
	await _test_game_flow()
	_test_help_and_sounds()
	print("결과: 통과 %d, 실패 %d" % [_passes, _fails])
	# 남은 장면과 소리를 다 지운 뒤 끝낸다(끝낼 때 "leaked" 경고가 가끔 나던 것 방지)
	if raid and is_instance_valid(raid):
		raid.queue_free()
	for c in root.get_children():
		c.queue_free()
	Sounds.clear()
	for i in 10:
		await process_frame
		OS.delay_msec(20)  # 소리 스레드가 멈춘 소리를 놓아줄 실제 시간(시험은 고정 프레임이라 빨리 돈다)
	quit(1 if _fails > 0 else 0)


func _check(ok: bool, name: String) -> void:
	if ok:
		_passes += 1
		print("  통과  ", name)
	else:
		_fails += 1
		print("  실패  ", name)


func _fresh(player_px: Vector2, crates := true) -> void:
	if raid:
		raid.queue_free()
		await process_frame
	raid = load("res://raid.tscn").instantiate()
	raid.spawn_default_enemies = false
	raid.spawn_default_crates = crates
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
	_check(rat.hp == 30 - 12 * 3 and mag_at_kill >= 12 - 4, "12씩 세 발 맞으면 쓰러진다")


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


func _items(ids: Array) -> Array[String]:
	var out: Array[String] = []
	for id in ids:
		out.append(id)
	return out


func _test_pick_up_crate() -> void:
	await _fresh(Vector2(1050, 750), false)
	var c: Node = raid.spawn_crate(raid.player.position + Vector3(0.6, 0, 0),
			_items(["can", "gear"]), false, false)
	await physics_frame
	_check(raid.near_crate == c and c.highlighted, "가까운 상자에 노란 고리가 뜬다")
	raid.interact()
	_check(raid.player.bag.size() == 2 and not c.has_items(), "상자의 물건을 가방에 담는다")
	var labels := 0
	for n in raid.get_children():
		if n is Label3D:
			labels += 1
	_check(labels == 2, "주운 물건 이름이 위로 떠오른다")


func _test_full_bag_swaps_better() -> void:
	await _fresh(Vector2(1050, 750), false)
	for i in 6:
		raid.player.bag.append("scrap")
	var c: Node = raid.spawn_crate(raid.player.position + Vector3(0.6, 0, 0),
			_items(["gold_acorn", "cloth"]), false, false)
	await physics_frame
	raid.interact()
	_check(raid.player.bag.has("gold_acorn") and raid.player.bag.has("cloth")
			and raid.player.bag.size() == 6, "가방이 차면 더 값진 것과 바꿔 담는다")
	_check(c.items.count("scrap") == 2, "바꾼 고철은 상자에 남는다")


func _test_juice_limit_and_heal() -> void:
	await _fresh(Vector2(1050, 750), false)
	var c: Node = raid.spawn_crate(raid.player.position + Vector3(0.6, 0, 0),
			_items(["berry_juice", "berry_juice", "berry_juice"]), false, false)
	await physics_frame
	raid.interact()
	_check(raid.player.heals == 3 and c.items.size() == 1, "주스는 3개까지만 든다")
	raid.player.hp = 50
	raid.use_heal()
	_check(raid.player.hp == 80 and raid.player.heals == 2, "주스를 마시면 체력 30이 찬다")


func _test_time_out_loses_bag() -> void:
	await _fresh(Vector2(1050, 750), false)
	raid.player.bag.append("radio")
	raid.time_left = 0.05
	await _wait(0.2)
	var r: Dictionary = raid.last_result
	_check(raid.ended and r.get("reason") == "시간 초과" and r.get("lost") == 1
			and (r.get("items") as Array).is_empty(), "시간이 다 되면 가방을 잃는다")


func _test_extract_keeps_bag() -> void:
	await _fresh(Vector2(3050, 150), false)
	raid.player.bag.append("honey")
	await _wait(2.0)
	_check(not raid.ended and raid.extract_progress > 1.5, "탈출 지점에 서 있으면 3초를 센다")
	await _wait(1.3)
	var r: Dictionary = raid.last_result
	_check(raid.ended and r.get("survived") == true and (r.get("items") as Array) == ["honey"],
			"3초 버티면 탈출하고 가방을 가져간다")


func _test_enemies_drop_sacks() -> void:
	await _fresh(Vector2(150, 1100), false)
	var before: int = raid.crates.size()
	for i in 10:
		var e: Node = raid.spawn_enemy("rat", MapData.to3d(Vector2(600 + i * 40, 1800)))
		e.take_damage(999)
	var drops := 0
	for c in raid.crates:
		if is_instance_valid(c) and c.is_drop:
			drops += 1
	_check(raid.crates.size() > before and drops > 0 and raid.player.kills == 10,
			"쓰러진 적이 자루를 떨어뜨린다(60%)")


func _test_touch_sticks() -> void:
	await _fresh(Vector2(1050, 750), false)
	var hud: Node = raid.hud
	var size: Vector2 = hud._draw_layer.size
	hud.touch_down(0, Vector2(200, size.y - 150))
	hud.touch_move(0, Vector2(290, size.y - 150))
	_check(raid.player.move_input.x > 0.9, "왼쪽 막대를 밀면 그쪽으로 걷는다")
	var start: Vector3 = raid.player.position
	await _wait(0.5)
	_check(raid.player.position.x > start.x + 0.8, "막대 방향으로 실제로 움직인다")
	hud.touch_up(0)
	_check(raid.player.move_input == Vector2.ZERO, "손을 떼면 멈춘다")
	var mag: int = raid.player.mag
	hud.touch_down(1, Vector2(size.x - 330, size.y - 170))
	hud.touch_move(1, Vector2(size.x - 330, size.y - 260))
	await _wait(0.2)
	_check(raid.player.mag < mag and raid.player.facing.z < -0.9, "오른쪽 막대를 밀면 그쪽으로 쏜다")
	hud.touch_up(1)


func _test_touch_buttons_and_result() -> void:
	await _fresh(Vector2(1050, 750), false)
	var hud: Node = raid.hud
	var L: Dictionary = hud._layout()
	raid.player.hp = 40
	hud.touch_down(2, L["heal"])
	hud.touch_up(2)
	_check(raid.player.hp == 70, "주스 버튼을 누르면 마신다")
	raid.player.take_damage(999)
	await process_frame
	_check(raid.ended and hud._result_panel.visible and "쓰러짐" in hud._result_label.text,
			"쓰러지면 결과 창이 뜬다")


func _test_progress_rules() -> void:
	var p := GameProgress.new()
	_check(p.max_hp == 100 and p.bag_slots == 6, "처음엔 체력 100, 가방 6칸")
	_check(not p.is_weapon_unlocked("pinecone_shotgun"), "산탄총은 작업대를 올려야 쓴다")
	p.upgrades["workbench"] = 1
	_check(p.is_weapon_unlocked("pinecone_shotgun"), "작업대 2단계면 산탄총이 열린다")
	_check(p.record_escape(100, 120) and not p.record_escape(50, 200), "새 기록일 때만 새 기록이라고 한다")


func _test_save_is_safe() -> void:
	var bad := {"coins": -5, "stash": {"scrap": 3, "nuke": 9, "can": -1}, "upgrades": {"bag": 99},
		"equipped_weapon": "needle_rifle", "sound_level": 7, "active_raid_items": 2.0}
	var p := GameProgress.from_dict(bad)
	_check(p.coins == 0 and p.stash == {"scrap": 3} and p.upgrades["bag"] == 3, "망가진 저장 값을 걸러 낸다")
	_check(p.equipped_weapon == GameData.DEFAULT_WEAPON and p.sound_level == 2 and p.active_raid_items == 2,
			"잠긴 무기는 기본 무기로, 판 도중 표시는 그대로")
	var again := GameProgress.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())))
	_check(again.to_dict() == p.to_dict(), "저장했다 불러오면 그대로다")


func _test_game_flow() -> void:
	if raid:
		raid.queue_free()
		raid = null
	SaveService.path = "user://test_save.json"
	if FileAccess.file_exists(SaveService.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveService.path))
	var game: Node = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	_check(game._screen is TitleScreen, "처음 켜면 제목 화면이 나온다")
	game.show_hideout()
	await process_frame
	_check(game._screen is Hideout, "시작하면 은신처가 나온다")
	_check(game._screen._weather.text.begins_with("다음 탐험 날씨:"), "은신처에 다음 탐험 날씨가 보인다")
	game.next_weather = "rain"
	game.start_raid()
	await process_frame
	_check(game.progress.active_raid_items == 0, "탐험을 떠나면 판 도중이라고 저장한다")
	_check(game._screen.rain and not game._screen.night, "은신처에서 보여 준 날씨대로 판이 열린다")
	var r: Node = game._screen
	r.player.bag.append("gold_acorn")
	r.finish(true, "탈출 성공")
	game.finish_raid(r.last_result)
	await process_frame
	_check(game.progress.stash.get("gold_acorn") == 1 and game.progress.active_raid_items == null,
			"탈출하면 물건이 보관함에 들어간다")
	game.sell_all()
	_check(game.progress.coins == 150 and game.progress.stash.is_empty(), "모두 팔면 코인이 된다")
	game.try_upgrade("bed")
	_check(game.progress.coins == 100 and game.progress.max_hp == 120, "침낭을 올리면 최대 체력이 는다")
	# 판 도중 앱이 꺼진 경우
	game.start_raid()
	game.update_raid_items(3)
	await process_frame
	game.queue_free()
	await process_frame
	var game2: Node = load("res://main.tscn").instantiate()
	root.add_child(game2)
	await process_frame
	_check(game2.last_result.get("reason") == "탐험 도중 앱이 꺼짐" and game2.last_result.get("lost") == 3,
			"판 도중 앱이 꺼지면 다음에 켤 때 실패로 처리한다")
	game2.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveService.path))


func _test_help_and_sounds() -> void:
	var secs: Array = HelpData.sections()
	var text := ""
	for sec in secs:
		text += " ".join(sec[1])
	_check("Godot Engine" in text and "MIT" in text and "Permission is hereby granted" in text,
			"도움말에 Godot 엔진 라이선스 문구가 들어 있다")
	_check(secs.size() == 6 and "5분" in text and "30" in text and "3초" in text, "도움말 숫자를 게임 설정에서 읽는다")
	_check("75%" in text and "85%" in text and "열 번에 3번" in text, "도움말에 날씨 숫자가 게임 설정대로 나온다")
	var ok := true
	for name in Sounds.ALL:
		if not ResourceLoader.exists("res://assets/audio/%s.wav" % name):
			ok = false
	_check(ok and Sounds.ALL.size() == 12, "효과음 12개가 모두 있다")
	_check(Sounds.played.has(Sounds.SHOOT) and Sounds.played.has(Sounds.PICKUP)
			or Sounds.played.has(Sounds.FAIL), "쏘기·줍기·판 끝에 소리를 낸다")
	var p := GameProgress.new()
	p.sound_level = 0
	Sounds.apply(p)
	_check(is_equal_approx(Sounds.volume_scale, 0.5), "소리 작게면 크기 0.5배")
	p.sound_on = false
	Sounds.apply(p)
	_check(not Sounds.enabled, "소리 끔이면 아무 소리도 안 낸다")
	p.sound_on = true
	p.sound_level = 1
	Sounds.apply(p)


func _test_pause_and_give_up() -> void:
	await _fresh(Vector2(1050, 750), false)
	raid.player.bag.append("radio")
	var hud: Node = raid.hud
	var L: Dictionary = hud._layout()
	hud.touch_down(3, L["pause"])
	_check(raid.paused and paused and hud._pause_panel.visible, "멈춤 버튼을 누르면 판이 멈춘다")
	var t: float = raid.time_left
	await _wait(0.5)
	_check(is_equal_approx(raid.time_left, t), "멈춘 동안 시간이 가지 않는다")
	raid.set_paused(false)
	await _wait(0.3)
	_check(not paused and raid.time_left < t, "계속하면 다시 시간이 간다")
	raid.set_paused(true)
	raid.give_up()
	_check(not paused and raid.last_result.get("reason") == "탐험 포기" and raid.last_result.get("lost") == 1,
			"탐험 포기는 가방을 잃고 끝난다")


func _test_enemy_spots_roll() -> void:
	var moved := 0
	var hound_fixed := true
	for seed_value in 20:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var spawns: Array = MapData.roll_enemy_spawns(rng)
		var used := {}
		for i in spawns.size():
			var e: Array = spawns[i]
			if e[0] == "hound" and e[1] != MapData.ENEMY_SPAWNS[i][1]:
				hound_fixed = false
			if e[1] != MapData.ENEMY_SPAWNS[i][1]:
				moved += 1
				used[e[1]] = used.get(e[1], 0) + 1
		for k in used:
			if used[k] > 1:
				hound_fixed = false
	_check(hound_fixed and moved > 20, "판마다 적 자리가 바뀌고 경비대장은 그대로다")


func _test_weapon_numbers() -> void:
	var p: Dictionary = GameData.WEAPONS["acorn_pistol"]
	var s: Dictionary = GameData.WEAPONS["pinecone_shotgun"]
	_check(roundi(GameData.sustained_dps(p)) == 28 and GameData.range_label(p) == "보통",
			"권총 초당 피해 28(144÷5.2), 사거리 보통")
	_check(is_equal_approx(GameData.hit_damage(s), 32.0) and GameData.range_label(s) == "가까이",
			"산탄총은 다섯 알 중 80%로 셈한다")


func _test_first_raid_tutorial() -> void:
	await _fresh(Vector2(1050, 750), false)
	var t: RaidTutorial = raid.tutorial
	t.start(true)
	_check(t.text().begins_with("왼쪽 막대"), "첫 판 안내는 움직이기부터")
	raid.player.position.x += 1.5
	await _wait(0.1)
	_check(t.step == 1, "움직이면 쏘기 안내로 넘어간다")
	raid.player.aim_input = Vector2(1, 0)
	await _wait(0.6)
	raid.player.aim_input = Vector2.ZERO
	_check(t.step == 2, "쏘면 줍기 안내로 넘어간다")
	raid.player.bag.append("can")
	await _wait(0.1)
	_check(t.step == 3 and "탈출" in t.text(), "주우면 탈출 안내가 나온다")
	await _wait(6.2)
	_check(not t.active(), "마지막 안내는 6초 뒤 사라진다")
	await _fresh(Vector2(1050, 750), false)
	_check(not raid.tutorial.active(), "은신처를 거치지 않은 판에는 안내가 없다")


func _test_feel() -> void:
	await _fresh(Vector2(1050, 750), false)
	var rat: Node = raid.spawn_enemy("rat", MapData.to3d(Vector2(1300, 750)))
	raid.player.set_physics_process(false)
	await _wait(1.0)
	_check(rat.model.walk > 0.5, "쫓아오는 들쥐는 걷는 동작을 한다")
	raid.player.take_damage(5)
	_check(raid._trauma > 0.2, "다치면 화면이 흔들린다")
	var before := 0
	for n in raid.get_children():
		if n is Label3D:
			before += 1
	rat.take_damage(7)
	var after := 0
	for n in raid.get_children():
		if n is Label3D:
			after += 1
	_check(after == before + 1, "맞힌 자리에 피해 숫자가 뜬다")
	await _wait(1.0)
	_check(is_zero_approx(raid.cam.h_offset) or raid._trauma > 0.0, "흔들림은 곧 멈춘다")


func _test_warehouse() -> void:
	# 문 앞(남쪽 길)에서 북쪽으로 걸어 들어간다
	await _fresh(Vector2(2560, 760), true)
	raid.hud.touch_down(0, Vector2(200, 600))
	raid.hud.touch_move(0, Vector2(200, 510))
	await _wait(1.6)
	raid.hud.touch_up(0)
	var z: float = raid.player.position.z
	_check(z < 5.6, "강아지가 문으로 창고에 들어간다 (z=%.1f)" % z)
	await process_frame
	var bd: Dictionary = WorldBuilder.buildings[MapData.WAREHOUSE_INDEX]
	_check(not (bd["full"] as Node3D).visible, "창고 안에서는 지붕이 걷힌다")
	var inside := 0
	for c in raid.crates:
		if is_instance_valid(c) and c.rich and c.position.z < 5.0 and c.position.x > 23.0 and c.position.x < 28.2:
			inside += 1
	_check(inside == 3, "귀한 상자 셋은 창고 안에 있다")
	var path: PackedVector3Array = Nav.find_path(MapData.to3d(Vector2(2560, 1450)), MapData.to3d(Vector2(2560, 520)))
	var ok := path.size() > 3
	for p in path:
		if Nav.is_blocked(p):
			ok = false
	_check(ok, "적도 문으로 창고 안까지 길을 찾는다")
	# 창고 서쪽 벽 바깥에서 안쪽으로 쏜 총알은 벽에서 멈춘다
	var b: Node = raid.spawn_bullet(MapData.to3d(Vector2(2250, 450)), Vector3(1, 0, 0), 7.0, 10, 5.0, true)
	await _wait(0.3)
	_check(not is_instance_valid(b), "창고 벽은 총알을 막는다")


func _test_night() -> void:
	# 밤 판: 시험에서는 직접 켠다
	await _fresh(Vector2(1050, 750), false)
	_check(not raid.night and is_equal_approx(raid.sight_scale, 1.0), "은신처 없이 연 판은 낮이다")
	raid.night = true
	raid.sight_scale = GameData.NIGHT_SIGHT_SCALE
	raid._flashlight()
	raid.player.set_physics_process(false)
	var rat: Node = raid.spawn_enemy("rat", raid.player.position + Vector3(3.3, 0, 0))
	rat.set_physics_process(false)
	rat.think(0.1)
	_check(rat._alert <= 0.0, "밤에는 3.3미터 떨어진 들쥐가 강아지를 못 본다")
	raid.sight_scale = 1.0
	rat.think(0.1)
	_check(rat._alert > 0.0, "낮이면 같은 거리에서 본다")
	_check(raid.player.model.get_node_or_null("Flashlight") != null, "밤에는 손전등을 켠다")
	var nights := 0
	var r := RandomNumberGenerator.new()
	r.seed = 7
	for i in 200:
		if r.randf() < GameData.NIGHT_CHANCE:
			nights += 1
	_check(nights > 40 and nights < 80, "밤 판은 열 번에 세 번쯤")


func _test_house() -> void:
	# 강변 집 남쪽 문 앞에서 북쪽으로 걸어 들어간다
	await _fresh(Vector2(650, 2000), true)
	raid.hud.touch_down(0, Vector2(200, 600))
	raid.hud.touch_move(0, Vector2(200, 510))
	await _wait(1.5)
	raid.hud.touch_up(0)
	var z: float = raid.player.position.z
	_check(z < 18.6, "강아지가 문으로 강변 집에 들어간다 (z=%.1f)" % z)
	await process_frame
	var bd: Dictionary = WorldBuilder.buildings[MapData.HOUSE_INDEX]
	_check(not (bd["full"] as Node3D).visible, "집 안에서는 지붕이 걷힌다")
	var found := false
	for c in raid.crates:
		if is_instance_valid(c) and c.position.distance_to(MapData.to3d(Vector2(820, 1840))) < 0.1:
			found = true
	_check(found, "집 안에 상자가 하나 있다")
	var path: PackedVector3Array = Nav.find_path(MapData.to3d(Vector2(650, 2100)), MapData.to3d(Vector2(650, 1780)))
	var ok := path.size() > 2
	for p in path:
		if Nav.is_blocked(p):
			ok = false
	_check(ok, "적도 문으로 집 안까지 길을 찾는다")


func _test_rain() -> void:
	await _fresh(Vector2(1050, 750), false)
	_check(not raid.rain, "은신처 없이 연 판은 비가 안 온다")
	raid.rain = true
	raid.sight_scale = GameData.RAIN_SIGHT_SCALE
	raid._rain_effect()
	raid.player.set_physics_process(false)
	var rat: Node = raid.spawn_enemy("rat", raid.player.position + Vector3(3.8, 0, 0))
	rat.set_physics_process(false)
	rat.think(0.1)
	_check(rat._alert <= 0.0, "비 오는 판에는 3.8미터 떨어진 들쥐가 강아지를 못 본다")
	raid.player.position += Vector3(2, 0, 0)
	await process_frame
	await process_frame
	var fx: Node3D = raid.get_node_or_null("Rain")
	_check(fx != null and absf(fx.position.x - raid.player.position.x) < 0.01, "빗줄기가 강아지를 따라온다")
	_check(raid.rain_sound != null and raid.rain_sound.playing, "비 오는 판에는 빗소리가 난다")
	_check(GameData.NIGHT_SIGHT_SCALE * GameData.RAIN_SIGHT_SCALE > 0.6, "밤과 비가 겹쳐도 너무 어둡지 않다")


func _test_house_walls() -> void:
	# 집 안 까치는 벽(창문 포함) 너머 강아지를 못 보고, 열린 문으로만 본다
	await _fresh(Vector2(650, 2000), false)
	var inside := MapData.to3d(Vector2(600, 1690))
	_check(not raid.line_of_sight(inside, MapData.to3d(Vector2(520, 1530))), "북쪽 창문 너머로는 못 본다")
	_check(not raid.line_of_sight(inside, MapData.to3d(Vector2(980, 1760))), "동쪽 벽 너머로는 못 본다")
	_check(not raid.line_of_sight(inside, MapData.to3d(Vector2(450, 1980))), "남쪽 창문 벽 너머로는 못 본다")
	_check(raid.line_of_sight(MapData.to3d(Vector2(650, 1760)), MapData.to3d(Vector2(650, 2000))), "열린 문으로는 보인다")
	var mag: Node = raid.spawn_enemy("magpie", inside)
	mag.set_physics_process(false)
	raid.player.position = MapData.to3d(Vector2(520, 1540))
	raid.player.set_physics_process(false)
	for i in 5:
		mag.think(0.3)
	_check(mag._alert <= 0.0, "집 안 까치는 북쪽 벽 바로 밖 강아지를 못 본다")


func _test_weather_roll() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 11
	var count := {"day": 0, "night": 0, "rain": 0}
	for i in 1000:
		count[GameData.roll_weather(r)] += 1
	_check(count["night"] > 240 and count["night"] < 360, "밤은 열 번에 세 번쯤 (%d)" % count["night"])
	_check(count["rain"] > 120 and count["rain"] < 230, "비는 밤이 아닐 때 네 번에 한 번쯤 (%d)" % count["rain"])
	_check(GameData.WEATHER_LABELS.size() == 3, "날씨 이름이 셋 다 있다")


## 판 균형 점검: 모든 적·상자 자리가 막힌 칸 밖에 있고, 출발점에서 탈출구까지 걷는 시간이 넉넉한지.
func _test_balance() -> void:
	await _fresh(MapData.PLAYER_START, false)
	var bad := []
	var spots := []
	for e in MapData.ENEMY_SPAWNS + MapData.WAREHOUSE_ENEMIES + MapData.HOUSE_ENEMIES:
		spots.append([e[0], e[1]])
	for p in MapData.SPARE_ENEMY_SPOTS:
		spots.append(["빈 자리", p])
	for s in spots:
		if Nav.is_blocked(MapData.to3d(s[1])):
			var c: Vector3 = Nav.center_of(Nav._open_near(Nav.cell_of(s[1] / MapData.PX)))
			bad.append("%s %s -> %s" % [s[0], s[1], Vector2(c.x, c.z) * MapData.PX])
	_check(bad.is_empty(), "적 자리가 모두 걸을 수 있는 칸이다 %s" % [bad])
	var start := MapData.to3d(MapData.PLAYER_START)
	var longest := 0.0
	for ex in MapData.EXTRACTS:
		var path: PackedVector3Array = Nav.find_path(start, MapData.to3d(ex))
		var d := 0.0
		for i in range(1, path.size()):
			d += path[i - 1].distance_to(path[i])
		longest = maxf(longest, d)
		_check(path.size() > 1, "출발점에서 탈출구 %s 까지 길이 있다" % [ex])
	var secs := longest / GameData.PLAYER_SPEED
	print("  균형: 먼 탈출구까지 %.1fm, 걷기 %.0f초 / 제한 %.0f초" % [longest, secs, GameData.RAID_SECONDS])
	_check(secs < GameData.RAID_SECONDS * 0.35, "먼 탈출구까지 곧장 걸어도 제한 시간의 35%% 안 (%.0f초)" % secs)
	var far := []
	var space := raid.get_world_3d().direct_space_state
	var ball := SphereShape3D.new()
	ball.radius = 0.3
	for c in MapData.CRATES + MapData.INSIDE_CRATES:
		var target: Vector3 = MapData.to3d(c[0])
		var ok := false
		for k in 8:
			var a := k * TAU / 8.0
			var spot := target + Vector3(cos(a), 0, sin(a)) * 0.8
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = ball
			q.transform = Transform3D(Basis(), spot + Vector3(0, 0.35, 0))
			q.collision_mask = 1
			if not space.intersect_shape(q, 1).is_empty():
				continue
			var path: PackedVector3Array = Nav.find_path(start, spot)
			# 길 찾기 칸은 여유를 두고 막으므로, 마지막 열린 칸에서 그 자리까지 곧장 걸어갈 수 있으면 된다
			if path.size() >= 2:
				var last: Vector3 = path[path.size() - 2] if path.size() >= 3 else start
				if last.distance_to(spot) < 2.5 and raid.clear_path(last, spot, 0.28):
					ok = true
					break
		if not ok:
			far.append("상자 %s" % [c[0]])
	_check(far.is_empty(), "상자마다 주울 수 있는 곳까지 걸어갈 수 있다 %s" % [far])
	var counts := {}
	for e in MapData.ENEMY_SPAWNS + MapData.WAREHOUSE_ENEMIES + MapData.HOUSE_ENEMIES:
		counts[e[0]] = int(counts.get(e[0], 0)) + 1
	print("  균형: 적 ", counts)


func _test_graphics() -> void:
	Graphics.path = "user://test_settings.cfg"
	if FileAccess.file_exists(Graphics.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Graphics.path))
	Graphics.load_settings()
	_check(not Graphics.low and Graphics.label() == "그래픽: 높음", "PC에서는 처음에 그래픽 높음(휴대폰은 낮음)")
	Graphics.toggle()
	Graphics.low = false
	Graphics.load_settings()
	_check(Graphics.low, "그래픽 낮음이 저장되고 다시 읽힌다")
	await _fresh(Vector2(1050, 750), false)
	var sun: DirectionalLight3D = null
	for c in raid.get_children():
		if c is DirectionalLight3D:
			sun = c
	_check(sun != null and not sun.shadow_enabled, "그래픽 낮음이면 해 그림자를 끈다")
	raid._rain_effect()
	_check(raid._rain_fx.amount == Graphics.RAIN_DROPS_LOW, "그래픽 낮음이면 빗줄기가 줄어든다")
	Graphics.toggle()
	_check(not Graphics.low, "다시 누르면 높음")
	raid.hud.toggle_fps()
	await process_frame
	await process_frame
	_check(Graphics.show_fps and raid.hud._fps_label.visible and raid.hud._fps_label.text.begins_with("화면 속도"),
			"멈춤 창 버튼으로 화면 속도를 켜면 왼쪽 위에 보인다")
	_check(raid.hud._fps_button.text == "화면 속도 숨기기", "켜면 버튼 글이 숨기기로 바뀐다")
	raid.hud.toggle_fps()
	await process_frame
	await process_frame
	_check(not raid.hud._fps_label.visible, "다시 누르면 숨긴다")
	var meshes := raid.find_children("*", "MeshInstance3D", true, false).size()
	print("  그리기 조각 수: ", meshes)
	_check(meshes < 600, "움직이지 않는 조각을 합쳐 판의 조각 수가 600개보다 적다 (%d)" % meshes)
	_check(not Mats.casts_shadow(Mats.box(2, 0.01, 0.3), Mats.color(Color.WHITE))
			and not Mats.casts_shadow(Mats.box(1, 1, 1), Mats.glow(Color.YELLOW))
			and Mats.casts_shadow(Mats.box(1, 1, 1), Mats.color(Color.WHITE)),
			"납작한 판과 빛나는 것은 그림자를 안 그린다(그리기 횟수 줄이기)")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Graphics.path))
	Graphics.path = "user://settings.cfg"
	Graphics._loaded = false


## 이미지→3D 도구가 주는 모양을 흉내 낸 장면: 크기 2배, +Z 가 앞, 바닥에서 떠 있음, 걷기·서 있기 동작
func _fake_imported_scene() -> PackedScene:
	var root_n := Node3D.new()
	root_n.name = "Imported"
	var mi := MeshInstance3D.new()
	mi.name = "BodyMesh"
	var cap := CapsuleMesh.new()
	cap.radius = 0.4
	cap.height = 2.0
	mi.mesh = cap
	mi.position = Vector3(0.3, 1.5, -0.2)
	root_n.add_child(mi)
	mi.owner = root_n
	var nose := MeshInstance3D.new()
	nose.name = "Nose"
	nose.mesh = SphereMesh.new()
	(nose.mesh as SphereMesh).radius = 0.05
	(nose.mesh as SphereMesh).height = 0.1
	nose.position = Vector3(0.3, 2.0, 0.25)  # 앞(+Z)
	root_n.add_child(nose)
	nose.owner = root_n
	var ap := AnimationPlayer.new()
	ap.name = "AnimationPlayer"
	var lib := AnimationLibrary.new()
	for nm in ["Armature|Walk", "Armature|Idle"]:
		var an := Animation.new()
		an.length = 1.0
		var tr := an.add_track(Animation.TYPE_VALUE)
		an.track_set_path(tr, "BodyMesh:rotation:y")
		an.track_insert_key(tr, 0.0, 0.0)
		an.track_insert_key(tr, 1.0, 0.1)
		lib.add_animation(nm, an)
	ap.add_animation_library("", lib)
	root_n.add_child(ap)
	ap.owner = root_n
	var packed := PackedScene.new()
	packed.pack(root_n)
	root_n.free()
	return packed


func _test_mascot() -> void:
	# 주인공 마스코트: 두 발, 두 귀, 장착한 무기 모양
	var m := DogModel.new()
	root.add_child(m)
	await process_frame
	if m.imported:
		_check(m.find_children("*", "Skeleton3D", true, false).size() == 1 and m._walk_anim != ""
				and m._idle_anim != "", "받은 마스코트 모델은 뼈대와 걷기·서 있기 동작이 있다")
		_check(m._hand_slot != null and m._gun.get_parent() == m._hand_slot,
				"받은 모델은 원래 총을 빼고 손 자리에 장착한 총을 쥔다")
	else:
		_check(m._legs.size() == 2 and m._ears.size() == 2, "주인공은 두 발로 서고 귀가 둘이다")
	m.set_weapon("bee_smg")
	await process_frame
	_check(m.weapon_id == "bee_smg" and m._gun.get_child_count() > 0, "장착한 무기에 맞춰 든 총이 바뀐다")
	_check(m._gun.get_child(0).name == "bee_smg", "든 총은 조각한 무기 모델에서 이름이 같은 것을 고른다")
	var ok_all := true
	for w in ["acorn_pistol", "bee_smg", "pinecone_shotgun", "needle_rifle"]:
		m.set_weapon(w)
		ok_all = ok_all and m._gun.get_child(0).name == w
	_check(ok_all, "무기 네 가지 모두 조각한 총 모델이 있다")
	var vc := true
	for mi in m.meshes():
		var mat := mi.material_override as StandardMaterial3D
		vc = vc and mat != null and mat.vertex_color_use_as_albedo
	if not m.imported:
		_check(vc and m.meshes().size() >= 12, "주인공 몸은 조각한 모델이고 털 색을 꼭짓점 색으로 칠한다")
	# 조각 모델(받은 모델이 없을 때 쓰는 것)도 계속 맞는지 따로 본다
	var sc := DogModel.new()
	sc.imported = false
	for c in sc.get_children():
		sc.remove_child(c)
		c.free()
	sc._build_sculpted()
	root.add_child(sc)
	await process_frame
	_check(sc._legs.size() == 2 and sc._ears.size() == 2, "조각 모델(예비)도 두 발로 서고 귀가 둘이다")
	sc.queue_free()
	# 이미지→3D 도구에서 받은 모델 맞추기: 크기·바닥·가운데·앞 방향, 걷기 동작
	var big := _fake_imported_scene()
	var im := DogModel.new()
	im.use_imported(big, 180.0)
	root.add_child(im)
	await process_frame
	var box := AABB()
	var first := true
	for mi in im.get_node("Body/Fit").find_children("*", "MeshInstance3D", true, false):
		var b: AABB = mi.global_transform * mi.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	_check(absf(box.size.y - DogModel.HEIGHT) < 0.02 and absf(box.position.y) < 0.02
			and absf(box.get_center().x) < 0.02 and absf(box.get_center().z) < 0.02,
			"받은 모델은 키 %.2fm, 발은 바닥, 가운데는 원점에 맞춘다" % DogModel.HEIGHT)
	var nose: Node3D = im.find_child("Nose", true, false)
	_check(nose.global_position.z < -0.05, "받은 모델(+Z 가 앞)을 반 바퀴 돌려 게임 앞(-Z)을 보게 한다")
	im.walk = 1.0
	im.animate(0.1)
	_check(im._anim.current_animation == im._walk_anim and im._walk_anim.contains("Walk"),
			"받은 모델에 걷기 동작이 있으면 걸을 때 그것을 튼다")
	im.walk = 0.0
	im.animate(0.1)
	_check(im._anim.current_animation == im._idle_anim, "멈추면 서 있기 동작으로 돌아간다")
	_check(im._gun != null and im._gun.get_child(0).name == im.weapon_id, "받은 모델도 장착한 무기를 든다")
	# 쏘기: 총이 뒤로 튀고, 서 있으면 쏘기 동작, 걷는 중이면 걷기 동작을 지킨다
	var real := DogModel.new()
	root.add_child(real)
	await process_frame
	if real.imported and real._shoot_anim != "":
		real.walk = 0.0
		real.animate(0.05)
		real.shoot()
		real.animate(0.05)
		_check(real._anim.current_animation == real._shoot_anim and real._gun.position.z > real._gun_base.z,
				"서서 쏘면 쏘기 동작이 나오고 총이 뒤로 튄다")
		for i in 20:
			real.animate(0.05)
		_check(real._anim.current_animation == real._idle_anim and real._gun.position.is_equal_approx(real._gun_base),
				"쏘기가 끝나면 서 있기 동작으로 돌아가고 총도 제자리")
		real.walk = 1.0
		real.animate(0.05)
		real.shoot()
		real.animate(0.02)
		_check(real._anim.current_animation == real._run_anim, "뛰면서 쏘면 다리 동작(뛰기)을 그대로 지킨다")
	real.queue_free()
	im.queue_free()
	m.queue_free()
	await _fresh(Vector2(1050, 750), false)
	_check(raid.player.model.weapon_id == raid.player.weapon_id, "판에서 주인공이 장착한 무기를 든다")
