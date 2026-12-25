class_name Graphics
## 그래픽 설정(높음/낮음). 저장 파일(진행 기록)과 따로 user://settings.cfg 에 둔다.
## 낮음: 해 그림자·빛 번짐 끔, 빗줄기 수 줄임. 느린 휴대폰에서 끊김을 줄이려고 둔다.

static var path := "user://settings.cfg"
static var low := false
static var show_fps := false  ## 화면 속도(초당 그림 수·그리기 횟수) 표시. 휴대폰에서 끊김을 잴 때 쓴다.
static var _loaded := false

const RAIN_DROPS_HIGH := 700
const RAIN_DROPS_LOW := 250


static func load_settings() -> void:
	var cfg := ConfigFile.new()
	low = default_low()
	show_fps = false
	if cfg.load(path) == OK:
		low = bool(cfg.get_value("graphics", "low", low))
		show_fps = bool(cfg.get_value("graphics", "show_fps", false))
	_loaded = true


## 처음 값: 휴대폰은 낮음, PC는 높음. 높음은 그리기가 낮음의 약 3배라(그림자) 휴대폰에서 끊길 수 있다.
static func default_low() -> bool:
	return OS.has_feature("mobile")


static func ensure_loaded() -> void:
	if not _loaded:
		load_settings()


static func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("graphics", "low", low)
	cfg.set_value("graphics", "show_fps", show_fps)
	cfg.save(path)


static func toggle() -> void:
	ensure_loaded()
	low = not low
	save_settings()


static func toggle_fps() -> void:
	ensure_loaded()
	show_fps = not show_fps
	save_settings()


static func label() -> String:
	ensure_loaded()
	return "그래픽: 낮음" if low else "그래픽: 높음"


static func shadows() -> bool:
	ensure_loaded()
	return not low


static func rain_drops() -> int:
	ensure_loaded()
	return RAIN_DROPS_LOW if low else RAIN_DROPS_HIGH
