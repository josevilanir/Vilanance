import 'package:finance_core/finance_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/home_widget/application/widget_summary.dart';
import 'package:vilanance/l10n/dates.dart';

void main() {
  setUpAll(initDateFormats);

  final month = YearMonth(2026, 12);

  TrackedOverview overview({
    int spent = 81240,
    int limit = 135000,
    bool tracked = true,
  }) => TrackedOverview(
    lines: [if (tracked) TrackedLine(categoryId: 'lazer', spentCents: spent)],
    spentCents: spent,
    limitCents: limit,
    awaitingCount: 0,
  );

  WidgetSummary summary(TrackedOverview value, {bool discreet = false}) =>
      WidgetSummary.from(value, month: month, discreet: discreet);

  test('R21.1 com teto leva gasto sobre tetos, porcentagem e faixa', () {
    final result = summary(overview());

    expect(result.month, month);
    expect(result.title, 'Dezembro');
    expect(result.value, 'R\$ 812,40 de R\$ 1.350,00');
    expect(result.percent, 60);
    expect(result.band, BudgetBand.within);
  });

  test('R21.1 sem teto leva só o gasto, sem barra', () {
    final result = summary(overview(limit: 0));

    expect(result.value, 'R\$ 812,40');
    expect(result.percent, isNull);
    expect(result.band, isNull);
  });

  test('R21.1 sem categoria acompanhada convida a escolher', () {
    final result = summary(overview(spent: 0, limit: 0, tracked: false));

    expect(result.value, 'Escolha o que acompanhar');
    expect(result.percent, isNull);
    expect(result.band, isNull);
  });

  test('R10.5 a porcentagem vai de 0 a 100 e a faixa segue o gasto', () {
    (int?, BudgetBand?) bar(int spent) {
      final result = summary(overview(spent: spent, limit: 10000));
      return (result.percent, result.band);
    }

    expect(bar(-500), (0, BudgetBand.within));
    expect(bar(7999), (79, BudgetBand.within));
    expect(bar(8000), (80, BudgetBand.attention));
    expect(bar(10000), (100, BudgetBand.attention));
    expect(bar(10001), (100, BudgetBand.exceeded));
    expect(bar(25000), (100, BudgetBand.exceeded));
  });

  test('R21.3 no modo discreto não vai número, porcentagem nem faixa', () {
    for (final value in [
      overview(),
      overview(limit: 0),
      overview(tracked: false),
    ]) {
      final result = summary(value, discreet: true);

      expect(result.title, 'Dezembro');
      expect(result.value, 'R\$ ••••');
      expect(result.percent, isNull);
      expect(result.band, isNull);
    }
  });

  test('R21.2 resumos com o mesmo conteúdo são iguais', () {
    expect(summary(overview()), summary(overview()));
    expect(summary(overview()).hashCode, summary(overview()).hashCode);
    expect(summary(overview()), isNot(summary(overview(spent: 1))));
  });
}
