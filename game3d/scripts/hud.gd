class_name Hud
extends CanvasLayer
## 3D 판 화면 글씨와 터치 조작. 화면 크기는 1280x720 기준(가로).
## 왼쪽 아래: 움직이기 막대, 오른쪽: 조준 막대(밀면 쏜다)와 버튼(줍기·구르기·주스·재장전).

var raid: Node
var _draw_layer: Control
var _hp_label: Label
var _info_label: Label
var _timer_label: Label
var _fps_label: Label
var _fps_wait := 0.0
var _fps_button: Button
var _msg_label: Label
var _tip_label: Label
var _extract_label: Label
var _result_panel: PanelContainer
var _result_label: Label
var _msg_left := 0.0
var _pulse := 0.0

# 막대: [손가락 번호(-1=없음), 중심, 손잡이 위치]
var move_stick := {"finger": -1, "center": Vector2.ZERO, "knob": Vector2.ZERO}
var aim_stick := {"finger": -1, "center": Vector2.ZERO, "knob": Vector2.ZERO}
var buttons := {}  # 이름 -> {center, label, visible, finger}
var interact_mode := "pick"  # pick, swap, full


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_draw_layer = Control.new()
	_draw_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_draw_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_draw_layer.draw.connect(_on_draw)
	root.add_child(_draw_layer)
	_hp_label = _label(root, Vector2(24, 16), 24)
	_info_label = _label(root, Vector2(24, 70), 20)
	_timer_label = _label(root, Vector2(0, 12), 36)
	_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer_label.position = Vector2(-80, 12)
	_timer_label.size = Vector2(160, 50)
	_fps_label = _label(root, Vector2(24, 132), 18)
	_fps_label.modulate = Color(0.7, 1, 0.8)
	_msg_label = _label(root, Vector2(0, 0), 26)
	_msg_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_msg_label.position = Vector2(-400, -200)
	_msg_label.size = Vector2(800, 40)
	_tip_label = _label(root, Vector2(0, 0), 26)
	_tip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip_label.size = Vector2(900, 40)
	_tip_label.modulate = Color(1, 0.95, 0.6)
	_extract_label = _label(root, Vector2(0, 0), 26)
	_extract_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_extract_label.position = Vector2(-300, 90)
	_extract_label.size = Vector2(600, 40)
	_extract_label.modulate = Color(0.5, 1, 0.6)
	_build_result(root)
	_build_pause(root)
	buttons = {
		"interact": {"label": "줍기", "visible": false, "finger": -1},
		"dodge": {"label": "구르기", "visible": true, "finger": -1},
		"heal": {"label": "주스", "visible": true, "finger": -1},
		"reload": {"label": "장전", "visible": true, "finger": -1},
		"pause": {"label": "멈춤", "visible": true, "finger": -1},
	}
	if raid:
		raid.message.connect(show_message)
		raid.finished.connect(_on_finished)


func _label(parent: Control, pos: Vector2, size: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _build_result(root: Control) -> void:
	_result_panel = PanelContainer.new()
	_result_panel.position = Vector2(-260, -170)
	_result_panel.size = Vector2(520, 340)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.1, 0.14, 0.92)
	sb.set_corner_radius_all(18)
	sb.set_content_margin_all(24)
	_result_panel.add_theme_stylebox_override("panel", sb)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	_result_panel.add_child(box)
	_result_label = Label.new()
	_result_label.add_theme_font_size_override("font_size", 24)
	_result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_result_label)
	var again := Button.new()
	again.text = "은신처로" if raid and raid.game else "다시 탐험하기"
	again.add_theme_font_size_override("font_size", 26)
	again.custom_minimum_size = Vector2(0, 64)
	again.pressed.connect(_on_continue)
	box.add_child(again)
	_result_panel.visible = false
	root.add_child(_result_panel)


var _pause_panel: PanelContainer
var _pause_main: VBoxContainer
var _pause_confirm: VBoxContainer


