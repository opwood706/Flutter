// 주인공 강아지 그림을 여러 방향으로 크게 그려 PNG 로 저장한다(디자인 확인용).
//
// 실행: flutter test tools/dog_preview_test.dart
// 결과: 첫 번째 인자 없이 돌리면 build/dog-preview.png
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:hello_world/game/raid/dog_sprite.dart';

const _out =
    String.fromEnvironment('OUT', defaultValue: 'build/dog-preview.png');

void main() {
  test('강아지 미리 보기', () async {
    const scale = 6.0;
    const cell = 90.0;
    final poses = <(double, double, double, ui.Color?, bool)>[
      (1, 0, 0, null, true), // 오른쪽, 서 있음
      (1, 0, 1, null, true), // 오른쪽, 걷는 중
      (-1, 0.3, 1, null, true), // 왼쪽 아래
      (0, -1, 0, null, true), // 위(뒷모습)
      (0.7, 0.7, 0, const ui.Color(0x99FF5050), true), // 맞음
      (1, 0, 0, null, false), // 쓰러짐
    ];
    final w = cell * poses.length * scale;
    final h = cell * scale;
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    canvas.drawRect(ui.Rect.fromLTWH(0, 0, w, h),
        ui.Paint()..color = const ui.Color(0xFF6C8F5E));
    for (var i = 0; i < poses.length; i++) {
      final (fx, fy, walk, tint, alive) = poses[i];
      canvas.save();
      canvas.translate((i + 0.5) * cell * scale, h * 0.62);
      canvas.scale(scale);
      canvas.drawOval(
          ui.Rect.fromCenter(
              center: const ui.Offset(0, 14), width: 32, height: 12),
          ui.Paint()..color = const ui.Color(0x40000000));
      if (!alive) canvas.rotate(1.5708);
      DogSprite.draw(canvas,
          fx: fx,
          fy: fy,
          walkPhase: 1.2,
          walkAmount: walk,
          tailTime: 0.8,
          alive: alive,
          tint: tint);
      canvas.restore();
    }
    final image = await recorder.endRecording().toImage(w.toInt(), h.toInt());
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    File(_out)
      ..createSync(recursive: true)
      ..writeAsBytesSync(data!.buffer.asUint8List());
  });
}
