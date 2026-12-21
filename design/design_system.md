# Salary Calendar — Design System

## Foundations
- **Theme**: Material 3, centralized in `lib/core/theme/app_theme.dart`.
- **ColorSchemes**: dedicated light/dark schemes based on the premium palette (see `design/color_palette.md`).
- **Typography**: Material 2021 base with stronger hierarchy (display/headline/title/body/label) and consistent weights.
- **Spacing**: 4/8/12/16/20/24/32 scale (use consistent padding/margins).
- **Radius**: small 12, medium 16, large 24, pill 999.
- **Elevation/borders**: low-elevation premium surfaces; soft borders (`outlineVariant` tint) + selective soft shadows.
- **Motion**: subtle (180–350ms), respect reduced-motion where applicable.

## Components (reusable)
- `AppSectionHeader` / `AppSectionCard` / `AppLabeledSection`: one shared icon-led header and card/panel treatment.
- `StatusBadge`: semantic badge (success/warning/danger/info/neutral) with compact pill or `expanded` banner layout.
- `AppEmptyState` / `AppLoadingState`: consistent state UI.
- Buttons/inputs: themed globally via `FilledButton`, `OutlinedButton`, `TextButton`, `InputDecorationTheme`.
- Existing shared widgets reused: `PeriodHeader`, `LanguageSelector`, `PasswordStrengthBar`.

## Screen rules
- Keep payroll values, dates, and technical numbers highly readable.
- Same visual identity across Overview/Calendar/Breakdown/Year/Settings/Auth.
- Light and dark modes both intentionally designed.
- Preserve all existing functionality, routes, and state management.