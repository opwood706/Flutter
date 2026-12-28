class_name TitleScreen
extends Node3D
## 첫 화면. 해 질 녘 마을 길에 주인공 마스코트가 서 있고, 제목과 "시작하기" 버튼.

var game: Node
var dog: DogModel


func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.12, 0.1, 0.16)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.5, 0.72)
	env.ambient_light_energy = 0.4
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = Graphics.shadows()
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1, 0.7, 0.45)
	sun.light_energy = 0.9
	sun.rotation_degrees = Vector3(-25, -60, 0)
	sun.shadow_enabled = Graphics.shadows()
	add_child(sun)
	Mats.part(self, Mats.box(30, 0.1, 30), Mats.color(WorldBuilder.GROUND, 1.0), Vector3(0, -0.05, 0))
	Mats.part(self, Mats.box(30, 0.02, 2.2), Mats.color(WorldBuilder.ROAD, 0.95), Vector3(0, 0.01, 0))
	for i in 8:
		Mats.part(self, Mats.box(0.8, 0.01, 0.08), Mats.color(Color(0.85, 0.8, 0.6)), Vector3(-7 + i * 2, 0.025, 0))
	# 뒤쪽 집 두 채와 상자 더미
	for spec in [[Vector3(-3.5, 0, -4.5), Color(0.78, 0.69, 0.55)], [Vector3(2.8, 0, -5.0), Color(0.62, 0.5, 0.42)]]:
		var base: Vector3 = spec[0]
		Mats.part(self, Mats.box(4, 3, 3), Mats.color(spec[1]), base + Vector3(0, 1.5, 0))
		Mats.part(self, Mats.box(4.5, 0.22, 3.5), Mats.color(Color(0.45, 0.24, 0.2)), base + Vector3(0, 3.1, 0))
		Mats.part(self, Mats.box(0.7, 0.6, 0.04), Mats.glow(Color(1, 0.78, 0.4), 1.5), base + Vector3(-0.8, 1.8, 1.52))
		Mats.part(self, Mats.box(0.7, 0.6, 0.04), Mats.glow(Color(1, 0.78, 0.4), 1.5), base + Vector3(0.9, 1.8, 1.52))
	for p in [Vector3(-1.6, 0, -1.6), Vector3(1.4, 0, -1.8)]:
		for k in 3:
			Mats.part(self, Mats.box(0.45, 0.4, 0.45), Mats.color(WorldBuilder.CARDBOARD.darkened(k * 0.08)),
					p + Vector3((k - 1) * 0.48, 0.2, 0), Vector3(0, k * 9 - 9, 0))
		Mats.part(self, Mats.box(0.45, 0.4, 0.45), Mats.color(WorldBuilder.CARDBOARD), p + Vector3(0.2, 0.6, 0))
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1, 0.8, 0.5)
	lamp.light_energy = 1.5
	lamp.omni_range = 5
	lamp.position = Vector3(1.2, 2.2, 1.0)
	add_child(lamp)
	dog = DogModel.new()
	dog.rotation_degrees.y = 160
	dog.walk = 0.0
	add_child(dog)
	var cam := Camera3D.new()
	cam.fov = 40
	cam.position = Vector3(0.9, 1.4, 3.0)
	add_child(cam)
	cam.look_at(Vector3(0.9, 0.7, 0))
	var args := OS.get_cmdline_user_args()
	if "--icon" in args:
		# 앱 아이콘: 주인공 얼굴을 가까이, 따뜻한 단색 배경
		env.background_color = Color(0.55, 0.3, 0.12)
		env.glow_enabled = false
		env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		for c in get_children():
			if c is MeshInstance3D:
				c.visible = false
		dog.rotation_degrees.y = 180
		cam.fov = 34
		cam.position = Vector3(0, 0.98, 1.75)
		cam.look_at(Vector3(0, 0.82, 0))
		return
	if "--feature" in args:
		# 스토어 대표 그림(1024x500): 버튼 없이 제목만
		cam.position = Vector3(0.6, 1.3, 3.2)
		cam.look_at(Vector3(0.6, 0.8, 0))
		_ui(false, 110)
		return
	_ui()


func _ui(with_button := true, title_size := 72) -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)
	var box := VBoxContainer.new()
	box.anchor_left = 0.5
	box.anchor_right = 1.0
	box.anchor_top = 0.0
	box.anchor_bottom = 1.0
	box.offset_left = 20
	box.offset_right = -60
	box.offset_top = 120
	box.offset_bottom = -60
	box.add_theme_constant_override("separation", 16)
	root.add_child(box)
	var title := _label(box, "털뭉치 탐험대", title_size, Color(1, 0.86, 0.45))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sub := _label(box, "강변 마을에서 물건을 챙겨 5분 안에 탈출하세요", 22, Color.WHITE)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(spacer)
	var start := Button.new()
	start.text = "시작하기"
	start.add_theme_font_size_override("font_size", 34)
	start.custom_minimum_size = Vector2(0, 84)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.25, 0.6, 0.35)
	sb.set_corner_radius_all(16)
	start.add_theme_stylebox_override("normal", sb)
	start.pressed.connect(func(): game.show_hideout())
	if with_button:
		box.add_child(start)


func _label(parent: Node, t: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 10)
	parent.add_child(l)
	return l
