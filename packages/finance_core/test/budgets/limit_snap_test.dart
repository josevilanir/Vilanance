import 'package:finance_core/finance_core.dart';
import 'package:test/test.dart';

void main() {
  test('R10.12 até R\$ 1.000 o passo é de R\$ 10, no valor mais próximo', () {
    expect(snapLimit(45000), 45000);
    expect(snapLimit(45499), 45000);
    expect(snapLimit(45500), 46000);
    expect(snapLimit(99400), 99000);
    expect(snapLimit(99500), 100000);
    expect(snapLimit(100000), 100000);
  });

  test('R10.12 acima de R\$ 1.000 o passo é de R\$ 50', () {
    expect(snapLimit(100001), 100000);
    expect(snapLimit(102499), 100000);
    expect(snapLimit(102500), 105000);
    expect(snapLimit(347600), 350000);
  });

  test('R10.12 o mínimo é R\$ 10', () {
    expect(snapLimit(1), 1000);
    expect(snapLimit(0), 1000);
    expect(snapLimit(-5000), 1000);
  });

  test('R10.12 a régua vai ao dobro do limite', () {
    expect(limitScaleCents(spentCents: 10000, limitCents: 45000), 90000);
  });

  test('R10.12 a régua vai a 1,5 vez o gasto quando ele é maior', () {
    expect(limitScaleCents(spentCents: 80000, limitCents: 30000), 120000);
  });

  test('R10.12 a régua nunca é menor que R\$ 200', () {
    expect(limitScaleCents(spentCents: 0, limitCents: 0), 20000);
    expect(limitScaleCents(spentCents: -3000, limitCents: 5000), 20000);
  });

  test('R10.12 o fim da régua sobe para o passo seguinte', () {
    expect(limitScaleCents(spentCents: 0, limitCents: 12345), 25000);
    expect(limitScaleCents(spentCents: 13333, limitCents: 0), 20000);
    expect(limitScaleCents(spentCents: 33333, limitCents: 0), 50000);
    expect(limitScaleCents(spentCents: 0, limitCents: 50001), 105000);
    expect(limitScaleCents(spentCents: 66667, limitCents: 0), 105000);
  });

  test('R10.12 um passo acima ou abaixo muda de passo em R\$ 1.000', () {
    expect(nudgeLimit(10000, up: true), 11000);
    expect(nudgeLimit(100000, up: true), 105000);
    expect(nudgeLimit(105000, up: false), 100000);
    expect(nudgeLimit(100000, up: false), 99000);
  });

  test('R10.12 um passo a partir de valor quebrado cai no passo vizinho', () {
    expect(nudgeLimit(45999, up: true), 46000);
    expect(nudgeLimit(45999, up: false), 45000);
  });

  test('R10.12 um passo para baixo não passa do mínimo de R\$ 10', () {
    expect(nudgeLimit(1000, up: false), 1000);
    expect(nudgeLimit(500, up: false), 1000);
  });
}
