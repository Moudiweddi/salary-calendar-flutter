import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Index of the selected destination: 0 Overview, 1 Calendar, 2 Breakdown,
/// 3 Year, 4 Settings.
final navigationProvider = NotifierProvider<NavigationController, int>(
  NavigationController.new,
);

class NavigationController extends Notifier<int> {
  @override
  int build() => 0;

  void select(int index) => state = index;
}
