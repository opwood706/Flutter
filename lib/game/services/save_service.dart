import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/game_progress.dart';

/// 진행 상황을 기기 안(shared_preferences)에 JSON으로 저장한다.
class SaveService {
  static const _key = 'animal_party_save';

  Future<GameProgress> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null) return GameProgress();
      final parsed = jsonDecode(raw);
      if (parsed is! Map<String, dynamic>) return GameProgress();
      return GameProgress.fromJson(parsed);
    } catch (e) {
      debugPrint('저장 파일을 읽지 못해 새로 시작합니다: $e');
      return GameProgress();
    }
  }

  Future<void> save(GameProgress progress) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, jsonEncode(progress.toJson()));
    } catch (e) {
      debugPrint('저장 실패: $e');
    }
  }
}
