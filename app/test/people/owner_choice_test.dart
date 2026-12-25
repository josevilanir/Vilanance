import 'package:finance_core/finance_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/people/application/owner_choice.dart';
import 'package:vilanance/people/presentation/owner_text.dart';

PersonRow person(String id, String name) => PersonRow(
  id: id,
  name: name,
  archived: false,
  createdAt: DateTime.utc(2026),
);

final people = [person('a', 'Ana'), person('b', 'Bia'), person('c', 'Caio')];

Map<String, int> byPerson(List<PersonShare> shares) => {
  for (final s in shares) s.personId: s.amountCents,
};

void main() {
  test('R19.1 minha não grava parte e a inteira leva o valor com o sinal', () {
    expect(const OwnerMine().sharesFor(-5000), isEmpty);
    expect(byPerson(const OwnerWhole('a').sharesFor(-5000)), {'a': -5000});
    expect(byPerson(const OwnerWhole('a').sharesFor(5000)), {'a': 5000});
    expect(const OwnerWhole('a').sharesFor(0), isEmpty);
  });

  test('R19.1 partes iguais deixam a sobra com a dona', () {
    expect(byPerson(OwnerEqualSplit(['a', 'b']).sharesFor(-10000)), {
      'a': -3333,
      'b': -3333,
    });
  });

  test(
    'R19.1 valores digitados voltam inteiros depois de o total ir a zero',
    () {
      final choice = OwnerCustom(const [
        PersonShare('a', -3333),
        PersonShare('b', -1001),
      ], totalCents: -10000);
      for (final total in [0, -1, -10, -100, -1000, 0]) {
        choice.sharesFor(total);
      }

      expect(choice.sharesFor(0), isEmpty);
      expect(byPerson(choice.sharesFor(-10000)), {'a': -3333, 'b': -1001});
      expect(byPerson(choice.sharesFor(-20000)), {'a': -6666, 'b': -2002});
    },
  );

  test('R19.1 reabrir a marcação devolve as mesmas partes', () {
    final cases = <(List<PersonShare>, int, Type)>[
      (const [], -10000, OwnerMine),
      (const [PersonShare('a', -10000)], -10000, OwnerWhole),
      (const [PersonShare('a', 2500)], 2500, OwnerWhole),
      (
        const [PersonShare('b', -3333), PersonShare('a', -3333)],
        -10000,
        OwnerEqualSplit,
      ),
      (
        const [PersonShare('a', -7001), PersonShare('b', -12)],
        -10000,
        OwnerCustom,
      ),
      (const [PersonShare('a', 333), PersonShare('b', 667)], 1000, OwnerCustom),
      (const [PersonShare('a', -4000)], -10000, OwnerCustom),
    ];
    for (final (shares, amount, type) in cases) {
      final choice = OwnerChoice.fromShares(shares, amount);

      expect(choice.runtimeType, type, reason: '$shares');
      expect(
        sameShares(choice.sharesFor(amount), shares),
        isTrue,
        reason: '$shares',
      );
    }
  });

  test('R19.1 a ordem das pessoas não muda a escolha', () {
    final equal = OwnerEqualSplit(['a', 'b']);
    final equalReversed = OwnerEqualSplit(['b', 'a']);
    final custom = OwnerCustom(const [
      PersonShare('a', -10),
      PersonShare('b', -20),
    ], totalCents: -100);
    final customReversed = OwnerCustom(const [
      PersonShare('b', -20),
      PersonShare('a', -10),
    ], totalCents: -100);

    expect(equalReversed, equal);
    expect(equalReversed.hashCode, equal.hashCode);
    expect(customReversed, custom);
    expect(customReversed.hashCode, custom.hashCode);
    expect(equal, isNot(OwnerEqualSplit(['a', 'c'])));
    expect(equal, isNot(OwnerEqualSplit(['a'])));
    expect(
      custom,
      isNot(
        OwnerCustom(const [
          PersonShare('a', -20),
          PersonShare('b', -10),
        ], totalCents: -100),
      ),
    );
  });

  test('R19.1 o texto diz de quem é a compra', () {
    String text(
      OwnerChoice choice, {
      int amount = -10000,
      bool isIncome = false,
      bool discreet = false,
    }) => ownerText(
      choice,
      amountCents: amount,
      people: people,
      isIncome: isIncome,
      discreet: discreet,
    );
    final part = OwnerCustom(const [
      PersonShare('a', -4000),
    ], totalCents: -10000);

    expect(text(const OwnerMine()), 'Sua');
    expect(text(const OwnerMine(), isIncome: true), 'De ninguém');
    expect(text(const OwnerWhole('a')), 'De Ana');
    expect(text(const OwnerWhole('x')), 'De outra pessoa');
    expect(text(part), 'Ana deve R\$ 40,00');
    expect(text(part, discreet: true), 'Ana deve R\$ ••••');
    expect(text(part, amount: 0), 'Dividida com Ana');
    expect(text(OwnerEqualSplit(['a', 'b', 'c'])), 'Dividida com 3 pessoas');
    expect(text(OwnerEqualSplit(['a']), amount: 0), 'Dividida com Ana');
    expect(text(OwnerEqualSplit(['a']), amount: -1), 'Sua');
    expect(
      text(
        OwnerCustom(const [PersonShare('a', 4000)], totalCents: 10000),
        amount: 10000,
      ),
      'Abate R\$ 40,00 de Ana',
    );
  });
}
