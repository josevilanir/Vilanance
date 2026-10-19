import 'package:meta/meta.dart';

/// Parcela `number` de `total` (R8).
@immutable
class Installment {
  Installment(this.number, this.total) {
    if (total < 2 || number < 1 || number > total) {
      throw ArgumentError('parcela inválida: $number/$total');
    }
  }

  final int number;
  final int total;

  bool get isFirst => number == 1;

  @override
  bool operator ==(Object other) =>
      other is Installment && other.number == number && other.total == total;

  @override
  int get hashCode => Object.hash(number, total);

  @override
  String toString() => '$number/$total';
}

/// Resultado de [parseInstallment]: a parcela achada e o texto sem o marcador.
@immutable
class InstallmentMatch {
  const InstallmentMatch(this.installment, this.descriptionWithoutMarker);

  final Installment installment;
  final String descriptionWithoutMarker;
}

// `Parcela 2/10`, `PARC 02/10`, `- Parcela 3/10`, `MAGALU 01/10`, `LOJA*3/10`.
// Exige fim de texto ou espaço depois, para não confundir com datas no meio.
final _marker = RegExp(
  r'(?:\s*-\s*)?(?:\b(?:parcela|parc)\.?\s*)?(?<![\d/])(\d{1,2})\s*/\s*(\d{1,2})(?![\d/])\s*$',
  caseSensitive: false,
);

/// R8.1: identifica a parcela pelo texto da descrição, no fim dela.
InstallmentMatch? parseInstallment(String description) {
  final match = _marker.firstMatch(description.trimRight());
  if (match == null) return null;
  final number = int.parse(match.group(1)!);
  final total = int.parse(match.group(2)!);
  if (total < 2 || number < 1 || number > total) return null;
  final stripped = description.substring(0, match.start).trimRight();
  return InstallmentMatch(Installment(number, total), stripped);
}
