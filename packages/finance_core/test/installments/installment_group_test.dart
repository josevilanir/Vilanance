import 'package:finance_core/finance_core.dart';
import 'package:test/test.dart';

InstallmentGroupLine line(
  String id, {
  int number = 1,
  int total = 10,
  String account = 'nubank-cartao',
  String description = 'Magalu',
  int cents = -12000,
}) => InstallmentGroupLine(
  id: id,
  key: installmentGroupKey(
    accountId: account,
    cleanDescription: description,
    installment: Installment(number, total),
    amountCents: cents,
  ),
  number: number,
);

void main() {
  group('R8.2 installmentGroupKey', () {
    test('mesma conta, descrição limpa, total e valor dão a mesma chave', () {
      expect(line('a').key, line('b', number: 2).key);
    });

    test('ignora caixa e acento da descrição limpa', () {
      expect(line('a').key, line('b', description: 'MAGALÚ').key);
    });

    test('conta, total ou valor diferentes separam', () {
      final base = line('a').key;
      expect(line('b', account: 'bb').key, isNot(base));
      expect(line('c', total: 12).key, isNot(base));
      expect(line('d', cents: -12001).key, isNot(base));
    });
  });

  group('R8.2 assignInstallmentGroups', () {
    test('reaproveita o grupo de um lote anterior que não tem a parcela', () {
      final g = assignInstallmentGroups(
        [line('p2', number: 2)],
        [
          ExistingInstallmentGroup('g1', line('x').key, {1}),
        ],
      );
      expect(g.existing, {'p2': 'g1'});
      expect(g.created, isEmpty);
    });

    test('grupo que já tem a parcela n é outra compra: cria grupo novo', () {
      final g = assignInstallmentGroups(
        [line('p1b')],
        [
          ExistingInstallmentGroup('g1', line('x').key, {1}),
        ],
      );
      expect(g.existing, isEmpty);
      expect(g.created, [
        ['p1b'],
      ]);
    });

    test('duas compras iguais no mesmo arquivo viram dois grupos', () {
      final g = assignInstallmentGroups([line('a'), line('b')], const []);
      expect(g.created, [
        ['a'],
        ['b'],
      ]);
    });

    test(
      'parcelas diferentes da mesma compra no mesmo arquivo ficam juntas',
      () {
        final g = assignInstallmentGroups([
          line('a'),
          line('b', number: 2),
        ], const []);
        expect(g.created, [
          ['a', 'b'],
        ]);
      },
    );

    test('uma parcela nova ocupa o grupo existente só uma vez', () {
      final g = assignInstallmentGroups(
        [line('a', number: 2), line('b', number: 2)],
        [
          ExistingInstallmentGroup('g1', line('x').key, {1}),
        ],
      );
      expect(g.existing, {'a': 'g1'});
      expect(g.created, [
        ['b'],
      ]);
    });
  });
}
