import 'package:finance_core/finance_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/database/seed.dart';
import 'package:vilanance/transactions/application/category_options.dart';
import 'package:vilanance/transactions/application/transaction_filter.dart';

import '../support/test_database.dart';

void main() {
  late List<CategoryRow> all;

  setUp(() async {
    final db = openTestDatabase();
    addTearDown(db.close);
    all = await db.select(db.categories).get();
  });

  Set<String> offered(
    KindSegment segment, {
    Set<String?> selected = const {},
  }) => {for (final c in categoryOptions(all, segment, selected)) c.id};

  Set<String> of(CategoryNature nature) => {
    for (final c in all)
      if (c.nature == nature &&
          c.id != investmentCategoryId &&
          c.id != investmentWithdrawalCategoryId)
        c.id,
  };

  test('T03 Gastos só oferece as categorias de gasto', () {
    expect(offered(KindSegment.expense), of(CategoryNature.expense));
  });

  test('T03 Entradas só oferece as categorias de entrada', () {
    expect(offered(KindSegment.income), of(CategoryNature.income));
  });

  for (final segment in [KindSegment.all, KindSegment.review]) {
    test('T03 ${segment.name} oferece todas, com as de investimento', () {
      expect(offered(segment), {for (final c in all) c.id});
      expect(offered(segment), contains(investmentCategoryId));
    });
  }

  test('T03 a arquivada só aparece se já estava escolhida', () {
    final id = of(CategoryNature.expense).first;
    all = [for (final c in all) c.id == id ? c.copyWith(archived: true) : c];

    expect(offered(KindSegment.expense), isNot(contains(id)));
    final options = categoryOptions(all, KindSegment.expense, {id});
    expect(options.first.id, id);
    expect(options.where((c) => c.id == id), hasLength(1));
  });

  test('T03 a incompatível já escolhida continua visível', () {
    final income = of(CategoryNature.income).first;
    expect(offered(KindSegment.expense, selected: {income}), {
      ...of(CategoryNature.expense),
      income,
    });
  });

  test('T03 trocar o tipo tira a incompatível e mantém o resto', () {
    final income = of(CategoryNature.income).first;
    final expense = of(CategoryNature.expense).first;
    final selected = {income, expense, investmentCategoryId, null, 'fora'};

    expect(keepFitting(selected, all, KindSegment.expense), {
      expense,
      null,
      'fora',
    });
    expect(keepFitting(selected, all, KindSegment.income), {
      income,
      null,
      'fora',
    });
    expect(keepFitting(selected, all, KindSegment.all), selected);
  });
}
