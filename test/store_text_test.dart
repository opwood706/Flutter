// 구글 플레이 등록 글자 수 제한을 지키는지 확인한다(이름 30, 짧은 설명 80, 자세한 설명 4,000).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String _section(String doc, String heading) {
  final start = doc.indexOf('## $heading');
  expect(start, isNot(-1), reason: '$heading 이 없음');
  final body = doc.substring(doc.indexOf('\n', start) + 1);
  final end = body.indexOf('\n## ');
  return (end == -1 ? body : body.substring(0, end)).trim();
}

void main() {
  test('스토어 등록 글이 구글 플레이 글자 수 제한 안에 있다', () {
    final doc = File('store/listing-ko.md').readAsStringSync();
    expect(_section(doc, '앱 이름').runes.length, lessThanOrEqualTo(30));
    expect(_section(doc, '짧은 설명').runes.length, lessThanOrEqualTo(80));
    final full = _section(doc, '자세한 설명');
    expect(full.runes.length, lessThanOrEqualTo(4000));
    expect(full.runes.length, greaterThan(300));
  });
}