## 멈춤 창: 계속하기 / 탐험 포기(한 번 더 묻는다).
func _build_pause(root: Control) -> void:
	_pause_panel = PanelContainer.new()
	_pause_panel.size = Vector2(460, 300)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.1, 0.14, 0.94)
	sb.set_corner_radius_all(18)
	sb.set_content_margin_all(24)
	_pause_panel.add_theme_stylebox_override("panel", sb)
	var stack := VBoxContainer.new()
	_pause_panel.add_child(stack)
	_pause_main = VBoxContainer.new()
	_pause_main.add_theme_constant_override("separation", 14)
	stack.add_child(_pause_main)
	_panel_label(_pause_main, "잠깐 쉬는 중", 32)
	_panel_button(_pause_main, "계속하기", func(): raid.set_paused(false))
	_panel_button(_pause_main, "탐험 포기", func():
		_pause_main.visible = false
		_pause_confirm.visible = true)
	_panel_button(_pause_main, _fps_button_text(), func(): toggle_fps())
	_fps_button = _pause_main.get_child(_pause_main.get_child_count() - 1)
	_pause_confirm = VBoxContainer.new()
	_pause_confirm.add_theme_constant_override("separation", 14)
	stack.add_child(_pause_confirm)
	_panel_label(_pause_confirm, "탐험을 포기할까요?", 28)
	_panel_label(_pause_confirm, "은신처로 돌아가지만 가방 속 물건은 모두 잃어요.", 18)
	_panel_button(_pause_confirm, "포기하기", func(): raid.give_up())
	_panel_button(_pause_confirm, "취소", func():
		_pause_confirm.visible = false
		_pause_main.visible = true)
	_pause_panel.visible = false
	root.add_child(_pause_panel)


func _panel_label(parent: Control, t: String, size: int) -> void:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	parent.add_child(l)


