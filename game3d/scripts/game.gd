extends Node
## 게임 흐름: 은신처 ↔ 탐험. Flutter 판 game_controller.dart 와 같은 규칙.
## 판 도중 앱이 꺼지면 다음에 켤 때 그 판을 실패로 처리한다(가방을 잃음).

var progress: GameProgress
var last_result := {}
var new_record := false
var message := ""
var next_weather := "day"  ## 다음 판 날씨(은신처에 미리 보여 준다)
var _rng := RandomNumberGenerator.new()
var _screen: Node


func _ready() -> void:
	var shot := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			shot = a.substr(7)
		elif a == "--demo":
			# 확인용 사진: 실제 저장 파일은 건드리지 않는다
			SaveService.path = "user://demo.json"
			Graphics.path = "user://demo-settings.cfg"
			Graphics.low = false
			Graphics._loaded = true
	_rng.randomize()
	next_weather = GameData.roll_weather(_rng)
	progress = SaveService.load_progress()
	if SaveService.path == "user://demo.json":
		progress = GameProgress.new()
		progress.coins = 230
		progress.stash = {"can": 2, "gear": 1, "gold_acorn": 1, "cloth": 3}
		progress.upgrades["bag"] = 1
		progress.best_haul_value = 212
		progress.fastest_escape_seconds = 154
		last_result = {"survived": true, "reason": "탈출 성공", "items": ["gold_acorn", "gear", "can"],
				"kills": 4, "seconds": 154.0, "lost": 0}
		new_record = true
		next_weather = "day"
	if shot != "":
		if "--title" in OS.get_cmdline_user_args():
			show_title()
		elif "--help" in OS.get_cmdline_user_args():
			show_hideout()
			_screen._help.visible = true
		else:
			show_hideout()
		for i in 8:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(shot)
		print("saved ", shot)
		get_tree().quit()
		return
	Sounds.apply(progress)
	if progress.active_raid_items != null:
		var lost: int = progress.active_raid_items
		finish_raid({"survived": false, "reason": "탐험 도중 앱이 꺼짐", "items": [], "kills": 0,
				"seconds": 0.0, "lost": lost})
	show_title()


func _swap(n: Node) -> void:
	if _screen:
		_screen.queue_free()
	_screen = n
	add_child(n)


func show_title() -> void:
	var t := TitleScreen.new()
	t.game = self
	_swap(t)


func show_hideout() -> void:
	var h := Hideout.new()
	h.game = self
	_swap(h)


func start_raid() -> void:
	message = ""
	progress.active_raid_items = 0
	SaveService.save_progress(progress)
	var r: Node = load("res://raid.tscn").instantiate()
	r.game = self
	r.progress = progress
	r.weather = next_weather
	_swap(r)


func update_raid_items(count: int) -> void:
	if progress.active_raid_items == null:
		return
	progress.active_raid_items = count
	SaveService.save_progress(progress)


func finish_raid(r: Dictionary) -> void:
	progress.active_raid_items = null
	progress.raids_played += 1
	next_weather = GameData.roll_weather(_rng)
	new_record = false
	if r["survived"]:
		progress.raids_survived += 1
		var haul := 0
		for id in r["items"]:
			progress.stash[id] = int(progress.stash.get(id, 0)) + 1
			haul += GameData.item_value(id)
		new_record = progress.record_escape(haul, int(round(r["seconds"])))
	last_result = r
	SaveService.save_progress(progress)
	show_hideout()


func sell_all() -> void:
	var total := progress.stash_value()
	progress.coins += total
	progress.stash.clear()
	message = "%d코인을 벌었어요." % total
	SaveService.save_progress(progress)


func try_upgrade(key: String) -> void:
	var cost := progress.upgrade_cost(key)
	if cost < 0:
		return
	if progress.coins < cost:
		message = "코인이 모자라요."
		return
	progress.coins -= cost
	progress.upgrades[key] = progress.upgrade_level(key) + 1
	message = "%s을(를) 올렸어요." % GameData.UPGRADES[key][0]
	SaveService.save_progress(progress)


func equip_weapon(id: String) -> void:
	if not progress.is_weapon_unlocked(id):
		return
	progress.equipped_weapon = id
	message = "%s을(를) 장착했어요." % GameData.WEAPONS[id]["name"]
	SaveService.save_progress(progress)


## 그래픽 높음/낮음을 바꾼다(다음 화면부터 적용, 은신처는 바로 다시 그린다).
func toggle_graphics() -> void:
	Graphics.toggle()
	message = "그래픽을 %s으로 바꿨어요. 끊기면 낮음을 써 보세요." % ("낮음" if Graphics.low else "높음")
	show_hideout()


func toggle_sound() -> void:
	progress.cycle_sound()
	Sounds.apply(progress)
	message = ("소리를 %s 했어요." % GameProgress.SOUND_LEVEL_NAMES[progress.sound_level]) \
			if progress.sound_on else "소리를 껐어요."
	SaveService.save_progress(progress)


func reset_save() -> void:
	progress = GameProgress.new()
	Sounds.apply(progress)
	last_result = {}
	message = "처음부터 다시 시작해요."
	SaveService.save_progress(progress)


static func clock(seconds: int) -> String:
	var s := clampi(seconds, 0, 5999)
	return "%d:%02d" % [s / 60, s % 60]


func result_text() -> String:
	if last_result.is_empty():
		return "상자를 뒤져 물건을 모으고, 초록 원에서 탈출하면 물건을 가져올 수 있어요."
	if last_result["survived"]:
		return "지난 탐험: 탈출 성공! 새 기록!" if new_record else "지난 탐험: 탈출 성공!"
	return "지난 탐험: %s. 가방 속 물건 %d개를 잃었어요." % [last_result["reason"], last_result["lost"]]


func result_stats() -> String:
	if last_result.is_empty():
		return ""
	var parts := ["%s 걸림" % clock(int(round(last_result["seconds"]))), "물리친 적 %d마리" % last_result["kills"]]
	if last_result["survived"]:
		var v := 0
		for id in last_result["items"]:
			v += GameData.item_value(id)
		parts.append("물건 %d개 %d코인" % [last_result["items"].size(), v])
	return " · ".join(parts)


func record_text() -> String:
	var parts := []
	if progress.best_haul_value > 0:
		parts.append("한 판 최고 %d코인" % progress.best_haul_value)
	if progress.fastest_escape_seconds > 0:
		parts.append("가장 빠른 탈출 %s" % clock(progress.fastest_escape_seconds))
	return "" if parts.is_empty() else "최고 기록: " + " · ".join(parts)
