import 'package:material_ui/material_ui.dart';

/// Centralized premium palette for Salary Calendar.
class AppColors {
  const AppColors._();

  static const primary = Color(0xFF3157D5);
  static const secondary = Color(0xFF7654E8);
  static const accent = Color(0xFF13B8A6);
  static const success = Color(0xFF20B875);
  static const warning = Color(0xFFF5A623);
  static const danger = Color(0xFFE6535B);

  static const lightBackground = Color(0xFFF5F7FC);
  static const darkBackground = Color(0xFF101827);

  static const lightSurface = Color(0xFFFFFFFF);
  static const darkSurface = Color(0xFF172033);
  static const darkSurfaceAlt = Color(0xFF1C2740);
}

@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  const AppSemanticColors({
    required this.success,
    required this.onSuccess,
    required this.warning,
    required this.onWarning,
    required this.danger,
    required this.onDanger,
    required this.info,
    required this.onInfo,
  });

  final Color success;
  final Color onSuccess;
  final Color warning;
  final Color onWarning;
  final Color danger;
  final Color onDanger;
  final Color info;
  final Color onInfo;

  static const light = AppSemanticColors(
    success: AppColors.success,
    onSuccess: Colors.white,
    warning: AppColors.warning,
    onWarning: Color(0xFF2A1A00),
    danger: AppColors.danger,
    onDanger: Colors.white,
    info: AppColors.accent,
    onInfo: Colors.white,
  );

  static const dark = AppSemanticColors(
    success: Color(0xFF34D38A),
    onSuccess: Color(0xFF062A18),
    warning: Color(0xFFFFBE4A),
    onWarning: Color(0xFF2A1A00),
    danger: Color(0xFFFF6B73),
    onDanger: Color(0xFF3A0508),
    info: Color(0xFF2DD4C2),
    onInfo: Color(0xFF042A27),
  );

  @override
  AppSemanticColors copyWith({
    Color? success,
    Color? onSuccess,
    Color? warning,
    Color? onWarning,
    Color? danger,
    Color? onDanger,
    Color? info,
    Color? onInfo,
  }) {
    return AppSemanticColors(
      success: success ?? this.success,
      onSuccess: onSuccess ?? this.onSuccess,
      warning: warning ?? this.warning,
      onWarning: onWarning ?? this.onWarning,
      danger: danger ?? this.danger,
      onDanger: onDanger ?? this.onDanger,
      info: info ?? this.info,
      onInfo: onInfo ?? this.onInfo,
    );
  }

  @override
  AppSemanticColors lerp(ThemeExtension<AppSemanticColors>? other, double t) {
    if (other is! AppSemanticColors) return this;
    return AppSemanticColors(
      success: Color.lerp(success, other.success, t) ?? success,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t) ?? onSuccess,
      warning: Color.lerp(warning, other.warning, t) ?? warning,
      onWarning: Color.lerp(onWarning, other.onWarning, t) ?? onWarning,
      danger: Color.lerp(danger, other.danger, t) ?? danger,
      onDanger: Color.lerp(onDanger, other.onDanger, t) ?? onDanger,
      info: Color.lerp(info, other.info, t) ?? info,
      onInfo: Color.lerp(onInfo, other.onInfo, t) ?? onInfo,
    );
  }
}

extension AppSemanticTheme on BuildContext {
  AppSemanticColors get semantic =>
      Theme.of(this).extension<AppSemanticColors>() ?? AppSemanticColors.light;
}
