# Salary Calendar

A modern Flutter rebuild of the original Salary Calendar web app. It tracks pay,
overtime and leave across the shared **26th–25th** pay period, works offline
first, and optionally syncs to Supabase with optimistic-concurrency conflict
handling.

**Flutter 3.50.3 · Dart 3.14 · Riverpod 3 · Material 3 · Web-first**

## Quick start

```powershell
flutter pub get
flutter run -d chrome
```

Verify a release build with the same gates CI uses:

```powershell
dart format --set-exit-if-changed .
flutter analyze --fatal-infos
flutter test
flutter build web --release
```

## Architecture

Single package, feature-first, downward-only dependencies:

```
lib/
  main.dart              thin entrypoint + ProviderScope overrides
  app.dart               MaterialApp, theme/locale/auth gate
  core/                  pure foundations: theme, i18n, formats, state, utils
  domain/                payroll + PayPeriod + immutable SalaryState
  data/                  local copy storage, Supabase cloud service, repository
  state/                 Riverpod 3 Notifiers (salary, auth, sync, navigation)
  shared/                app shell, period header/swipe, feedback, auto-lock
  features/              overview, calendar, breakdown, year, settings, auth
test/                    mirrors lib/ (domain, state, i18n + widget tests)
```

- **Riverpod 3** is the only state/DI mechanism. No `legacy.dart`, `get_it`,
  `package:provider` or BLoC. Hand-written providers, no codegen required.
- Views are `ConsumerWidget`s; durable mutations go through one controller and
  are written to the on-device copy before any cloud push.
- Supabase config is injected via `cloudServiceProvider`; when unconfigured the
  app runs fully local-first.

## Payroll rules (preserved from the original app)

- A pay period runs from the **26th of a month to the 25th of the next month**.
- Weekday / weekend / holiday overtime use the original tier thresholds.
- Leave, sick leave and personal leave are deducted with the original rules.
- Calculation lines are rendered and exported through the same domain function.

## Storage contract (do not rename)

| Key | Purpose |
| --- | --- |
| `salaryLang` | `en`, `fr`, `ar`, `zh`, or absent for device language (Auto) |
| `salaryTheme` | light / dark / system |
| `salaryLocalV2` | `{uid, data, base, dirty, at}` local-first envelope |
| `salaryAccent` | JSON `[hex, secondaryHex]` accent pair |
| `salaryKeep` | ON = `localStorage`, OFF = `sessionStorage` |
| `salary-auth` | Supabase auth session token |

Cloud table `salary_data`: `user_id`, `payload`, `version`, `updated_at`.
A push succeeds only when the local `base` matches the server `version`;
otherwise the conflict dialog offers "Keep this phone" or "Use cloud copy".

## Internationalization

Translations live in `lib/core/i18n/app_locale.dart` as three key-parallel maps
(`Strings.t(key, vars)`), with `en/fr/ar/zh` and RTL support. The locale is
derived from `salaryLang`; `Auto` removes the key and follows the device.
Keep all three maps at the same key set — `test/i18n/locale_parity_test.dart`
enforces this.

## Engineering standards

The rulebook is a combination of the local skill repos referenced in
`.opencode/opencode.jsonc`:

- `zakariaf/Flutter-Skills` — architecture, Riverpod 3, async safety, typed
  results, a11y/RTL, performance, testing, release discipline
- `evanca/flutter-ai-rules` — Riverpod provider/testing rules
- `donaldamadi/flutter-skill-gen` — generated `SKILL.md` project context
  (`.skill_facts.json` / `.skill_manifest.yaml` are its inputs)
- `VeryGoodOpenSource/very_good_templates` — strict linting, `bootstrap`-style
  composition root, test helpers and CI gate pattern
- `everything-claude-code`, `claude-code-best-practice`, `andrej-karpathy-skills`
  — plan → implement → verify → review workflow and minimal-diff discipline

`zero_inspector_kit` and `flutter/samples` are reference/native-only resources
and are intentionally not used in this web build.

Regenerate the project context after structural changes:

```bash
cd <flutter-skill-gen repo>
dart run bin/flutter_skill_gen.dart analyze --path "C:\Users\Asus\Documents\Default Project"
```
