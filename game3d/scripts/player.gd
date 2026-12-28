class_name Player3D
extends CharacterBody3D
## 강아지 주인공. Flutter 판 player.dart 와 같은 규칙: 걷기, 조준하면 쏘기, 탄창·재장전, 구르기(무적).
## PC: WASD·화살표 걷기, 마우스로 조준, 왼쪽 버튼이나 스페이스로 쏘기, R 재장전, 왼쪽 Shift 구르기.

var raid: Node
var model: DogModel
var weapon_id := GameData.DEFAULT_WEAPON
var weapon: Dictionary
var max_hp := GameData.PLAYER_HP
var hp := GameData.PLAYER_HP
var mag := 0
var alive := true
var kills := 0
var bag: Array[String] = []
var bag_slots := GameData.BAG_SLOTS
var heals := GameData.HEAL_START

var move_input := Vector2.ZERO  ## 터치 막대(-1~1). 0이면 키보드를 읽는다.
var aim_input := Vector2.ZERO  ## 터치 조준 막대. 0이면 마우스를 읽는다.
var facing := Vector3(0, 0, -1)

var _fire_cd := 0.0
var _reload_left := 0.0
var _dodge_left := 0.0
var _dodge_cd := 0.0
var _dodge_dir := Vector3(0, 0, -1)
var _hurt := 0.0
var _rng := RandomNumberGenerator.new()
var _muzzle: OmniLight3D
var _flash_mat: StandardMaterial3D


func _ready() -> void:
	_rng.randomize()
	weapon = GameData.WEAPONS[weapon_id]
	mag = weapon["mag"]
	collision_layer = 2
	collision_mask = 1 | 4
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = GameData.PLAYER_RADIUS
	cap.height = 0.9
	shape.shape = cap
	shape.position.y = 0.45
	add_child(shape)
	model = DogModel.new()
	model.set_weapon(weapon_id)
	add_child(model)
	_muzzle = OmniLight3D.new()
	_muzzle.light_color = Color(1.0, 0.8, 0.4)
	_muzzle.omni_range = 3.0
	_muzzle.light_energy = 0.0
	_muzzle.position = Vector3(0.0, 0.48, -0.6)
	model.add_child(_muzzle)
	_flash_mat = Mats.glow(Color(1, 0.3, 0.3), 1.0)


var is_reloading: bool:
	get: return _reload_left > 0
var is_dodging: bool:
	get: return _dodge_left > 0


func _physics_process(delta: float) -> void:
	if not alive:
		return
	_read_keys()
	tick(delta)


func _read_keys() -> void:
	if move_input == Vector2.ZERO:
		var k := Vector2(
			float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))
				- float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
			float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))
				- float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
		_key_move = k
	if Input.is_physical_key_pressed(KEY_R):
		start_reload()
	if Input.is_physical_key_pressed(KEY_SHIFT):
		dodge()
	var e_now := Input.is_physical_key_pressed(KEY_E) or Input.is_physical_key_pressed(KEY_F)
	if e_now and not _e_was and raid:
		raid.interact()
	_e_was = e_now
	var q_now := Input.is_physical_key_pressed(KEY_Q)
	if q_now and not _q_was and raid:
		raid.use_heal()
	_q_was = q_now
	_key_fire = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) \
			or Input.is_physical_key_pressed(KEY_SPACE)


var _key_move := Vector2.ZERO
var _e_was := false
var _q_was := false
var _key_fire := false


