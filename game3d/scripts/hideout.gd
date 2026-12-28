class_name Hideout
extends Node3D
## 은신처: 왼쪽은 강아지가 쉬는 3D 방, 오른쪽은 보관함·팔기·시설·무기·탐험 출발.

const GOLD := Color(1, 0.85, 0.35)
const PANEL := Color(0.16, 0.15, 0.2, 0.93)

var game: Node
var _weather: Label
var dog: DogModel
var _ui: Control
var _list: VBoxContainer
var _msg: Label
var _help: PanelContainer


func _ready() -> void:
	_room()
	_build_ui()
	refresh()


# ---------- 3D 방 ----------

func _room() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.07, 0.07, 0.1)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.5, 0.6)
	env.ambient_light_energy = 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = Graphics.shadows()
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var wood := Color(0.52, 0.36, 0.24)
	var wall := Color(0.55, 0.5, 0.45)
	Mats.part(self, Mats.box(8, 0.1, 6), Mats.color(wood), Vector3(0, -0.05, 0))
	for i in 8:  # 마루 줄
		Mats.part(self, Mats.box(8, 0.005, 0.03), Mats.color(wood.darkened(0.3)), Vector3(0, 0.003, -2.6 + i * 0.75))
	Mats.part(self, Mats.box(8, 3, 0.2), Mats.color(wall), Vector3(0, 1.5, -3))
	Mats.part(self, Mats.box(0.2, 3, 6), Mats.color(wall.darkened(0.1)), Vector3(-4, 1.5, 0))
	Mats.part(self, Mats.box(0.2, 3, 6), Mats.color(wall.darkened(0.2)), Vector3(4, 1.5, 0))
	Mats.part(self, Mats.box(4, 3, 0.2), Mats.color(wall), Vector3(6, 1.5, -3))
	Mats.part(self, Mats.box(8, 0.3, 0.22), Mats.color(wall.darkened(0.35)), Vector3(0, 0.15, -2.88))
	# 둥근 깔개
	Mats.part(self, Mats.cylinder(1.3, 1.3, 0.02, 32), Mats.color(Color(0.62, 0.25, 0.22)), Vector3(0, 0.01, 0.2))
	Mats.part(self, Mats.cylinder(0.9, 0.9, 0.025, 32), Mats.color(Color(0.85, 0.65, 0.35)), Vector3(0, 0.012, 0.2))
	# 침낭과 베개(체력 시설)
	Mats.part(self, Mats.box(1.0, 0.2, 2.0), Mats.color(Color(0.3, 0.45, 0.55)), Vector3(-3.0, 0.1, -1.6))
	Mats.part(self, Mats.box(0.8, 0.15, 0.4), Mats.color(Color(0.9, 0.88, 0.8)), Vector3(-3.0, 0.25, -2.4))
	# 작업대(무기 시설)
	Mats.part(self, Mats.box(1.6, 0.1, 0.7), Mats.color(wood.darkened(0.2)), Vector3(1.6, 0.85, -2.5))
	for x in [0.9, 2.3]:
		Mats.part(self, Mats.box(0.1, 0.85, 0.6), Mats.color(wood.darkened(0.4)), Vector3(x, 0.42, -2.5))
	Mats.part(self, Mats.box(0.5, 0.12, 0.2), Mats.color(Color(0.35, 0.35, 0.38), 0.4, 0.6), Vector3(1.3, 0.96, -2.5))
	Mats.part(self, Mats.cylinder(0.08, 0.08, 0.2), Mats.color(Color(0.62, 0.42, 0.2)), Vector3(2.0, 1.0, -2.45))
	# 보관함 선반과 상자들
	for y in [0.6, 1.3, 2.0]:
		Mats.part(self, Mats.box(0.5, 0.06, 2.2), Mats.color(wood.darkened(0.25)), Vector3(-3.6, y, 0.6))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for y in [0.6, 1.3, 2.0]:
		for z in [-0.2, 0.4, 1.0, 1.5]:
			if rng.randf() < 0.75:
				var sz := 0.3 + rng.randf() * 0.12
				Mats.part(self, Mats.box(sz, sz, sz), Mats.color(Color(0.72, 0.55, 0.36).darkened(rng.randf() * 0.2)),
						Vector3(-3.6, y + 0.03 + sz / 2, z), Vector3(0, rng.randf_range(-15, 15), 0))
	# 벽에 걸린 지도와 전등
	Mats.part(self, Mats.box(1.4, 0.9, 0.03), Mats.color(Color(0.85, 0.8, 0.6)), Vector3(-0.6, 1.9, -2.88))
	Mats.part(self, Mats.box(0.3, 0.3, 0.035), Mats.glow(Color(0.35, 1, 0.5), 0.8), Vector3(-0.2, 2.1, -2.87))
	Mats.part(self, Mats.sphere(0.12), Mats.glow(Color(1, 0.85, 0.55), 3.0), Vector3(0.3, 2.6, -0.5))
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1, 0.8, 0.55)
	lamp.light_energy = 2.2
	lamp.omni_range = 7.0
	lamp.shadow_enabled = Graphics.shadows()
	lamp.position = Vector3(0.3, 2.4, -0.5)
	add_child(lamp)
	dog = DogModel.new()
	if game != null and game.progress != null:
		dog.set_weapon(game.progress.equipped_weapon)
	dog.position = Vector3(0, 0, 0.2)
	dog.rotation_degrees.y = 200
	add_child(dog)
	var cam := Camera3D.new()
	cam.fov = 45
	cam.position = Vector3(2.4, 3.2, 4.6)
	add_child(cam)
	cam.look_at(Vector3(1.4, 0.5, -0.3))


