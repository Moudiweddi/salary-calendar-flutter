import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/pay_period.dart';

final periodProvider = NotifierProvider<PeriodController, PayPeriod>(
  PeriodController.new,
);

/// The currently displayed 26th–25th pay period.
class PeriodController extends Notifier<PayPeriod> {
  @override
  PayPeriod build() => PayPeriod.current();

  void set(PayPeriod period) => state = period;

  void shift(int delta) => state = state.offset(delta);

  void goToday() => state = PayPeriod.current();
}
