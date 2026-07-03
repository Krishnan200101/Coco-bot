import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/prediction_result.dart';

class HistoryEntry {
  final PredictionResult result;
  final String imagePath;
  final DateTime date;

  const HistoryEntry({
    required this.result,
    required this.imagePath,
    required this.date,
  });

  Map<String, dynamic> toJson() => {
        'result': result.toJson(),
        'imagePath': imagePath,
        'date': date.toIso8601String(),
      };

  factory HistoryEntry.fromJson(Map<String, dynamic> json) => HistoryEntry(
        result: PredictionResult.fromJson(json['result'] as Map<String, dynamic>),
        imagePath: json['imagePath'] as String,
        date: DateTime.parse(json['date'] as String),
      );
}

/// Persists detection history using SharedPreferences.
class HistoryService {
  static const String _key = 'detection_history';
  static const int _maxEntries = 50;

  static Future<void> save(PredictionResult result, String imagePath) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_key) ?? [];

    final entry = HistoryEntry(
      result: result,
      imagePath: imagePath,
      date: DateTime.now(),
    );

    raw.add(jsonEncode(entry.toJson()));
    // Limit history size
    if (raw.length > _maxEntries) raw.removeAt(0);

    await prefs.setStringList(_key, raw);
  }

  static Future<List<HistoryEntry>> getAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_key) ?? [];
    return raw
        .map((s) {
          try {
            return HistoryEntry.fromJson(jsonDecode(s) as Map<String, dynamic>);
          } catch (_) {
            return null;
          }
        })
        .whereType<HistoryEntry>()
        .toList();
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
