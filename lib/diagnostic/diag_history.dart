import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'diag_models.dart';

/// Derniers diagnostics, gardés sur le téléphone seulement.
class DiagHistory {
  static const _k = 'diag_history_v1';
  static const max = 30;

  static Future<List<DiagRecord>> load() async {
    final p = await SharedPreferences.getInstance();
    final out = <DiagRecord>[];
    for (final s in p.getStringList(_k) ?? const <String>[]) {
      try {
        out.add(DiagRecord.fromJson(
            Map<String, dynamic>.from(jsonDecode(s) as Map)));
      } catch (_) {}
    }
    return out;
  }

  static Future<void> add(DiagRecord r) async {
    final p = await SharedPreferences.getInstance();
    final list = [
      jsonEncode(r.toJson()),
      ...(p.getStringList(_k) ?? const <String>[])
    ];
    await p.setStringList(_k, list.take(max).toList());
  }

  static Future<void> remove(String id) async {
    final p = await SharedPreferences.getInstance();
    final list = (p.getStringList(_k) ?? const <String>[]).where((s) {
      try {
        return (jsonDecode(s) as Map)['id'] != id;
      } catch (_) {
        return false;
      }
    }).toList();
    await p.setStringList(_k, list);
  }
}

final diagHistoryProvider =
    FutureProvider.autoDispose<List<DiagRecord>>((ref) => DiagHistory.load());
