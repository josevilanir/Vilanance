import 'package:meta/meta.dart';

import '../merchants/merchant_normalizer.dart';
import 'installment.dart';

/// R8.2: parcelas importadas são da mesma compra quando têm a mesma conta,
/// descrição limpa, total de parcelas e valor da parcela.
String installmentGroupKey({
  required String accountId,
  required String cleanDescription,
  required Installment installment,
  required int amountCents,
}) =>
    '$accountId|${normalizeDescription(cleanDescription)}'
    '|${installment.total}|$amountCents';

/// Parcela importada a agrupar.
@immutable
class InstallmentGroupLine {
  const InstallmentGroupLine({
    required this.id,
    required this.key,
    required this.number,
  });

  final String id;
  final String key;
  final int number;
}

/// Grupo já gravado (de um lote anterior) e as parcelas que ele já tem.
@immutable
class ExistingInstallmentGroup {
  const ExistingInstallmentGroup(this.id, this.key, this.takenNumbers);

  final String id;
  final String key;
  final Set<int> takenNumbers;
}

@immutable
class InstallmentGrouping {
  const InstallmentGrouping(this.existing, this.created);

  /// Linha → grupo existente que ela completa.
  final Map<String, String> existing;

  /// Grupos novos, cada um com as linhas que o formam.
  final List<List<String>> created;
}

/// R8.2: distribui as parcelas de um lote entre os grupos. A parcela `n` entra
/// no primeiro grupo de mesma chave que ainda não tem a parcela `n`; se nenhum
/// tiver vaga, abre um grupo novo. Duas compras iguais no mesmo arquivo trazem
/// a mesma parcela duas vezes, então ficam em grupos separados.
InstallmentGrouping assignInstallmentGroups(
  Iterable<InstallmentGroupLine> lines,
  Iterable<ExistingInstallmentGroup> groups,
) {
  final slots = [
    for (final g in groups) _Slot(g.key, {...g.takenNumbers}, existingId: g.id),
  ];
  final existing = <String, String>{};
  final created = <_Slot>[];
  for (final line in lines) {
    final slot = slots.firstWhere(
      (s) => s.key == line.key && !s.taken.contains(line.number),
      orElse: () {
        final fresh = _Slot(line.key, {});
        slots.add(fresh);
        created.add(fresh);
        return fresh;
      },
    );
    slot.taken.add(line.number);
    if (slot.existingId case final id?) {
      existing[line.id] = id;
    } else {
      slot.lineIds.add(line.id);
    }
  }
  return InstallmentGrouping(existing, [for (final s in created) s.lineIds]);
}

class _Slot {
  _Slot(this.key, this.taken, {this.existingId});

  final String key;
  final Set<int> taken;
  final String? existingId;
  final List<String> lineIds = [];
}
