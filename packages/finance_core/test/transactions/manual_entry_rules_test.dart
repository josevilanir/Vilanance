import 'package:finance_core/finance_core.dart';
import 'package:test/test.dart';

final today = DateTime.utc(2026, 10, 19);

void main() {
  test('R9.4 cartão e conta aguardam; Carteira nunca concilia', () {
    expect(
      initialReconciliationStatus(AccountKind.creditCard),
      ReconciliationStatus.awaiting,
    );
    expect(
      initialReconciliationStatus(AccountKind.checking),
      ReconciliationStatus.awaiting,
    );
    expect(
      initialReconciliationStatus(AccountKind.wallet),
      ReconciliationStatus.none,
    );
  });

  test('R9.11 data futura é bloqueada; mês completo só avisa', () {
    expect(
      checkManualDate(
        DateTime.utc(2026, 10, 20),
        today: today,
        monthIsComplete: false,
      ),
      ManualDateCheck.future,
    );
    expect(
      checkManualDate(
        DateTime.utc(2026, 9, 2),
        today: today,
        monthIsComplete: true,
      ),
      ManualDateCheck.completeMonthWarning,
    );
    expect(
      checkManualDate(today, today: today, monthIsComplete: false),
      ManualDateCheck.ok,
    );
  });

  test('T06 valida valor, categoria e data', () {
    expect(
      validateManualEntry(
        amountCents: 0,
        categoryId: null,
        date: DateTime.utc(2026, 10, 25),
        today: today,
      ),
      [
        ManualEntryError.amountNotPositive,
        ManualEntryError.categoryMissing,
        ManualEntryError.futureDate,
      ],
    );
    expect(
      validateManualEntry(
        amountCents: 3750,
        categoryId: 'lazer',
        date: today,
        today: today,
      ),
      isEmpty,
    );
  });

  test('R9.3 descrição vazia vira o nome da categoria', () {
    expect(manualDescription('  ', 'Lazer'), 'Lazer');
    expect(manualDescription(null, 'Lazer'), 'Lazer');
    expect(manualDescription(' Cinema ', 'Lazer'), 'Cinema');
  });

  group('R9.7 parcelado', () {
    test('R\$ 1.200 em 10x vira 10 parcelas de R\$ 120', () {
      final parts = splitIntoInstallments(-120000, 10);
      expect(parts, hasLength(10));
      expect(parts.every((p) => p.amountCents == -12000), isTrue);
      expect(parts.last.installment, Installment(10, 10));
    });

    test('centavos que sobram vão para a primeira e a soma bate', () {
      final parts = splitIntoInstallments(-100000, 3);
      expect(parts.map((p) => p.amountCents), [-33334, -33333, -33333]);
      expect(parts.fold<int>(0, (s, p) => s + p.amountCents), -100000);
    });

    test('exige 2 ou mais parcelas', () {
      expect(() => splitIntoInstallments(1000, 1), throwsArgumentError);
    });
  });

  group('§6 / R3 categorias', () {
    test('R3.2 acompanhadas por padrão', () {
      final defaults = SystemCategory.values
          .where((c) => c.trackedByDefault)
          .toSet();
      expect(defaults, {
        SystemCategory.restaurants,
        SystemCategory.leisure,
        SystemCategory.shopping,
      });
    });

    test('R3.6 entradas e categorias técnicas não são acompanháveis', () {
      expect(SystemCategory.salary.canBeTracked, isFalse);
      expect(SystemCategory.feesAndInterest.canBeTracked, isFalse);
      expect(SystemCategory.undetailedBill.canBeTracked, isFalse);
      expect(SystemCategory.groceries.canBeTracked, isTrue);
      expect(isTrackable(null, CategoryNature.expense), isTrue);
      expect(isTrackable(null, CategoryNature.income), isFalse);
    });

    test('R15.1 investimento e resgate não são acompanháveis', () {
      for (final category in [
        SystemCategory.investment,
        SystemCategory.investmentWithdrawal,
      ]) {
        expect(category.canBeTracked, isFalse);
        expect(category.trackedByDefault, isFalse);
      }
    });

    test('R3.3 teto só em categoria acompanhada e acompanhável', () {
      expect(canHaveBudget(tracked: true, trackable: true), isTrue);
      expect(canHaveBudget(tracked: false, trackable: true), isFalse);
      expect(canHaveBudget(tracked: true, trackable: false), isFalse);
    });

    test('T09 as que o app atribui sozinho não são arquivadas', () {
      expect(SystemCategory.values.where((c) => !c.canBeArchived).toSet(), {
        SystemCategory.feesAndInterest, // §5.2 IOF, tarifa
        SystemCategory.transfers, // §5.2 Pix/TED para terceiros
        SystemCategory.undetailedBill, // R2.1
        SystemCategory.other, // R7.4
        SystemCategory.otherIncome, // R7.4
        SystemCategory.investment,
        SystemCategory.investmentWithdrawal,
      });
      for (final type in TransactionType.values) {
        expect(uncategorizedFallback(type).canBeArchived, isFalse);
        expect(categoryForType(type)?.canBeArchived ?? false, isFalse);
      }
    });

    test('§6 tem 19 categorias de gasto e 6 de entrada', () {
      final expense = SystemCategory.values.where(
        (c) => c.nature == CategoryNature.expense,
      );
      expect(expense, hasLength(19));
      expect(SystemCategory.values.length - expense.length, 6);
    });
  });
}
