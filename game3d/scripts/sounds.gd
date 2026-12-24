class_name Sounds
## 효과음 12개. Flutter 판 sound_service.dart 와 같은 파일과 같은 크기.
## 소리 크기 단계(작게·보통·크게)와 끔은 은신처의 소리 버튼이 정한다.

const SHOOT := "shoot"
const ENEMY_SHOOT := "enemy-shoot"
const HIT := "hit"
const HURT := "hurt"
const ENEMY_DOWN := "enemy-down"
const PICKUP := "pickup"
const HEAL := "heal"
const RELOAD := "reload"
const DODGE := "dodge"
const EXTRACT := "extract"
const FAIL := "fail"
const WARNING := "warning"
## 비 오는 판에서 되풀이해 트는 빗소리(3D 판에만 있다, ALL 에는 넣지 않음)
const RAIN := "rain"
const ALL := [SHOOT, ENEMY_SHOOT, HIT, HURT, ENEMY_DOWN, PICKUP, HEAL, RELOAD, DODGE, EXTRACT, FAIL, WARNING]
const LEVEL_SCALES := [0.5, 1.0, 1.35]
const MAX_PLAYERS := 12

static var enabled := true
static var volume_scale := 1.0
static var played: Array[String] = []  ## 시험에서 확인하려고 남기는 기록(최근 32개)
static var _streams := {}
static var _players: Array[AudioStreamPlayer] = []
static var _next := 0


static func apply(p: GameProgress) -> void:
	enabled = p.sound_on
	volume_scale = LEVEL_SCALES[p.sound_level]


static func play(name: String, volume := 0.7) -> void:
	played.append(name)
	if played.size() > 32:
		played.remove_at(0)
	if not enabled:
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return
	if not _streams.has(name):
		var path := "res://assets/audio/%s.wav" % name
		_streams[name] = load(path) if ResourceLoader.exists(path) else null
	var stream: AudioStream = _streams[name]
	if stream == null:
		return
	if _players.size() < MAX_PLAYERS:
		var pl := AudioStreamPlayer.new()
		tree.root.add_child.call_deferred(pl)
		_players.append(pl)
	var player := _players[_next % _players.size()]
	_next += 1
	if not is_instance_valid(player):
		return
	player.stream = stream
	player.volume_db = linear_to_db(clampf(volume * volume_scale, 0.001, 1.5))
	if player.is_inside_tree():
		player.play()
	else:
		player.play.call_deferred()


## 되풀이해 트는 소리(빗소리). 소리를 끄면 null.
static func make_loop(name: String, volume := 0.35) -> AudioStreamPlayer:
	if not enabled:
		return null
	var path := "res://assets/audio/%s.wav" % name
	if not ResourceLoader.exists(path):
		return null
	var pl := AudioStreamPlayer.new()
	pl.stream = load(path)
	pl.volume_db = linear_to_db(clampf(volume * volume_scale, 0.001, 1.5))
	pl.finished.connect(pl.play)
	pl.autoplay = true
	return pl


## 끝낼 때 정리(시험에서 남는 것 없이).
static func clear() -> void:
	for pl in _players:
		if is_instance_valid(pl):
			pl.stop()  # 재생 중인 소리를 멈춰야 끝낼 때 소리 자원이 남지 않는다
			pl.stream = null
			pl.queue_free()
	_players.clear()
	_streams.clear()
