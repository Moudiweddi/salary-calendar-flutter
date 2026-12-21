import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:salary_calendar/app.dart';
import 'package:salary_calendar/core/state/preferences.dart';
import 'package:salary_calendar/domain/day_entry.dart';
import 'package:salary_calendar/state/navigation_controller.dart';
import 'package:salary_calendar/state/period_controller.dart';
import 'package:salary_calendar/state/salary_controller.dart';
import 'package:salary_calendar/state/year_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  testWidgets('Overview renders the estimated take-home hero', (tester) async {
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const SalaryCalendarApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Estimated take-home'), findsOneWidget);
    expect(find.text('Base (incl. meal)'), findsNWidgets(2));
    expect(find.byType(ListView), findsOneWidget);
  });

  testWidgets('Calendar saves a day from the editor', (tester) async {
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const SalaryCalendarApp(),
      ),
    );
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(SalaryCalendarApp)),
    );
    container.read(navigationProvider.notifier).select(1);
    await tester.pumpAndSettle();

    expect(find.text('Pay period (26th to 25th)'), findsOneWidget);
    expect(find.text('Select a day'), findsOneWidget);

    await tester.tap(find.text('26'));
    await tester.pumpAndSettle();
    expect(find.text('Save day'), findsOneWidget);

    await tester.tap(find.byType(DropdownButtonFormField<DayType>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Weekday overtime').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save day'));
    await tester.pumpAndSettle();

    final data = container.read(salaryControllerProvider).value!.data;
    expect(data.days.values.any((e) => e.work == DayType.ot), isTrue);
  });

  testWidgets('Breakdown saves an extra item and the payslip amount', (
    tester,
  ) async {
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const SalaryCalendarApp(),
      ),
    );
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(SalaryCalendarApp)),
    );
    container.read(navigationProvider.notifier).select(2);
    await tester.pumpAndSettle();

    expect(find.text('Summary'), findsOneWidget);
    expect(find.text('Check against your payslip'), findsOneWidget);
    await tester.ensureVisible(find.text('How this period is calculated'));
    expect(find.text('How this period is calculated'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(1), 'Meal');
    await tester.enterText(find.byType(TextField).at(2), '500');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('Meal'), findsNWidgets(2));

    await tester.enterText(find.byType(TextField).first, '46000');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.textContaining('Payslip is'), findsOneWidget);

    final period = container.read(periodProvider);
    final data = container.read(salaryControllerProvider).value!.data;
    expect(data.adj[period.key]?.first.label, 'Meal');
    expect(data.adj[period.key]?.first.amount, 500);
    expect(data.actual[period.key], 46000);
  });

  testWidgets('Year shows annual totals and follows year navigation', (
    tester,
  ) async {
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const SalaryCalendarApp(),
      ),
    );
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(SalaryCalendarApp)),
    );
    container.read(navigationProvider.notifier).select(3);
    await tester.pumpAndSettle();

    expect(find.text('Total take-home'), findsOneWidget);
    expect(find.text('Average per month'), findsOneWidget);
    expect(find.text('Total extra pay'), findsOneWidget);
    expect(find.text('Total bonus'), findsOneWidget);
    expect(find.text('Take-home per month'), findsOneWidget);
    expect(find.text('Overtime and holiday pay per month'), findsOneWidget);

    final year = container.read(yearProvider);
    expect(find.text('$year'), findsOneWidget);

    container.read(yearProvider.notifier).shift(-1);
    await tester.pumpAndSettle();
    expect(find.text('${year - 1}'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
  });
}
