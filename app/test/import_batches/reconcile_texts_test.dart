import 'package:finance_core/finance_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/import_batches/application/batch_reconciliation_service.dart';
import 'package:vilanance/import_batches/presentation/reading_parts.dart';
import 'package:vilanance/import_batches/presentation/reconcile_texts.dart';
import 'package:vilanance/l10n/dates.dart';

void main() {
  setUpAll(initDateFormats);

  test('R11.3 diferença do par', () {
    expect(differenceText(800), r'+ R$ 8,00');
    expect(differenceText(-250), r'− R$ 2,50');
    expect(differenceText(0), 'mesmo valor');
  });

  test('R11.5 aviso de parcelamento diferente', () {
    final manual = ManualEntry(
      id: 'm',
      accountId: 'c',
      date: DateTime.utc(2026, 10, 15),
      amountCents: -120000,
      status: ReconciliationStatus.awaiting,
      createdAt: DateTime.utc(2026, 10, 15),
      cleanDescription: 'Celular',
    );
    final imported = ImportedEntry(
      id: 'i',
      accountId: 'c',
      date: DateTime.utc(2026, 10, 15),
      amountCents: -12000,
      originalDescription: 'MAGALU 01/10',
      type: TransactionType.purchase,
      installment: Installment(1, 10),
    );
    expect(
      pairWarningText(evaluatePair(manual, imported)!),
      'Lançado à vista, veio parcelado em 10x',
    );
  });

  test('R11.9 e R11.8 concordam em número', () {
    expect(
      notLaunchedText(1, 'Lazer'),
      'Você não tinha lançado este gasto de Lazer',
    );
    expect(
      notLaunchedText(3, 'Lazer'),
      'Você não tinha lançado estes 3 gastos de Lazer',
    );
    expect(
      awaitingNextText(5, DateTime.utc(2026, 10, 25), card: true),
      '5 lançamentos depois de 25/10 aguardam a próxima fatura',
    );
    expect(
      awaitingNextText(1, DateTime.utc(2026, 10, 25), card: false),
      '1 lançamento depois de 25/10 aguarda o próximo extrato',
    );
  });

  test('Etapa 2 prévia da conciliação', () {
    expect(
      previewText(
        const ReconciliationPreview(found: 12, toConfirm: 2, notFound: 1),
      ),
      '12 dos seus lançamentos foram encontrados · 2 precisam de '
      'confirmação · 1 não apareceu',
    );
    expect(
      previewText(
        const ReconciliationPreview(found: 0, toConfirm: 0, notFound: 0),
      ),
      'Nenhum lançamento seu para conferir neste período.',
    );
  });
}
