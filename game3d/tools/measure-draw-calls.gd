extends SceneTree
## 판 화면의 그리기 횟수를 잰다(그래픽 높음/낮음, 날씨별). 화면이 있어야 한다(리눅스는 xvfb-run).
## 쓰는 법: godot --path game3d -s tools/measure-draw-calls.gd

const SPOTS := [Vector2(1050, 750), Vector2(2560, 520), Vector2(650, 1780)]


func _initialize() -> void:
	await process_frame
	for low in [false, true]:
		for weather in ["day", "night", "rain"]:
			var total := 0
			for spot in SPOTS:
				total += await _measure(low, weather, spot)
			print("그래픽 %s · %s: 그리기 평균 %d" % ["낮음" if low else "높음", weather, total / SPOTS.size()])
	Sounds.clear()
	for i in 10:
		await process_frame
		OS.delay_msec(20)
	quit()


func _measure(low: bool, weather: String, spot: Vector2) -> int:
	Graphics.low = low
	Graphics._loaded = true
	var raid: Node = load("res://raid.tscn").instantiate()
	raid.weather = weather
	raid.game = null
	root.add_child(raid)
	raid.player.position = MapData.to3d(spot)
	for i in 30:
		await process_frame
	var calls := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	raid.queue_free()
	await process_frame
	return calls
