import 'package:material_ui/material_ui.dart';

/// Material 3 compact window size threshold.
abstract final class AppBreakpoints {
  static const double mobileMaxWidth = 600;
  static const double compactMaxWidth = 768;
  static const double wideMinWidth = 900;
  static const double tabletMaxWidth = 1024;
}

extension ResponsiveContext on BuildContext {
  /// Uses sizeOf so widgets only rebuild when window dimensions change
  /// (not when keyboard insets change).
  double get screenWidth => MediaQuery.sizeOf(this).width;

  bool get isMobile => screenWidth < AppBreakpoints.mobileMaxWidth;

  bool get isTablet =>
      screenWidth >= AppBreakpoints.mobileMaxWidth &&
      screenWidth < AppBreakpoints.tabletMaxWidth;

  bool get isDesktop => screenWidth >= AppBreakpoints.tabletMaxWidth;
}
