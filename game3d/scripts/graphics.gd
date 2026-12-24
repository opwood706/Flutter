class_name Graphics
## 그래픽 설정(높음/낮음). 저장 파일(진행 기록)과 따로 user://settings.cfg 에 둔다.
## 낮음: 해 그림자·빛 번짐 끔, 빗줄기 수 줄임. 느린 휴대폰에서 끊김을 줄이려고 둔다.

static var path := "user://settings.cfg"
static var low := false
static var _loaded := false

const RAIN_DROPS_HIGH := 700
const RAIN_DROPS_LOW := 250


static func load_settings() -> void:
	var cfg := ConfigFile.new()
	low = false
	if cfg.load(path) == OK:
		low = bool(cfg.get_value("graphics", "low", false))
	_loaded = true


static func ensure_loaded() -> void:
	if not _loaded:
		load_settings()


static func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("graphics", "low", low)
	cfg.save(path)


static func toggle() -> void:
	ensure_loaded()
	low = not low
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
