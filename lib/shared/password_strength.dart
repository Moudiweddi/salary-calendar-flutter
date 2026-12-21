import 'package:material_ui/material_ui.dart';

/// Same five rules as the original `strength()` helper in `auth.js`.
class PasswordStrengthBar extends StatelessWidget {
  const PasswordStrengthBar({super.key, required this.password});

  final String password;

  @override
  Widget build(BuildContext context) {
    var score = 0;
    if (password.length >= 6) score++;
    if (password.length >= 10) score++;
    if (password.contains(RegExp(r'[A-Z]')) &&
        password.contains(RegExp(r'[a-z]'))) {
      score++;
    }
    if (password.contains(RegExp(r'\d'))) score++;
    if (password.contains(RegExp(r'[^A-Za-z0-9]'))) score++;

    final value = password.isEmpty ? 0.0 : (score * 0.2).clamp(0.15, 1.0);
    final scheme = Theme.of(context).colorScheme;
    final color = score <= 2
        ? scheme.error
        : score <= 3
        ? scheme.tertiary
        : scheme.primary;

    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: LinearProgressIndicator(
        value: value.toDouble(),
        minHeight: 5,
        backgroundColor: scheme.surfaceContainerHighest.withValues(alpha: 0.8),
        color: color,
      ),
    );
  }
}
