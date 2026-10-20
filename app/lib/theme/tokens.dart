import 'package:flutter/material.dart';

/// Tokens de cor do "Finanças Suíço" (protótipo `design/Uso_Diario.zip`,
/// convertidos de OKLCH para sRGB). Sem sombra: a elevação vem só da troca de
/// superfície `page` → `surface1` → `surface2`.
@immutable
class VColors extends ThemeExtension<VColors> {
  const VColors({
    required this.page,
    required this.surface1,
    required this.surface2,
    required this.divider,
    required this.outline,
    required this.text,
    required this.textVariant,
    required this.primary,
    required this.onPrimary,
    required this.positive,
    required this.warning,
    required this.danger,
  });

  /// `--pg`: fundo da tela e da barra inferior.
  final Color page;

  /// `--s1`: busca, barra de seleção, cartões de informação.
  final Color surface1;

  /// `--s2`: diálogo, bottom sheet, pílula da aba ativa.
  final Color surface2;

  /// `--dv`: divisória entre linhas e trilho das barras.
  final Color divider;

  /// `--ol`: borda de chip e de campo.
  final Color outline;

  /// `--tx`
  final Color text;

  /// `--tv`: texto secundário e ícones.
  final Color textVariant;

  /// `--pr`
  final Color primary;

  /// `--onpr`
  final Color onPrimary;

  /// `--gn`: entradas e faixa "Dentro" (R10.5).
  final Color positive;

  /// `--yl`: "Atenção" e "Não encontrado".
  final Color warning;

  /// `--rd`: "Estourado" e erros.
  final Color danger;

  static const dark = VColors(
    page: Color(0xFF0E0F11),
    surface1: Color(0xFF191B1D),
    surface2: Color(0xFF252629),
    divider: Color(0xFF2C2E30),
    outline: Color(0xFF53555A),
    text: Color(0xFFEDEEF1),
    textVariant: Color(0xFFA8ABB0),
    primary: Color(0xFF87BAFD),
    onPrimary: Color(0xFF051A36),
    positive: Color(0xFF68E099),
    warning: Color(0xFFF7CC4B),
    danger: Color(0xFFFF7E76),
  );

  static const light = VColors(
    page: Color(0xFFF9FAFC),
    surface1: Color(0xFFEEF0F4),
    surface2: Color(0xFFE5E8EC),
    divider: Color(0xFFD5D7DB),
    outline: Color(0xFF83868C),
    text: Color(0xFF13161B),
    textVariant: Color(0xFF51555C),
    primary: Color(0xFF005BB5),
    onPrimary: Color(0xFFFCFCFC),
    positive: Color(0xFF006933),
    warning: Color(0xFF8A5700),
    danger: Color(0xFFB7191C),
  );

  /// Fundo atrás de diálogo e sheet: preto a 60%.
  static const scrim = Color(0x99000000);

  @override
  VColors copyWith({
    Color? page,
    Color? surface1,
    Color? surface2,
    Color? divider,
    Color? outline,
    Color? text,
    Color? textVariant,
    Color? primary,
    Color? onPrimary,
    Color? positive,
    Color? warning,
    Color? danger,
  }) => VColors(
    page: page ?? this.page,
    surface1: surface1 ?? this.surface1,
    surface2: surface2 ?? this.surface2,
    divider: divider ?? this.divider,
    outline: outline ?? this.outline,
    text: text ?? this.text,
    textVariant: textVariant ?? this.textVariant,
    primary: primary ?? this.primary,
    onPrimary: onPrimary ?? this.onPrimary,
    positive: positive ?? this.positive,
    warning: warning ?? this.warning,
    danger: danger ?? this.danger,
  );

  @override
  VColors lerp(VColors? other, double t) {
    if (other == null) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return VColors(
      page: l(page, other.page),
      surface1: l(surface1, other.surface1),
      surface2: l(surface2, other.surface2),
      divider: l(divider, other.divider),
      outline: l(outline, other.outline),
      text: l(text, other.text),
      textVariant: l(textVariant, other.textVariant),
      primary: l(primary, other.primary),
      onPrimary: l(onPrimary, other.onPrimary),
      positive: l(positive, other.positive),
      warning: l(warning, other.warning),
      danger: l(danger, other.danger),
    );
  }
}

/// Atalho: `context.colors.primary`.
extension VColorsContext on BuildContext {
  VColors get colors => Theme.of(this).extension<VColors>()!;
}

/// Raios do protótipo. Barras e quadrados de categoria são retos (0).
abstract final class VRadius {
  static const control = 8.0;
  static const pill = 16.0;
  static const search = 24.0;
  static const sheet = 28.0;
}
