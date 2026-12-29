import 'package:flutter/material.dart';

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
    required this.track,
    required this.warningFill,
    required this.dangerFill,
    required this.comparison,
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

  final Color track;
  final Color warningFill;
  final Color dangerFill;
  final Color comparison;

  static const dark = VColors(
    page: Color(0xFF0F1211),
    surface1: Color(0xFF171B1A),
    surface2: Color(0xFF1E2322),
    divider: Color(0xFF242A28),
    outline: Color(0xFF6B7571),
    text: Color(0xFFEDF1EF),
    textVariant: Color(0xFFA4ADA9),
    primary: Color(0xFF8AB0A7),
    onPrimary: Color(0xFF04201A),
    positive: Color(0xFF5FD39C),
    warning: Color(0xFFEBBB62),
    danger: Color(0xFFFF8F86),
    track: Color(0xFF262D2B),
    warningFill: Color(0xFFE0A63F),
    dangerFill: Color(0xFFE5675E),
    comparison: Color(0xFFB7A8F5),
  );

  static const light = VColors(
    page: Color(0xFFF6F5F1),
    surface1: Color(0xFFFFFFFF),
    surface2: Color(0xFFFFFFFF),
    divider: Color(0xFFE9E7E0),
    outline: Color(0xFF7F8580),
    text: Color(0xFF1B1F1D),
    textVariant: Color(0xFF5E6561),
    primary: Color(0xFF0F6B5C),
    onPrimary: Color(0xFFFFFFFF),
    positive: Color(0xFF0A7048),
    warning: Color(0xFF8A5A0B),
    danger: Color(0xFFB83A33),
    track: Color(0xFFECEAE3),
    warningFill: Color(0xFFD99A2B),
    dangerFill: Color(0xFFD4524A),
    comparison: Color(0xFF5B4BB5),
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
    Color? track,
    Color? warningFill,
    Color? dangerFill,
    Color? comparison,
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
    track: track ?? this.track,
    warningFill: warningFill ?? this.warningFill,
    dangerFill: dangerFill ?? this.dangerFill,
    comparison: comparison ?? this.comparison,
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
      track: l(track, other.track),
      warningFill: l(warningFill, other.warningFill),
      dangerFill: l(dangerFill, other.dangerFill),
      comparison: l(comparison, other.comparison),
    );
  }
}

/// Atalho: `context.colors.primary`.
extension VColorsContext on BuildContext {
  VColors get colors => Theme.of(this).extension<VColors>()!;
}

abstract final class VRadius {
  static const control = 8.0;
  static const card = 24.0;
  static const pill = 16.0;
  static const search = 24.0;
  static const sheet = 28.0;
}
