# Agent Rules

- Architecture: Riverpod + Supabase, keeping feature-first structure under `lib/features/` and shared code in `lib/core/`, `lib/data/`, `lib/state/`, and `lib/shared/`.
- Do not manually edit generated files (such as `*.g.dart` or `*.freezed.dart`).
- Do not modify Supabase initialization or auth storage in `lib/main.dart` unless explicitly asked.
- After making code changes, run `flutter analyze` and `flutter test`.
