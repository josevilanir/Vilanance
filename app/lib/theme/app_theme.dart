import 'package:flutter/material.dart';

import 'tokens.dart';
import 'typography.dart';

/// "Finanças Suíço": Material 3 sem sombra nem tinta de elevação, raios
/// pequenos, Hanken Grotesk com algarismos tabulares.
ThemeData buildTheme(Brightness brightness) {
  final c = brightness == Brightness.dark ? VColors.dark : VColors.light;
  final text = vTextTheme(c.text);
  const noShadow = Colors.transparent;
  final controlShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(VRadius.control),
  );

  final scheme = ColorScheme(
    brightness: brightness,
    primary: c.primary,
    onPrimary: c.onPrimary,
    secondary: c.primary,
    onSecondary: c.onPrimary,
    error: c.danger,
    onError: c.page,
    surface: c.page,
    onSurface: c.text,
    onSurfaceVariant: c.textVariant,
    surfaceContainerLowest: c.page,
    surfaceContainerLow: c.surface1,
    surfaceContainer: c.surface1,
    surfaceContainerHigh: c.surface2,
    surfaceContainerHighest: c.surface2,
    outline: c.outline,
    outlineVariant: c.divider,
    inverseSurface: c.text,
    onInverseSurface: c.page,
    inversePrimary: c.primary,
    shadow: noShadow,
    scrim: VColors.scrim,
    surfaceTint: noShadow,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    fontFamily: fontFamily,
    textTheme: text,
    scaffoldBackgroundColor: c.page,
    extensions: [c],
    appBarTheme: AppBarTheme(
      backgroundColor: c.page,
      foregroundColor: c.text,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: noShadow,
      titleTextStyle: text.headlineMedium,
      titleSpacing: 16,
      iconTheme: IconThemeData(color: c.textVariant, size: 24),
      actionsIconTheme: IconThemeData(color: c.textVariant, size: 24),
    ),
    dividerTheme: DividerThemeData(color: c.divider, thickness: 1, space: 1),
    iconTheme: IconThemeData(color: c.textVariant, size: 24),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: c.primary,
        foregroundColor: c.onPrimary,
        minimumSize: const Size.fromHeight(48),
        shape: controlShape,
        textStyle: text.titleSmall!.copyWith(fontWeight: FontWeight.w600),
        elevation: 0,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: c.primary,
        minimumSize: const Size(0, 40),
        shape: controlShape,
        textStyle: text.labelLarge,
      ),
    ),
    chipTheme: ChipThemeData(
      shape: controlShape,
      side: WidgetStateBorderSide.resolveWith(
        (states) => BorderSide(
          color: states.contains(WidgetState.selected) ? c.primary : c.outline,
        ),
      ),
      backgroundColor: c.page,
      selectedColor: c.page,
      showCheckmark: false,
      labelStyle: WidgetStateTextStyle.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? text.bodySmall!.copyWith(
                color: c.primary,
                fontWeight: FontWeight.w600,
              )
            : text.bodySmall!.copyWith(color: c.text),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      elevation: 0,
      pressElevation: 0,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: c.surface2,
      surfaceTintColor: noShadow,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(VRadius.sheet),
      ),
      titleTextStyle: text.headlineMedium,
      contentTextStyle: text.bodyMedium!.copyWith(color: c.textVariant),
      barrierColor: VColors.scrim,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.surface2,
      surfaceTintColor: noShadow,
      elevation: 0,
      modalElevation: 0,
      modalBarrierColor: VColors.scrim,
      dragHandleColor: c.outline,
      dragHandleSize: const Size(32, 4),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(VRadius.sheet),
        ),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: c.text,
      contentTextStyle: text.bodyMedium!.copyWith(color: c.page),
      actionTextColor: c.page,
      behavior: SnackBarBehavior.floating,
      shape: controlShape,
      elevation: 0,
    ),
    inputDecorationTheme: InputDecorationTheme(
      labelStyle: text.labelMedium!.copyWith(color: c.textVariant),
      floatingLabelStyle: text.labelMedium!.copyWith(color: c.textVariant),
      hintStyle: text.bodyLarge!.copyWith(color: c.textVariant),
      border: UnderlineInputBorder(borderSide: BorderSide(color: c.outline)),
      enabledBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: c.outline),
      ),
      focusedBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: c.primary, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(vertical: 8),
      isDense: true,
    ),
    radioTheme: RadioThemeData(
      fillColor: WidgetStateColor.resolveWith(
        (states) =>
            states.contains(WidgetState.selected) ? c.primary : c.outline,
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      side: BorderSide(color: c.outline, width: 2),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: c.textVariant,
      textColor: c.text,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
    ),
  );
}
