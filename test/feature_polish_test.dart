import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:salary_calendar/app.dart';
import 'package:salary_calendar/core/i18n/app_locale.dart';
import 'package:salary_calendar/core/state/preferences.dart';
import 'package:salary_calendar/shared/auto_lock.dart';
import 'package:salary_calendar/shared/language_selector.dart';
import 'package:salary_calendar/shared/period_swipe.dart';
import 'package:salary_calendar/state/auth_controller.dart';
import 'package:salary_calendar/state/navigation_controller.dart';
import 'package:salary_calendar/state/period_controller.dart';
import 'package:salary_calendar/state/year_controller.dart';

Future<ProviderContainer> _pumpApp(WidgetTester tester) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.remove('salaryLang');
  await tester.pumpWidget(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const SalaryCalendarApp(),
    ),
  );
  return _containerAfterPump(tester);
}

Future<ProviderContainer> _pumpAppWithClock(
  WidgetTester tester,
  DateTime Function() clock,
) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.remove('salaryLang');
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        autoLockClockProvider.overrideWithValue(clock),
      ],
      child: const SalaryCalendarApp(),
    ),
  );
  return _containerAfterPump(tester);
}

Future<ProviderContainer> _containerAfterPump(WidgetTester tester) async {
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(
    tester.element(find.byType(SalaryCalendarApp)),
  );
}

class _WelcomeCopy extends ConsumerWidget {
  const _WelcomeCopy();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Text(ref.watch(stringsProvider).t('Welcome back'));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});

  testWidgets('Language selector persists salaryLang and switches copy', (
    tester,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('salaryLang');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const MaterialApp(
          home: Scaffold(
            body: Column(children: [LanguageSelector(), _WelcomeCopy()]),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Auto (phone language)'), findsWidgets);

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Français').last);
    await tester.pumpAndSettle();

    expect(prefs.getString('salaryLang'), 'fr');
    expect(find.text('Bon retour'), findsOneWidget);

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Auto (langue du téléphone)').last);
    await tester.pumpAndSettle();

    expect(prefs.getString('salaryLang'), isNull);
    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('Non-kept sessions auto-lock after 60s in the background', (
    tester,
  ) async {
    var now = DateTime(2026, 1, 1, 12);
    final container = await _pumpAppWithClock(tester, () => now);

    // ignore: invalid_use_of_protected_member
    container
        .read(authControllerProvider.notifier)
        .state = const AsyncValue.data(
      AuthInfo(uid: 'u1', email: 'user@example.com', name: null, keep: false),
    );
    await tester.pumpAndSettle();

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pumpAndSettle();
    now = now.add(const Duration(seconds: 61));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pumpAndSettle();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pumpAndSettle();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(container.read(authControllerProvider).value, isNull);
  });

  testWidgets('Kept sessions are never auto-locked', (tester) async {
    var now = DateTime(2026, 1, 1, 12);
    final container = await _pumpAppWithClock(tester, () => now);

    // ignore: invalid_use_of_protected_member
    container
        .read(authControllerProvider.notifier)
        .state = const AsyncValue.data(
      AuthInfo(uid: 'u1', email: 'user@example.com', name: null, keep: true),
    );
    await tester.pumpAndSettle();

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pumpAndSettle();
    now = now.add(const Duration(seconds: 61));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pumpAndSettle();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pumpAndSettle();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(container.read(authControllerProvider).value?.uid, 'u1');
  });

  testWidgets('Swipe moves the period, the year, but not Settings', (
    tester,
  ) async {
    final container = await _pumpApp(tester);

    final periodBefore = container.read(periodProvider);
    await tester.drag(find.byType(PeriodSwipe), const Offset(-140, 0));
    await tester.pumpAndSettle();
    expect(container.read(periodProvider), periodBefore.offset(1));

    final periodOnYear = container.read(periodProvider);
    final yearBefore = container.read(yearProvider);
    container.read(navigationProvider.notifier).select(3);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(PeriodSwipe), const Offset(-140, 0));
    await tester.pumpAndSettle();
    expect(container.read(yearProvider), yearBefore + 1);
    expect(container.read(periodProvider), periodOnYear);

    container.read(navigationProvider.notifier).select(4);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(PeriodSwipe), const Offset(-140, 0));
    await tester.pumpAndSettle();
    expect(container.read(periodProvider), periodOnYear);
    expect(container.read(yearProvider), yearBefore + 1);
  });

  testWidgets('Backup and export show results inline', (tester) async {
    final container = await _pumpApp(tester);
    container.read(navigationProvider.notifier).select(4);
    await tester.pumpAndSettle();

    final backup = find.text('Download backup (.json)');
    await tester.scrollUntilVisible(
      backup,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(backup);
    await tester.pumpAndSettle();

    expect(find.byType(SnackBar), findsNothing);
    expect(find.text('Download failed on this browser.'), findsOneWidget);

    final export = find.text('Download Excel (.xlsx)');
    await tester.scrollUntilVisible(
      export,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(export);
    await tester.pumpAndSettle();

    expect(find.byType(SnackBar), findsNothing);
    expect(find.text('Download failed on this browser.'), findsNWidgets(2));
  });
}
