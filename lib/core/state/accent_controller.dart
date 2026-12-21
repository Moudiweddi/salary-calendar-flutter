import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/app_theme.dart';
import 'preferences.dart';

/// Accent choices (primary, secondary). The first color is used as the Material 3
/// seed; the pair is persisted in the original `salaryAccent` JSON format:
/// ["#3157d5","#7654e8"].
const accentChoices = <(Color, Color)>[
  (Color(0xFF3157D5), Color(0xFF7654E8)), // Premium blue/violet (default)
  (Color(0xFF13B8A6), Color(0xFF0E8E9E)), // Teal
  (Color(0xFF20B875), Color(0xFF158A5A)), // Green
  (Color(0xFFF5A623), Color(0xFFE6535B)), // Amber/coral
  (Color(0xFF5B6FE8), Color(0xFF8B5CF6)), // Indigo
];

final accentProvider = NotifierProvider<AccentController, Color>(
  AccentController.new,
);

class AccentController extends Notifier<Color> {
  late final SharedPreferences _prefs;

  @override
  Color build() {
    _prefs = ref.watch(sharedPreferencesProvider);
    final raw = _prefs.getString('salaryAccent');
    if (raw == null) return AppTheme.brandSeed;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List && decoded.isNotEmpty) {
        final color = _parseHex(decoded.first as String);
        if (color != null) return color;
      }
    } catch (_) {}
    return AppTheme.brandSeed;
  }

  void set(Color color) {
    final secondary = accentChoices
        .where((choice) => choice.$1.toARGB32() == color.toARGB32())
        .map((choice) => choice.$2)
        .firstOrNull;
    _prefs.setString(
      'salaryAccent',
      jsonEncode([_hex(color), _hex(secondary ?? color)]),
    );
    state = color;
  }

  void reset() {
    _prefs.remove('salaryAccent');
    state = AppTheme.brandSeed;
  }

  static Color? _parseHex(String value) {
    final hex = value.replaceAll('#', '');
    if (hex.length != 6) return null;
    final intValue = int.tryParse(hex, radix: 16);
    if (intValue == null) return null;
    return Color(0xFF000000 | intValue);
  }

  static String _hex(Color color) {
    final value = color.toARGB32() & 0xFFFFFF;
    return '#${value.toRadixString(16).padLeft(6, '0')}';
  }
}
