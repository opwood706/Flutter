class_name HelpData
## 도움말 글. 숫자는 GameData 에서 읽어서 밸런스를 바꿔도 글을 따로 고칠 필요가 없다.


static func sections() -> Array:
	var minutes := int(GameData.RAID_SECONDS) / 60
	var warn := []
	for s in GameData.TIME_WARNINGS:
		warn.append("%d분" % (s / 60) if s >= 60 else "%d초" % s)
	return [
		["조작", [
			"휴대폰: 왼쪽 막대로 움직이고, 오른쪽 막대를 밀면 그쪽으로 쏴요.",
			"PC: WASD로 걷고 마우스로 조준해 왼쪽 클릭이나 스페이스로 쏴요. R 재장전, Shift 구르기, E 줍기, Q 주스.",
			"구르기: 잠깐 무적으로 빠르게 피해요.",
			"재장전: 탄창을 채워요. 탄이 다 떨어지면 저절로 해요.",
			"주스: 열매 주스를 마셔 체력을 %d 채워요." % GameData.HEAL_AMOUNT,
		]],
		["한 판의 규칙", [
			"한 판은 %d분이에요. 남은 시간 %s에 알려 줘요." % [minutes, "·".join(warn)],
			"오른쪽 위·아래 초록 원 안에 %d초 서 있으면 탈출해요." % int(GameData.EXTRACT_SECONDS),
			"열매 주스는 가방 칸을 쓰지 않고 %d개까지 들 수 있어요." % GameData.HEAL_MAX_CARRY,
			"가방이 가득 차면 상자 앞 버튼이 \"바꾸기\"가 되어 더 값진 물건과 바꿔요.",
		]],
		["잃는 것과 남는 것", [
			"탈출하면 가방 물건이 보관함으로 가요.",
			"쓰러지거나 시간이 끝나면 가방 물건을 잃어요.",
			"무기와 은신처 시설, 코인은 언제나 남아요.",
			"판 도중 앱이 꺼지면 다음에 켤 때 실패한 판으로 쳐요.",
		]],
		["날씨와 건물", [
			"판마다 날씨가 달라요. 은신처 \"탐험 떠나기\" 위에 다음 날씨가 미리 보여요.",
			"밤(열 번에 %d번쯤): 어둡고 손전등을 켜요. 적이 보는 거리가 %d%%로 줄어요." % [roundi(GameData.NIGHT_CHANCE * 10), roundi(GameData.NIGHT_SIGHT_SCALE * 100)],
			"비(밤이 아닐 때 네 번에 %d번쯤): 빗소리가 나고 적이 보는 거리가 %d%%로 줄어요." % [roundi(GameData.RAIN_CHANCE * 4), roundi(GameData.RAIN_SIGHT_SCALE * 100)],
			"북동쪽 창고와 남서쪽 강변 집은 문으로 들어갈 수 있어요. 창고 안에는 귀한 상자가 있어요.",
			"휴대폰은 처음에 그래픽 낮음이에요. 은신처 아래 \"그래픽\" 버튼으로 높음(그림자)을 고를 수 있고, 끊기면 다시 낮음으로 바꿔요.",
			"멈춤 창의 \"화면 속도 보기\"를 누르면 왼쪽 위에 초당 그림 수가 나와요. 30보다 낮으면 그래픽 낮음을 써 보세요.",
		]],
		["화면 표시", [
			"적 머리 위 \"!\"는 나를 봤다는 뜻, \"?\"는 찾고 있다는 뜻이에요.",
			"오른쪽 위 작은 지도에는 건물과 탈출구(초록)가 보여요. 적은 안 보여요.",
			"초록 화살표는 가장 가까운 탈출구를 가리켜요.",
			"강아지를 가리는 건물은 지붕이 걷혀서 안이 보여요.",
		]],
		["만든 이와 라이선스", [
			"털뭉치 탐험대: 그림·모델·소리 모두 이 프로젝트에서 직접 만들었어요.",
			"이 게임은 Godot Engine으로 만들었어요(MIT 라이선스). Copyright (c) 2014-present Godot Engine contributors, (c) 2007-2014 Juan Linietsky, Ariel Manzur.",
			"Godot에 함께 들어 있는 부품: " + ", ".join(_godot_parts()),
			Engine.get_license_text(),
		]],
	]


## Godot 엔진에 함께 들어 있는 제3자 부품 이름(라이선스 표시용).
static func _godot_parts() -> PackedStringArray:
	var names := PackedStringArray()
	for info in Engine.get_copyright_info():
		var n: String = info.get("name", "")
		if n != "" and n != "Godot Engine":
			names.append(n)
	return names