# ---------- 화면 ----------

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_ui)
	var panel := PanelContainer.new()
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -560
	panel.offset_right = -16
	panel.offset_top = 16
	panel.offset_bottom = -16
	var sb := StyleBoxFlat.new()
	sb.bg_color = PANEL
	sb.set_corner_radius_all(16)
	sb.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", sb)
	_ui.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_list)
	_weather = _text(col, "", 18, Color(0.75, 0.85, 1.0))
	_msg = _text(col, "", 18, GOLD)
	var go := _button(col, "탐험 떠나기", 30, func(): game.start_raid())
	go.custom_minimum_size = Vector2(0, 72)
	var gsb := StyleBoxFlat.new()
	gsb.bg_color = Color(0.25, 0.6, 0.35)
	gsb.set_corner_radius_all(12)
	go.add_theme_stylebox_override("normal", gsb)
	# 왼쪽 위 제목
	var title := _text(_ui, "털뭉치 탐험대 은신처", 30, Color.WHITE)
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	title.position = Vector2(24, 18)
	_build_help()


## 도움말 창: 조작, 규칙, 잃는 것과 남는 것, 화면 표시.
func _build_help() -> void:
	_help = PanelContainer.new()
	_help.anchor_right = 1.0
	_help.anchor_bottom = 1.0
	_help.offset_left = 60
	_help.offset_right = -60
	_help.offset_top = 40
	_help.offset_bottom = -40
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.1, 0.14, 0.97)
	sb.set_corner_radius_all(18)
	sb.set_content_margin_all(24)
	_help.add_theme_stylebox_override("panel", sb)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	_help.add_child(col)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 6)
	scroll.add_child(body)
	_text(body, "도움말", 30, GOLD)
	for sec in HelpData.sections():
		_text(body, sec[0], 22, Color(0.6, 0.85, 1))
		for line in sec[1]:
			_text(body, "· " + line, 18)
	var close := Button.new()
	close.text = "닫기"
	close.add_theme_font_size_override("font_size", 22)
	close.custom_minimum_size = Vector2(0, 56)
	close.pressed.connect(func(): _help.visible = false)
	col.add_child(close)
	_help.visible = false
	_ui.add_child(_help)


