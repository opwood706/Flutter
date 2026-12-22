class_name RaidTutorial
extends RefCounted
## 첫 판 안내. Flutter 판 tutorial.dart 와 같은 순서와 시간: 움직이기 → 쏘기 → 줍기 → 탈출.
## 단계가 안 끝나도 20초가 지나면 다음으로 넘어간다(막히지 않게).

const TOUCH_STEPS := [
	"왼쪽 막대를 밀어서 움직여 보세요",
	"오른쪽 막대를 밀면 그쪽으로 쏴요",
	"상자 옆에서 줍기를 눌러 물건을 담아요",
	"초록 화살표를 따라가 초록 원에 3초 서 있으면 탈출!",
]
const PC_STEPS := [
	"WASD로 움직여 보세요",
	"마우스로 조준하고 왼쪽 클릭이나 스페이스로 쏴요",
	"상자 옆에서 E를 눌러 물건을 담아요",
	"초록 화살표를 따라가 초록 원에 3초 서 있으면 탈출!",
]
const MOVE_DISTANCE := 1.2  # 미터
const AIM_SECONDS := 0.4
const STEP_TIMEOUT := 20.0
const LAST_SECONDS := 6.0

var steps: Array = TOUCH_STEPS
var step := -1
var step_time := 0.0
var _aim_time := 0.0


func start(touch: bool) -> void:
	steps = TOUCH_STEPS if touch else PC_STEPS
	step = 0
	step_time = 0.0
	_aim_time = 0.0


func stop() -> void:
	step = -1


func active() -> bool:
	return step >= 0 and step < steps.size()


func text() -> String:
	return steps[step] if active() else ""


func update(delta: float, moved: float, aiming: bool, bag_count: int) -> void:
	if not active():
		return
	step_time += delta
	if aiming:
		_aim_time += delta
	var done := false
	match step:
		0:
			done = moved >= MOVE_DISTANCE
		1:
			done = _aim_time >= AIM_SECONDS
		2:
			done = bag_count > 0
		_:
			done = step_time >= LAST_SECONDS
	if done or (step < steps.size() - 1 and step_time >= STEP_TIMEOUT):
		step += 1
		step_time = 0.0
