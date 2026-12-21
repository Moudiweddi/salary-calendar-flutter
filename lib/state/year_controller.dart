import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/pay_period.dart';

/// The year shown by the Year screen. The original keeps this separate from
/// the currently selected pay period and resets it to that period's year when
/// entering the view.
final yearProvider = NotifierProvider<YearController, int>(YearController.new);

class YearController extends Notifier<int> {
  @override
  int build() => PayPeriod.current().year;

  void set(int year) => state = year;

  /// Mirrors `go('year')`: `YY = Y`.
  void syncWith(PayPeriod period) => state = period.year;

  void shift(int delta) => state = state + delta;

  void goCurrent() => syncWith(PayPeriod.current());
}
