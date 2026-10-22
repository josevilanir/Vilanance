import 'package:finance_core/finance_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../accounts/application/accounts_provider.dart';
import '../../categories/application/categories_provider.dart';
import '../../database/app_database.dart';
import '../../database/database_provider.dart';
import 'transactions_list_providers.dart';

final transactionProvider = StreamProvider.autoDispose
    .family<TransactionRow?, String>(
      (ref, id) => ref.watch(transactionsRepositoryProvider).watchById(id),
    );

/// Tudo que o T04 mostra além da própria linha.
@immutable
class TransactionDetail {
  const TransactionDetail({
    required this.row,
    required this.categories,
    required this.accounts,
    this.pairedManual,
    this.pairedImported,
    this.batch,
    this.installments = const [],
  });

  final TransactionRow row;

  /// Inclusive arquivadas, para mostrar; a escolha usa só as ativas.
  final List<CategoryRow> categories;
  final List<AccountRow> accounts;

  /// Importado: o manual que ele absorveu (R11.6).
  final TransactionRow? pairedManual;

  /// Manual conciliado: o importado que o absorveu.
  final TransactionRow? pairedImported;

  /// Lote de onde veio o importado.
  final ImportBatchRow? batch;

  /// Todas as parcelas do mesmo parcelamento, em ordem.
  final List<TransactionRow> installments;

  CategoryRow? get category =>
      categories.where((c) => c.id == row.categoryId).firstOrNull;
  AccountRow? get account =>
      accounts.where((a) => a.id == row.accountId).firstOrNull;

  bool get isManual => row.origin == TransactionOrigin.manual;

  /// Valor, data e conta só mudam em manual não conciliado (o serviço
  /// também barra).
  bool get coreEditable =>
      isManual && row.reconciliationStatus != ReconciliationStatus.reconciled;
}

final transactionDetailProvider = FutureProvider.autoDispose
    .family<TransactionDetail?, String>((ref, id) async {
      final row = await ref.watch(transactionProvider(id).future);
      if (row == null) return null;
      // "Separar" muda só o manual: observar os pares refaz o detalhe do
      // importado também.
      await ref.watch(pairedImportedIdsProvider.future);
      final transactions = ref.watch(transactionsRepositoryProvider);
      final batches = ref.watch(importBatchesRepositoryProvider);
      final isImported = row.origin == TransactionOrigin.imported;
      final paired = isImported
          ? await transactions.manualsAbsorbedBy({row.id})
          : const <TransactionRow>[];
      return TransactionDetail(
        row: row,
        categories: await ref.watch(allCategoriesProvider.future),
        accounts: await ref.watch(allAccountsProvider.future),
        pairedManual: paired.firstOrNull,
        pairedImported: row.reconciledWithId == null
            ? null
            : await transactions.byId(row.reconciledWithId!),
        batch: row.batchId == null ? null : await batches.byId(row.batchId!),
        installments: row.installmentGroupId == null
            ? const []
            : await transactions.byInstallmentGroup(row.installmentGroupId!),
      );
    });