func _panel_button(parent: Control, t: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = t
	b.add_theme_font_size_override("font_size", 24)
	b.custom_minimum_size = Vector2(0, 56)
	b.pressed.connect(cb)
	parent.add_child(b)


func show_pause(on: bool) -> void:
	_pause_panel.visible = on
	_pause_main.visible = true
	_pause_confirm.visible = false


## 모든 손가락을 뗀 것으로 친다(멈출 때).
func release_all() -> void:
	move_stick = {"finger": -1, "center": Vector2.ZERO, "knob": Vector2.ZERO}
	aim_stick = {"finger": -1, "center": Vector2.ZERO, "knob": Vector2.ZERO}
	for name in buttons:
		buttons[name]["finger"] = -1
	if raid and raid.player:
		raid.player.move_input = Vector2.ZERO
		raid.player.aim_input = Vector2.ZERO


func _on_continue() -> void:
	if raid.game:
		raid.game.finish_raid(raid.last_result)
	else:
		get_tree().reload_current_scene()


func _layout() -> Dictionary:
	var s := _draw_layer.size
	var r := GameData.BUTTON_RADIUS
	return {
		"move_home": Vector2(170, s.y - 160),
		"aim_home": Vector2(s.x - 330, s.y - 170),
		"interact": Vector2(s.x - 130, s.y - 300),
		"dodge": Vector2(s.x - 110, s.y - 180),
		"heal": Vector2(s.x - 110, s.y - 70 - r * 0.2),
		"reload": Vector2(s.x - 230, s.y - 70 - r * 0.2),
		"pause": Vector2(s.x / 2 + 150, 40),
		"minimap": Rect2(s.x - 24 - 192, 16, 192, 192 * MapData.SIZE.y / MapData.SIZE.x),
	}


func show_message(text: String, seconds: float) -> void:
	_msg_label.text = text
	_msg_left = seconds


func _process(delta: float) -> void:
	if raid == null or raid.player == null:
		return
	var p = raid.player
	var half := _draw_layer.size / 2
	_timer_label.position = Vector2(half.x - 110, 12)
	_timer_label.size = Vector2(220, 50)
	_timer_label.pivot_offset = Vector2(110, 25)
	_msg_label.position = Vector2(half.x - 400, half.y - 200)
	_tip_label.position = Vector2(half.x - 450, 74)
	var tip: String = raid.tutorial.text()
	_tip_label.text = tip
	_tip_label.visible = tip != "" and not raid.ended
	_tip_label.modulate.a = minf(raid.tutorial.step_time / 0.3, 1.0)
	_extract_label.position = Vector2(half.x - 300, half.y + 90)
	_result_panel.position = half - _result_panel.size / 2
	_pause_panel.position = half - _pause_panel.size / 2
	_pulse += delta
	_msg_left -= delta
	_msg_label.visible = _msg_left > 0
	_hp_label.text = "체력 %d / %d" % [p.hp, p.max_hp]
	var ammo := "장전 중…" if p.is_reloading else "%d / %d" % [p.mag, p.weapon["mag"]]
	_info_label.text = "%s  %s\n가방 %d / %d   주스 %d   물리친 적 %d" % [
		p.weapon["name"], ammo, p.bag.size(), p.bag_slots, p.heals, p.kills]
	var t := int(ceil(raid.time_left))
	_timer_label.text = ("밤 " if raid.night else ("비 " if raid.rain else "")) + "%d:%02d" % [t / 60, t % 60]
	var warn: bool = raid.time_left <= 30.0
	_timer_label.modulate = Color(1, 0.35, 0.3) if warn else Color.WHITE
	_timer_label.scale = Vector2.ONE * (1.0 + (0.08 * abs(sin(_pulse * 6.0)) if warn else 0.0))
	if raid.extract_progress > 0:
		_extract_label.text = "탈출 중… %.1f / %d초" % [raid.extract_progress, int(GameData.EXTRACT_SECONDS)]
		_extract_label.visible = true
	else:
		_extract_label.visible = false
	var near = raid.near_crate
	buttons["interact"]["visible"] = near != null and is_instance_valid(near)
	if buttons["interact"]["visible"]:
		interact_mode = "pick" if near.has_room_for(p) else ("swap" if near.can_swap_better(p) else "full")
		buttons["interact"]["label"] = {"pick": "줍기", "swap": "바꾸기", "full": "가득"}[interact_mode]
	_update_fps(delta)
	_draw_layer.queue_redraw()


## 화면 속도 표시(초당 그림 수와 한 장면 그리기 횟수). 0.5초마다 바꾼다.
func _update_fps(delta: float) -> void:
	_fps_label.visible = Graphics.show_fps
	if not Graphics.show_fps:
		return
	_fps_wait -= delta
	if _fps_wait > 0.0:
		return
	_fps_wait = 0.5
	_fps_label.text = "화면 속도 %d · 그리기 %d" % [Engine.get_frames_per_second(),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))]


func _fps_button_text() -> String:
	return "화면 속도 숨기기" if Graphics.show_fps else "화면 속도 보기"


func toggle_fps() -> void:
	Graphics.toggle_fps()
	_fps_wait = 0.0
	if _fps_button:
		_fps_button.text = _fps_button_text()


func _on_finished(r: Dictionary) -> void:
	var lines := [r["reason"]]
	if r["survived"]:
		var total := 0
		for id in r["items"]:
			total += GameData.item_value(id)
		lines.append("가져온 물건 %d개 · %d코인" % [r["items"].size(), total])
	else:
		lines.append("가방 속 물건 %d개를 잃었어요" % r["lost"])
	var secs := int(r["seconds"])
	lines.append("%d:%02d 걸림 · 물리친 적 %d마리" % [secs / 60, secs % 60, r["kills"]])
	_result_label.text = "\n".join(lines)
	_result_panel.visible = true


# ---------- 터치 ----------

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			touch_down(event.index, event.position)
		else:
			touch_up(event.index)
	elif event is InputEventScreenDrag:
		touch_move(event.index, event.position)


