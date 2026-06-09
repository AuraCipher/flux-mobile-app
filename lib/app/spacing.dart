/// Instagram spacing system — base unit 4dp
abstract class Spacing {
  static const double xs   = 4;
  static const double sm   = 8;
  static const double base = 12;
  static const double md   = 16;
  static const double lg   = 20;
  static const double xl   = 24;
  static const double xxl  = 32;
  static const double huge = 48;

  // Screen edge padding (Instagram uses 16dp)
  static const double screenPadding = 16;

  // Standard touch target (Apple HIG)
  static const double touchTarget = 44;

  // Avatar sizes
  static const double avatarSm  = 32;
  static const double avatarMd  = 44;
  static const double avatarLg  = 56;
  static const double avatarXl  = 96;

  // Divider
  static const double hairline = 0.5;
}

/// Instagram border radius
abstract class Radius {
  static const double input   = 6;
  static const double button  = 8;
  static const double card    = 12;
  static const double modal   = 12;
  static const double bubble  = 18;
  static const double avatar  = 999;
  static const double chip    = 999;
}