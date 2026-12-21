class_name SaveService
## 진행 상황을 기기 안 user://save.json 에 저장한다(인터넷으로 보내지 않음).

static var path := "user://save.json"


static func load_progress() -> GameProgress:
	if not FileAccess.file_exists(path):
		return GameProgress.new()
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return GameProgress.new()
	var data = JSON.parse_string(f.get_as_text())
	if data is Dictionary:
		return GameProgress.from_dict(data)
	return GameProgress.new()


static func save_progress(p: GameProgress) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(p.to_dict()))