func touch_down(finger: int, pos: Vector2) -> void:
	if raid == null or raid.ended or raid.paused:
		return
	var L := _layout()
	for name in buttons:
		var b: Dictionary = buttons[name]
		if b["visible"] and pos.distance_to(L[name]) <= GameData.BUTTON_RADIUS:
			b["finger"] = finger
			_press(name)
			return
	var s := _draw_layer.size
	if move_stick["finger"] == -1 and pos.x < s.x * GameData.STICK_REGION_WIDTH \
			and pos.y > s.y * GameData.STICK_REGION_TOP:
		move_stick = {"finger": finger, "center": pos, "knob": Vector2.ZERO}
	elif aim_stick["finger"] == -1 and pos.x >= s.x * GameData.STICK_REGION_WIDTH \
			and pos.y > s.y * GameData.STICK_REGION_TOP:
		aim_stick = {"finger": finger, "center": pos, "knob": Vector2.ZERO}


func touch_move(finger: int, pos: Vector2) -> void:
	for st in [move_stick, aim_stick]:
		if st["finger"] == finger:
			var off: Vector2 = pos - st["center"]
			st["knob"] = off.limit_length(GameData.STICK_RADIUS)
	_apply_sticks()


func touch_up(finger: int) -> void:
	for st in [move_stick, aim_stick]:
		if st["finger"] == finger:
			st["finger"] = -1
			st["knob"] = Vector2.ZERO
	for name in buttons:
		if buttons[name]["finger"] == finger:
			buttons[name]["finger"] = -1
	_apply_sticks()


func _apply_sticks() -> void:
	var p = raid.player
	var m: Vector2 = move_stick["knob"] / GameData.STICK_RADIUS
	p.move_input = m if m.length() > GameData.MOVE_DEADZONE else Vector2.ZERO
	var a: Vector2 = aim_stick["knob"] / GameData.STICK_RADIUS
	p.aim_input = a if a.length() > GameData.AIM_DEADZONE else Vector2.ZERO


func _press(name: String) -> void:
	match name:
		"interact":
			raid.interact()
		"dodge":
			raid.player.dodge()
		"heal":
			raid.use_heal()
		"reload":
			raid.player.start_reload()
		"pause":
			raid.set_paused(true)


# ---------- 그리기 ----------

func _on_draw() -> void:
	if raid == null or raid.player == null:
		return
	var L := _layout()
	var c := _draw_layer
	# 체력 막대
	var p = raid.player
	var hp_ratio := float(p.hp) / float(p.max_hp)
	c.draw_rect(Rect2(24, 50, 220, 12), Color(0, 0, 0, 0.5))
	c.draw_rect(Rect2(24, 50, 220 * hp_ratio, 12),
			Color(0.35, 0.85, 0.4) if hp_ratio > 0.35 else Color(0.95, 0.35, 0.3))
	# 탈출 진행
	if raid.extract_progress > 0:
		var w := 300.0
		var x := c.size.x / 2 - w / 2
		c.draw_rect(Rect2(x, c.size.y / 2 + 136, w, 10), Color(0, 0, 0, 0.5))
		c.draw_rect(Rect2(x, c.size.y / 2 + 136, w * raid.extract_progress / GameData.EXTRACT_SECONDS, 10),
				Color(0.4, 1, 0.5))
	_draw_minimap(L["minimap"])
	_draw_exit_arrow()
	if raid.ended or raid.paused:
		return
	# 막대
	for pair in [[move_stick, L["move_home"]], [aim_stick, L["aim_home"]]]:
		var st: Dictionary = pair[0]
		var center: Vector2 = st["center"] if st["finger"] != -1 else pair[1]
		var a := 0.6 if st["finger"] != -1 else 0.3
		c.draw_circle(center, GameData.STICK_RADIUS, Color(1, 1, 1, 0.1 * a / 0.3))
		c.draw_arc(center, GameData.STICK_RADIUS, 0, TAU, 48, Color(1, 1, 1, a), 3)
		c.draw_circle(center + st["knob"], GameData.STICK_RADIUS * 0.4, Color(1, 1, 1, a))
	# 버튼
	var font := ThemeDB.fallback_font
	for name in buttons:
		var b: Dictionary = buttons[name]
		if not b["visible"]:
			continue
		var pos: Vector2 = L[name]
		var col := Color(1, 0.9, 0.3, 0.35) if name == "interact" else Color(1, 1, 1, 0.18)
		if name == "interact" and interact_mode == "full":
			col = Color(0.7, 0.7, 0.7, 0.25)
		if b["finger"] != -1:
			col.a += 0.25
		c.draw_circle(pos, GameData.BUTTON_RADIUS, col)
		c.draw_arc(pos, GameData.BUTTON_RADIUS, 0, TAU, 40, Color(1, 1, 1, 0.55), 3)
		var label: String = b["label"]
		var size := 22
		var tw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		c.draw_string_outline(font, pos + Vector2(-tw / 2, 8), label, HORIZONTAL_ALIGNMENT_LEFT, -1,
				size, 6, Color(0, 0, 0, 0.8))
		c.draw_string(font, pos + Vector2(-tw / 2, 8), label, HORIZONTAL_ALIGNMENT_LEFT, -1, size)


