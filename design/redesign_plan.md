# Redesign Plan (Salary Calendar)

## Phase 1 — Audit (done)
- Stack: Flutter + Riverpod + Material 3 (`material_ui`) + SharedPreferences + Supabase.
- Screens: Auth (login/signup/recover) + New Password + Overview + Calendar + Breakdown + Year + Settings.
- Navigation: `AppShell` (NavigationBar/NavigationRail), `navigationProvider`.
- Theme: centralized `AppTheme` + `themeModeProvider` + `accentProvider`.

## Phase 2 — Design system (this pass)
1. Replace seed-only styling with a palette-driven premium M3 theme (light/dark) using the approved color identity.
2. Keep theme mode (system/light/dark) and existing settings behavior.
3. Add reusable UI primitives for cards/badges/states/headers.
4. Align accent default to the new primary identity (preserve feature, no logic break).

## Phase 3 — Apply to screens
- Overview (dashboard): hero, KPI cards, chart, quick actions, empty state.
- Calendar: period header, day grid/editor, legend/status colors.
- Breakdown: summary, payslip compare, extras, calculation trail.
- Year: annual KPIs and monthly charts.
- Settings: grouped sections, appearance/account/backup/export.
- Auth/New password: match same premium identity.

## Phase 4 — QA
- Run `flutter analyze` and `flutter test`.
- Verify light/dark, responsive layout, and existing flows (auth, save, sync, export/backup).