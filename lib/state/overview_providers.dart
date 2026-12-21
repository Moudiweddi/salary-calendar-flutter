import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/pay_period.dart';
import '../domain/payroll.dart';
import '../domain/salary_state.dart';
import 'period_controller.dart';
import 'salary_controller.dart';

final salaryDataProvider = Provider<SalaryState>((ref) {
  return ref.watch(salaryControllerProvider).value?.data ??
      SalaryState.defaults;
});

final calculationProvider = Provider.family<PeriodCalculation, PayPeriod>((
  ref,
  period,
) {
  return calculatePeriod(ref.watch(salaryDataProvider), period);
});

final netProvider = Provider.family<double, PayPeriod>((ref, period) {
  final data = ref.watch(salaryDataProvider);
  return netOf(data, ref.watch(calculationProvider(period)));
});

final lastSixProvider =
    Provider<List<({PayPeriod period, PeriodCalculation calc, double net})>>((
      ref,
    ) {
      return lastSixPeriods(
        ref.watch(salaryDataProvider),
        ref.watch(periodProvider),
      );
    });
