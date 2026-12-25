import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:opportunet/app_ui.dart';

double _contrast(Color a, Color b) {
  final light = [a.computeLuminance(), b.computeLuminance()]..sort();
  return (light[1] + 0.05) / (light[0] + 0.05);
}

void main() {
  test('dark mode text is readable and cards stand out from the page', () {
    final theme = appTheme(Brightness.dark);
    final colors = theme.colorScheme;
    for (final (text, background) in [
      (colors.onSurface, theme.scaffoldBackgroundColor),
      (colors.onSurface, colors.surface),
      (colors.onSurfaceVariant, colors.surfaceContainerHighest),
      (colors.primary, colors.surface),
      (colors.onPrimary, colors.primary),
      (colors.onSecondaryContainer, colors.secondaryContainer),
      (colors.error, colors.surface),
      (colors.onErrorContainer, colors.errorContainer),
      (brandGold, colors.surface),
    ]) {
      expect(_contrast(text, background), greaterThanOrEqualTo(4.5));
    }
    expect(colors.surface.computeLuminance(),
        greaterThan(theme.scaffoldBackgroundColor.computeLuminance()));
  });
}
