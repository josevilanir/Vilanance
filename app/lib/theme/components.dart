import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';

import 'category_color.dart';
import 'tokens.dart';
import 'typography.dart';

export 'budget_bar.dart';

/// Quadrado reto de 10×10 que identifica a categoria nas listas.
class CategorySquare extends StatelessWidget {
  const CategorySquare({required this.hue, super.key, this.size = 10});

  final int? hue;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: ColoredBox(color: categoryColor(hue, Theme.of(context).brightness)),
  );
}

/// Valor grande com o "R$" menor e em `textVariant` na frente, alinhado pela
/// linha de base. No modo discreto (R13.5) mostra `R$ ••••`.
class MoneyDisplay extends StatelessWidget {
  const MoneyDisplay({
    required this.cents,
    required this.style,
    super.key,
    this.discreet = false,
    this.color,
  });

  /// Valor sempre positivo na exibição; o sinal é dado pela cor e pelo rótulo.
  final int cents;
  final TextStyle style;
  final bool discreet;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final prefixSize = (style.fontSize ?? 16) >= 40 ? 18.0 : 13.0;
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: r'R$ ',
            style: style.copyWith(
              fontSize: prefixSize,
              fontWeight: FontWeight.w400,
              color: c.textVariant,
              letterSpacing: 0,
            ),
          ),
          TextSpan(
            text: discreet ? maskedDigits : formatCents(cents.abs()),
            style: style.copyWith(color: color ?? c.text),
          ),
        ],
      ),
    );
  }
}

/// Cabeçalho de grupo em maiúsculas (dia na lista, seções do Detalhe).
class Overline extends StatelessWidget {
  const Overline(this.text, {super.key, this.trailing, this.height = 32});

  final String text;
  final Widget? trailing;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox(
      height: height,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            Expanded(
              child: Text(
                text.toUpperCase(),
                style: overlineStyle(c.textVariant),
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}

/// Título de seção ("Acompanhados", "Por categoria") com ação opcional à
/// direita.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.action});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 24, 8, 8),
    child: Row(
      children: [
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
        ?action,
      ],
    ),
  );
}
