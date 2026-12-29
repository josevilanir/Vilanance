import 'dart:async';

import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../accounts/application/accounts_provider.dart';
import '../../database/app_database.dart';
import '../../months/application/selected_month_provider.dart';
import '../../shell/routes.dart';
import '../application/batch_confirmation_service.dart';
import '../application/batch_reconciliation_service.dart';
import '../application/receipt_providers.dart';
import 'receipt_body.dart';
import 'receipt_footer.dart';

/// O resultado do recebimento (T05), numa tela só. Ao abrir, concilia o lote
/// (R11.1, idempotente por `reconciledAt`); trocar a conta zera a marca e a
/// conciliação roda de novo. "Confirmar e fechar período" grava tudo (R11.6).
class ReceiptResult extends ConsumerStatefulWidget {
  const ReceiptResult({required this.batch, super.key});

  final ImportBatchRow batch;

  @override
  ConsumerState<ReceiptResult> createState() => _ReceiptResultState();
}

class _ReceiptResultState extends ConsumerState<ReceiptResult> {
  var _reconciling = false;
  var _confirming = false;
  var _detailsOpen = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    if (widget.batch.reconciledAt == null) unawaited(_reconcile());
  }

  @override
  void didUpdateWidget(ReceiptResult oldWidget) {
    super.didUpdateWidget(oldWidget);
    final reset =
        widget.batch.reconciledAt == null &&
        oldWidget.batch.reconciledAt != null;
    if (reset) unawaited(_reconcile());
  }

  Future<void> _reconcile() async {
    if (_reconciling) return;
    _reconciling = true;
    try {
      await ref
          .read(batchReconciliationServiceProvider)
          .ensureReconciled(widget.batch.id);
      if (mounted) setState(() => _error = null);
    } on Object catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      _reconciling = false;
    }
  }

  Future<void> _confirm() async {
    setState(() => _confirming = true);
    final end = widget.batch.periodEnd!;
    try {
      await ref
          .read(batchConfirmationServiceProvider)
          .confirm(
            widget.batch.id,
            keptManualIds: ref.read(keptManualsProvider(widget.batch.id)),
          );
    } on Object catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Não consegui confirmar: $e')));
      return;
    } finally {
      if (mounted) setState(() => _confirming = false);
    }
    if (!mounted) return;
    ref.read(selectedMonthProvider.notifier).show(YearMonth.of(end));
    context.go(Routes.home);
  }

  @override
  Widget build(BuildContext context) {
    final batch = widget.batch;
    if (batch.reconciledAt == null) {
      return _error == null
          ? const Center(child: CircularProgressIndicator())
          : _Failure(
              'Não consegui conciliar o arquivo: $_error',
              onRetry: () => unawaited(_reconcile()),
            );
    }
    final staged = ref.watch(stagedBatchProvider(batch.id)).value;
    final summary = ref.watch(confirmationSummaryProvider(batch.id));
    final accounts = ref.watch(accountsProvider).value ?? const <AccountRow>[];
    final card =
        accounts.where((a) => a.id == batch.accountId).firstOrNull?.kind ==
        AccountKind.creditCard;
    final value = summary.value;
    if (staged == null || value == null) {
      return summary.hasError
          ? _Failure('Não consegui montar o resumo: ${summary.error}')
          : const Center(child: CircularProgressIndicator());
    }
    return ScaffoldMessenger(
      child: Scaffold(
        body: ReceiptBody(
          batch: batch,
          staged: staged,
          summary: value,
          card: card,
          detailsOpen: _detailsOpen,
          onToggleDetails: () => setState(() => _detailsOpen = !_detailsOpen),
        ),
        bottomNavigationBar: ReceiptFooter(
          label: 'Confirmar e fechar período',
          onPressed: _confirming ? null : _confirm,
        ),
      ),
    );
  }
}

class _Failure extends StatelessWidget {
  const _Failure(this.message, {this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          if (onRetry != null)
            TextButton(onPressed: onRetry, child: const Text('Tentar de novo')),
        ],
      ),
    ),
  );
}
