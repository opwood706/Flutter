class_name Player3D
extends CharacterBody3D
## 강아지 주인공. 지금은 걷기와 방향 돌리기만(쏘기·줍기는 다음 단계에서 Flutter 판 규칙을 옮긴다).

const SPEED := 2.6  # 미터/초. Flutter 판 260픽셀/초와 같다.

var model: DogModel
var move_input := Vector2.ZERO  ## 터치 막대가 넣는 값(-1~1)


func _ready() -> void:
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 0.9
	shape.shape = cap
	shape.position.y = 0.45
	add_child(shape)
	model = DogModel.new()
	add_child(model)


func _physics_process(_delta: float) -> void:
	var dir := move_input
	if dir == Vector2.ZERO:
		dir = Vector2(
			float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))
				- float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
			float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))
				- float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	if dir.length() > 1.0:
		dir = dir.normalized()
	velocity = Vector3(dir.x, 0, dir.y) * SPEED
	move_and_slide()
	if dir.length() > 0.1:
		face(Vector3(dir.x, 0, dir.y))
	model.walk = move_toward(model.walk, clampf(dir.length(), 0, 1), 0.15)


## 바라볼 방향(땅 위 벡터)으로 몸을 돌린다.
func face(d: Vector3) -> void:
	model.rotation.y = atan2(-d.x, -d.z)
