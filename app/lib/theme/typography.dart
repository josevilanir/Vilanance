import 'package:flutter/material.dart';

const fontFamily = 'HankenGrotesk';

/// Algarismos tabulares em todo texto: valores alinham em coluna.
const _tabular = [FontFeature.tabularFigures()];

TextStyle _style(
  double size,
  double lineHeight,
  FontWeight weight, {
  double letterSpacingEm = 0,
}) => TextStyle(
  fontFamily: fontFamily,
  fontSize: size,
  height: lineHeight / size,
  fontWeight: weight,
  letterSpacing: letterSpacingEm * size,
  fontFeatures: _tabular,
);

/// Escala do protótipo mapeada nos papéis do Material 3.
TextTheme vTextTheme(Color text) {
  const medium = FontWeight.w500;
  const regular = FontWeight.w400;
  return TextTheme(
    // Valor em destaque no Detalhe e no + Lançar.
    displayLarge: _style(48, 56, medium, letterSpacingEm: -.01),
    // "Gastos em outubro" no Início.
    displayMedium: _style(44, 48, medium, letterSpacingEm: -.01),
    displaySmall: _style(36, 40, medium, letterSpacingEm: -.01),
    // Título de estado vazio.
    headlineLarge: _style(28, 34, medium, letterSpacingEm: -.01),
    // Título da barra superior.
    headlineMedium: _style(24, 32, medium, letterSpacingEm: -.01),
    // Entradas/Saldo, título de sheet.
    headlineSmall: _style(22, 28, medium),
    titleLarge: _style(20, 24, medium),
    // Cabeçalho de seção ("Acompanhados").
    titleMedium: _style(18, 24, medium),
    // Linha principal de lista.
    titleSmall: _style(16, 20, medium),
    bodyLarge: _style(16, 22, regular),
    bodyMedium: _style(14, 20, regular),
    // Meta de linha.
    bodySmall: _style(13, 18, regular),
    labelLarge: _style(15, 20, medium),
    labelMedium: _style(12, 16, regular),
    labelSmall: _style(11, 14, regular),
  ).apply(bodyColor: text, displayColor: text);
}

/// Cabeçalho de grupo (dia na lista, "EDITÁVEL" no Detalhe): 12/600 com
/// espaçamento .04em. Quem usa escreve o texto em maiúsculas.
TextStyle overlineStyle(Color color) => _style(
  12,
  16,
  FontWeight.w600,
  letterSpacingEm: .04,
).copyWith(color: color);
