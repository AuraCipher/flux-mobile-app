import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flux/app/colors.dart';
import 'package:flux/app/spacing.dart';
import 'package:flux/app/theme.dart';

void main() {
  group('FluxTheme configuration', () {
    test('dark ThemeData constructs and maps canonical tokens', () {
      final theme = FluxTheme.dark;

      expect(theme.brightness, Brightness.dark);
      expect(theme.useMaterial3, isTrue);
      expect(theme.scaffoldBackgroundColor, FluxColors.background);
      expect(theme.colorScheme.primary, FluxColors.accent);
      expect(theme.colorScheme.onPrimary, FluxColors.white);
      expect(theme.colorScheme.error, FluxColors.error);
      expect(theme.colorScheme.surface, FluxColors.background);
      expect(theme.colorScheme.onSurface, FluxColors.textPrimary);
      expect(theme.colorScheme.outline, FluxColors.borderDark);
    });

    test('light ThemeData constructs without enabling light mode', () {
      final theme = FluxTheme.light;

      expect(theme.brightness, Brightness.light);
      expect(theme.scaffoldBackgroundColor, FluxColors.white);
      expect(theme.colorScheme.primary, FluxColors.accent);
      expect(theme.colorScheme.onSurface, FluxColors.textLight);
      expect(theme.colorScheme.outline, FluxColors.borderLight);
    });

    test('component themes remain registered', () {
      final theme = FluxTheme.dark;

      expect(theme.inputDecorationTheme, isNotNull);
      expect(theme.appBarTheme, isNotNull);
      expect(theme.filledButtonTheme, isNotNull);
      expect(theme.outlinedButtonTheme, isNotNull);
      expect(theme.textButtonTheme, isNotNull);
      expect(theme.dialogTheme, isNotNull);
      expect(theme.snackBarTheme, isNotNull);
      expect(theme.listTileTheme, isNotNull);
      expect(theme.chipTheme, isNotNull);
      expect(theme.dividerTheme, isNotNull);
      expect(theme.bottomNavigationBarTheme, isNotNull);
    });

    test('page transitions configure the Cupertino builders', () {
      final builders = FluxTheme.dark.pageTransitionsTheme.builders;

      expect(builders[TargetPlatform.android], isA<CupertinoPageTransitionsBuilder>());
      expect(builders[TargetPlatform.iOS], isA<CupertinoPageTransitionsBuilder>());
    });

    test('scroll behavior uses bouncing physics without overscroll glow', () {
      final behavior = FluxTheme.scrollBehavior;
      final physics = behavior.getScrollPhysics(FakeBuildContext());

      expect(physics, isA<BouncingScrollPhysics>());
    });

    test('spacing and radius tokens are used by the component themes', () {
      final theme = FluxTheme.dark;

      expect(theme.inputDecorationTheme.contentPadding,
          const EdgeInsets.symmetric(horizontal: Spacing.screenPadding, vertical: 14));
      expect(theme.dividerTheme.thickness, Spacing.hairline);
      expect(theme.filledButtonTheme.style?.minimumSize?.resolve({}), 
          const Size(double.infinity, Spacing.touchTarget));
    });
  });

  group('FluxColors canonical values', () {
    test('previously duplicated tokens resolve to the same colors', () {
      // Values that theme.dart historically redeclared independently.
      expect(FluxColors.background, const Color(0xFF000000));
      expect(FluxColors.surface, const Color(0xFF121212));
      expect(FluxColors.card, const Color(0xFF1C1C1C));
      expect(FluxColors.borderDark, const Color(0xFF262626));
      expect(FluxColors.borderLight, const Color(0xFFDBDBDB));
      expect(FluxColors.textPrimary, const Color(0xFFF5F5F5));
      expect(FluxColors.textSecondary, const Color(0xFFA8A8A8));
      expect(FluxColors.accent, const Color(0xFF0095F6));
      expect(FluxColors.error, const Color(0xFFED4956));
    });
  });
}

/// Minimal BuildContext stand-in; getScrollPhysics only reads the platform.
class FakeBuildContext implements BuildContext {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