func _draw_minimap(r: Rect2) -> void:
	var c := _draw_layer
	var k := r.size.x / MapData.SIZE.x
	c.draw_rect(r, Color(0.08, 0.1, 0.08, 0.7))
	for road in MapData.ROADS:
		c.draw_rect(Rect2(r.position + road.position * k, road.size * k), Color(0.5, 0.47, 0.4, 0.6))
	for b in MapData.BUILDINGS:
		c.draw_rect(Rect2(r.position + b.position * k, b.size * k), Color(0.75, 0.7, 0.62, 0.85))
	for e in MapData.EXTRACTS:
		c.draw_circle(r.position + e * k, 5, Color(0.4, 1, 0.5))
	var p = raid.player
	var pp := r.position + Vector2(p.position.x, p.position.z) * MapData.PX * k
	c.draw_circle(pp, 4.5, Color(1, 0.85, 0.3))
	c.draw_line(pp, pp + Vector2(p.facing.x, p.facing.z) * 10, Color(1, 0.85, 0.3), 2)
	c.draw_rect(r, Color(1, 1, 1, 0.5), false, 2)


## 가장 가까운 탈출 지점이 화면 밖이면 가장자리에 초록 화살표.
func _draw_exit_arrow() -> void:
	var cam: Camera3D = raid.cam
	var target: Vector3 = raid.nearest_extract()
	var c := _draw_layer
	var screen := cam.unproject_position(target)
	var vp := c.size
	var margin := 60.0
	var inside := Rect2(Vector2(margin, margin), vp - Vector2(margin, margin) * 2)
	if inside.has_point(screen) and not cam.is_position_behind(target):
		return
	var center := vp / 2
	var dir := (screen - center).normalized()
	if cam.is_position_behind(target):
		dir = -dir
	var half := vp / 2 - Vector2(margin, margin)
	var t := minf(half.x / maxf(absf(dir.x), 0.001), half.y / maxf(absf(dir.y), 0.001))
	var tip := center + dir * t
	var side := Vector2(-dir.y, dir.x)
	var pts := PackedVector2Array([tip + dir * 18, tip - dir * 10 + side * 14, tip - dir * 10 - side * 14])
	c.draw_colored_polygon(pts, Color(0.4, 1, 0.5, 0.9))
	var d := target.distance_to(raid.player.position)
	var font := ThemeDB.fallback_font
	c.draw_string_outline(font, tip - dir * 40 + Vector2(-20, 6), "%dm" % int(d), HORIZONTAL_ALIGNMENT_LEFT,
			-1, 18, 5, Color(0, 0, 0, 0.8))
	c.draw_string(font, tip - dir * 40 + Vector2(-20, 6), "%dm" % int(d), HORIZONTAL_ALIGNMENT_LEFT, -1, 18,
			Color(0.6, 1, 0.7))
