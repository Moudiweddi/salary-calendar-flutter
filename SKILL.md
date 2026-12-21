---
name: salary-calendar
description: "Load when working in the Flutter + layered + riverpod app \"salary_calendar\" — architecture, conventions, and project-specific rules."
paths:
  - 'pubspec.yaml'
  - 'lib/main.dart'
  - 'lib/core/**/*.dart'
  - 'lib/shared/**/*.dart'
  - 'lib/**/*.dart'
---

# salary_calendar

Modern Flutter rebuild of Salary Calendar.

**Tech stack:** Layered · Riverpod

**Dart SDK:** `^3.14.0`

## Architecture

This project uses **Layered** with a **hybrid** folder organization.

Top-level directories under `lib/`: `core`, `data`, `domain`, `features`, `shared`, `state`

Features: `auth`, `breakdown`, `calendar`, `overview`, `settings`, `year`

Each top-level module contains these layers: `data`, `domain`, `state`

## State Management

State management: **Riverpod**

Packages: `flutter_riverpod`

- BLoC states: PascalCase_suffixed_State

## Dependency Injection

DI approach: **Riverpod**

## Data Layer

Local storage: `shared_preferences`

Error handling: **Try Catch**

Model serialization: **Manual**

## Code Conventions

- File naming: **snake_case**
- Class naming: **PascalCase**
- Import style: **relative**
- Barrel files: **yes**

### Controller Example (`lib\core\state\accent_controller.dart`)

```dart
class AccentController extends Notifier<Color> {
  late final SharedPreferences _prefs;

  @override
  Color build() {
    _prefs = ref.watch(sharedPreferencesProvider);
    final raw = _prefs.getString('salaryAccent');
    if (raw == null) return brandSeed;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List && decoded.isNotEmpty) {
        final color = _parseHex(decoded.first as String);
        if (color != null) return color;
      }
    } catch (_) {}
    return brandSeed;
  }

  void set(Color color) {
    final secondary = accentChoices
        .where((choice) => choice.$1.toARGB32() == color.toARGB32())
        .map((choice) => choice.$2)
        .firstOrNull;
    _prefs.setString(
      'salaryAccent',
      jsonEncode([
        _hex(color),
        _hex(secondary ?? color),
      ]),
    );
    state = color;
  }

  void reset() {
    _prefs.remove('salaryAccent');
    state = brandSeed;
  }

  static Color? _parseHex(String value) {
    final hex = value.replaceAll('#', '');
```

### Repository Example (`lib\data\salary_repository.dart`)

```dart
class SalarySnapshot {
  const SalarySnapshot({
    required this.data,
    required this.base,
    required this.dirty,
    this.uid = SalaryRepository.localUid,
  });

  final SalaryState data;
  final int base;
  final bool dirty;
  final String uid;

  SalarySnapshot copyWith({
    SalaryState? data,
    int? base,
    bool? dirty,
    String? uid,
  }) => SalarySnapshot(
    data: data ?? this.data,
    base: base ?? this.base,
    dirty: dirty ?? this.dirty,
    uid: uid ?? this.uid,
  );
}

final salaryRepositoryProvider = Provider<SalaryRepository>((ref) {
  return SalaryRepository(ref.watch(sharedPreferencesProvider));
});

class SalaryRepository {
  SalaryRepository(this._prefs);

  static const key = 'salaryLocalV2';
  static const localUid = 'local';

  final SharedPreferences _prefs;

  bool get keep => _prefs.getBool('salaryKeep') ?? false;
```

## Do / Don't Rules

- **DO** use Riverpod providers for all state management and dependency injection.
- **DO** use relative imports for project files. **DON'T** use package imports for internal files.

## Testing

Test types present: widget
Test structure: **flat**

## Data Flow

```
  data/              domain/               presentation/
  ─────              ──────                ────────────
  DTOs        ──►    Entities       ──►    Widgets
    │                  ▲                     ▲
    ▼                  │                     │
  DataSources ──►    UseCases       ──►    Notifier
    │                  ▲
    ▼                  │
  Repositories ──►   Repository  (interface)
```

Arrows show the dependency direction. The domain layer imports nothing; data and presentation both depend on it.


## Gotchas

- **Never call `ref.read` inside `build`.** It won't rebuild on change and the resulting widget lies about its dependencies. Use `ref.watch` in `build`, `ref.read` only from callbacks.
- **Don't capture `ref` in closures that outlive the provider.** When scheduling work (timers, navigation, futures), read values you need up front or pass `ref` through a `Ref` parameter — a captured `ref` from a disposed notifier throws at runtime.