func _text(parent: Node, t: String, size: int, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 6)
	parent.add_child(l)
	return l


func _button(parent: Node, t: String, size: int, cb: Callable, enabled := true) -> Button:
	var b := Button.new()
	b.text = t
	b.disabled = not enabled
	b.add_theme_font_size_override("font_size", size)
	b.custom_minimum_size = Vector2(0, 48)
	b.pressed.connect(func():
		cb.call()
		refresh())
	parent.add_child(b)
	return b


func _row(label: String, size: int, btn_text: String, cb: Callable, enabled := true) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_list.add_child(row)
	var l := _text(row, label, size)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var b := _button(row, btn_text, 18, cb, enabled)
	b.custom_minimum_size = Vector2(150, 46)


func refresh() -> void:
	if game == null:
		return
	for c in _list.get_children():
		c.queue_free()
	var p: GameProgress = game.progress
	_text(_list, "코인 %d" % p.coins, 28, GOLD)
	_text(_list, game.result_text(), 18)
	var stats: String = game.result_stats()
	if stats != "":
		_text(_list, stats, 16, Color(0.8, 0.8, 0.85))
	var rec: String = game.record_text()
	if rec != "":
		_text(_list, rec, 16, Color(0.8, 0.8, 0.85))
	_list.add_child(HSeparator.new())
	_text(_list, "보관함 %d개 · %d코인어치" % [p.stash_count(), p.stash_value()], 22)
	var ids := p.stash.keys()
	ids.sort()
	for id in ids:
		_text(_list, "  %s × %d" % [GameData.item_name(id), p.stash[id]], 18, GameData.item_color(id))
	if p.stash_count() > 0:
		_button(_list, "모두 팔기 (+%d코인)" % p.stash_value(), 20, func(): game.sell_all())
	_list.add_child(HSeparator.new())
	_text(_list, "시설", 22)
	for key in GameData.UPGRADE_KEYS:
		var u: Array = GameData.UPGRADES[key]
		var lv := p.upgrade_level(key)
		var cost := p.upgrade_cost(key)
		var now: int = u[2][lv]
		var label := "%s %d단계 · %s %d" % [u[0], lv + 1, u[1], now]
		if cost < 0:
			_row(label, 18, "끝까지 올림", func(): pass, false)
		else:
			_row(label + " → %d" % u[2][lv + 1], 18, "올리기 %d코인" % cost,
					func(): game.try_upgrade(key), p.coins >= cost)
	_list.add_child(HSeparator.new())
	_text(_list, "무기", 22)
	for wid in GameData.WEAPONS:
		var w: Dictionary = GameData.WEAPONS[wid]
		var info := "%s · 초당 피해 %d · 탄창 %d · %s" % [w["name"], roundi(GameData.sustained_dps(w)),
				w["mag"], GameData.range_label(w)]
		if p.equipped_weapon == wid:
			_row(info, 18, "장착 중", func(): pass, false)
		elif p.is_weapon_unlocked(wid):
			_row(info, 18, "장착", func(): game.equip_weapon(wid))
		else:
			_row(info, 18, "작업대 %d단계" % (int(w["unlock_workbench"]) + 1), func(): pass, false)
	_list.add_child(HSeparator.new())
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 10)
	_list.add_child(bottom)
	_button(bottom, p.sound_label(), 18, func(): game.toggle_sound()).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(bottom, Graphics.label(), 18, func(): game.toggle_graphics()).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(bottom, "도움말", 18, func(): _help.visible = true).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(bottom, "처음부터", 18, func(): game.reset_save()).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_msg.text = game.message
	_weather.text = "다음 탐험 날씨: " + String(GameData.WEATHER_LABELS.get(game.next_weather, "노을 진 저녁"))
