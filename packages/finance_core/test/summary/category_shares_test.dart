import 'package:finance_core/finance_core.dart';
import 'package:test/test.dart';

String? idOf(CategoryShare share) => switch (share) {
  SingleCategoryShare(:final categoryId) => categoryId,
  RestShare() => 'demais',
};

void main() {
  test('T13 fatias saem da maior para a menor', () {
    final shares = categoryShares({'a': 100, 'b': 300, 'c': 200});

    expect(shares.map(idOf), ['b', 'c', 'a']);
    expect(shares.map((s) => s.cents), [300, 200, 100]);
  });

  test('T13 sete categorias mostram as 6 maiores e "Demais"', () {
    final shares = categoryShares({
      'a': 700,
      'b': 600,
      'c': 500,
      'd': 400,
      'e': 300,
      'f': 200,
      'g': 100,
    });

    expect(shares.map(idOf), ['a', 'b', 'c', 'd', 'e', 'f', 'demais']);
    final rest = shares.last as RestShare;
    expect(rest.categoryIds, ['g']);
    expect(rest.cents, 100);
  });

  test('T13 seis categorias não criam "Demais"', () {
    final shares = categoryShares({
      for (var i = 1; i <= 6; i++) 'c$i': i * 100,
    });

    expect(shares, hasLength(6));
    expect(shares.whereType<RestShare>(), isEmpty);
  });

  test('T13 "Demais" não se confunde com "Outros" nem com sem categoria', () {
    final shares = categoryShares({
      'outros': 900,
      null: 800,
      'a': 30,
      'b': 20,
    }, top: 2);

    expect(shares.map(idOf), ['outros', null, 'demais']);
    expect((shares.last as RestShare).categoryIds, ['a', 'b']);
    expect(shares.last.cents, 50);
  });

  test('T13 "Demais" guarda o sem categoria que sobrou', () {
    final shares = categoryShares({'a': 300, null: 100}, top: 1);

    expect((shares.last as RestShare).categoryIds, [null]);
  });

  test('T13 zero e negativo ficam fora e a soma é a das positivas', () {
    final shares = categoryShares({
      'a': 500,
      'b': 0,
      'c': -200,
      'd': 100,
      'e': 50,
    }, top: 2);

    expect(shares.map(idOf), ['a', 'd', 'demais']);
    expect((shares.last as RestShare).categoryIds, ['e']);
    expect(shares.fold<int>(0, (sum, s) => sum + s.cents), 650);
  });

  test('T13 empate segue o id, com sem categoria por último', () {
    final shares = categoryShares({null: 100, 'b': 100, 'a': 100});

    expect(shares.map(idOf), ['a', 'b', null]);
  });

  test('T13 sem gasto positivo não há fatia', () {
    expect(categoryShares({}), isEmpty);
    expect(categoryShares({'a': -10, 'b': 0}), isEmpty);
  });

  test('T13 fatias e ids juntados não podem ser alterados', () {
    final shares = categoryShares({'a': 2, 'b': 1}, top: 1);

    expect(shares.clear, throwsUnsupportedError);
    expect(
      (shares.last as RestShare).categoryIds.clear,
      throwsUnsupportedError,
    );
  });
}
