import 'package:material_ui/material_ui.dart';

class AppSpacing {
  const AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;

  static const EdgeInsets page = EdgeInsets.fromLTRB(16, 8, 16, 40);
  static const EdgeInsets card = EdgeInsets.all(18);
}

class AppRadii {
  const AppRadii._();

  static const double sm = 12;
  static const double md = 16;
  static const double lg = 24;
  static const double pill = 999;

  static BorderRadius brSm = BorderRadius.circular(sm);
  static BorderRadius brMd = BorderRadius.circular(md);
  static BorderRadius brLg = BorderRadius.circular(lg);
}