func tick(delta: float) -> void:
	_fire_cd = maxf(_fire_cd - delta, 0)
	_dodge_cd = maxf(_dodge_cd - delta, 0)
	if _hurt > 0:
		_hurt -= delta
		if _hurt <= 0:
			_set_flash(false)
	_muzzle.light_energy = maxf(_muzzle.light_energy - delta * 40.0, 0)
	if _reload_left > 0:
		_reload_left -= delta
		if _reload_left <= 0:
			_reload_left = 0
			mag = weapon["mag"]
			Sounds.play(Sounds.RELOAD, 0.6)

	var dir := move_input if move_input != Vector2.ZERO else _key_move
	if dir.length() > 1.0:
		dir = dir.normalized()
	var move := Vector3(dir.x, 0, dir.y)
	if _dodge_left > 0:
		_dodge_left -= delta
		velocity = _dodge_dir * GameData.DODGE_SPEED
	else:
		velocity = move * GameData.PLAYER_SPEED
	move_and_slide()
	position.y = 0
	model.walk = move_toward(model.walk, 0.0 if _dodge_left > 0 else clampf(dir.length(), 0, 1), 0.15)
	_last_move = move

	# 조준: 터치 막대가 있으면 그것, 없으면 마우스 방향(누르고 있을 때만 쏜다)
	var aim := Vector3.ZERO
	var firing := false
	if aim_input.length() > 0.35:
		aim = Vector3(aim_input.x, 0, aim_input.y).normalized()
		firing = true
	else:
		var m = raid.mouse_ground() if raid else null
		if m != null:
			var to: Vector3 = m - position
			to.y = 0
			if to.length() > 0.2:
				aim = to.normalized()
		firing = _key_fire
		if aim == Vector3.ZERO and firing:
			aim = facing
	if aim != Vector3.ZERO:
		face(aim)
		if firing:
			try_fire()
	elif move.length() > 0.1:
		face(move)


var _last_move := Vector3.ZERO


## 바라볼 방향(땅 위 벡터)으로 몸을 돌린다.
func face(d: Vector3) -> void:
	facing = Vector3(d.x, 0, d.z).normalized()
	model.rotation.y = atan2(-facing.x, -facing.z)


func try_fire() -> bool:
	if _fire_cd > 0 or is_reloading or is_dodging or not alive:
		return false
	if mag <= 0:
		start_reload()
		return false
	mag -= 1
	_fire_cd = weapon["fire_interval"]
	_muzzle.light_energy = 3.0
	model.shoot()
	Sounds.play(Sounds.SHOOT, 0.5)
	if raid:
		raid.shake(0.06)
	var spread: float = deg_to_rad(weapon["spread_deg"])
	var base := atan2(facing.z, facing.x)
	# 마스코트가 든 총의 옆 위치만큼 옮겨 총 끝에서 쏜다
	var side := Vector3(-facing.z, 0, facing.x)
	var muzzle_pos := position + facing * 0.55 + side * model.muzzle_side()
	for i in int(weapon["pellets"]):
		var a := base + _rng.randf_range(-1.0, 1.0) * spread
		raid.spawn_bullet(muzzle_pos, Vector3(cos(a), 0, sin(a)), weapon["bullet_speed"],
				weapon["damage"], weapon["range"], true)
	if mag == 0:
		start_reload()
	return true


func start_reload() -> void:
	if not alive or is_reloading or mag >= int(weapon["mag"]):
		return
	_reload_left = weapon["reload"]


func dodge() -> void:
	if not alive or _dodge_cd > 0:
		return
	_dodge_dir = _last_move.normalized() if _last_move.length() > 0.1 else facing
	_dodge_left = GameData.DODGE_TIME
	_dodge_cd = GameData.DODGE_COOLDOWN
	Sounds.play(Sounds.DODGE, 0.5)


func take_damage(amount: int) -> void:
	if not alive or is_dodging:
		return  # 구르는 동안은 무적
	hp = maxi(hp - amount, 0)
	_hurt = 0.15
	Sounds.play(Sounds.HURT, 0.8)
	if raid:
		raid.shake(0.25)
	_set_flash(true)
	if hp == 0:
		alive = false
		_set_flash(false)
		var tw := create_tween()
		tw.tween_property(model, "rotation:z", PI / 2, 0.3)
		if raid:
			raid.on_player_died()


var is_bag_full: bool:
	get: return bag.size() >= bag_slots


func can_carry(id: String) -> bool:
	return heals < GameData.HEAL_MAX_CARRY if id == GameData.HEAL_ID else not is_bag_full


func add_to_bag(id: String) -> bool:
	if id == GameData.HEAL_ID:
		if heals >= GameData.HEAL_MAX_CARRY:
			return false
		heals += 1
		return true
	if is_bag_full:
		return false
	bag.append(id)
	return true


func use_heal() -> bool:
	if not alive or heals <= 0 or hp >= max_hp:
		return false
	heals -= 1
	hp = mini(hp + GameData.HEAL_AMOUNT, max_hp)
	Sounds.play(Sounds.HEAL, 0.7)
	return true


func _set_flash(on: bool) -> void:
	for mi in model.meshes():
		mi.material_overlay = _flash_mat if on else null
