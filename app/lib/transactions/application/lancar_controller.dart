import 'package:finance_core/finance_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/database_provider.dart';
import '../../people/application/owner_choice.dart';
import '../data/transactions_repository.dart';
import 'lancar_form.dart';
import 'manual_entry_service.dart';

export 'lancar_form.dart';
export 'lancar_options.dart';

typedef LancarArgs = ({
  String? categoryId,
  String? batchId,
  OwnerChoice? owner,
});

/// Um controlador por abertura da sheet.
class LancarController extends Notifier<LancarForm> {
  LancarController(this.args);

  final LancarArgs args;

  ManualEntryService get _service => ref.read(manualEntryServiceProvider);

  @override
  LancarForm build() => LancarForm(
    date: _today(),
    categoryId: args.categoryId,
    categoryTouched: args.categoryId != null,
    owner: args.owner ?? const OwnerMine(),
  );

  DateTime _today() {
    final now = ref.read(clockProvider)();
    return DateTime.utc(now.year, now.month, now.day);
  }

  void setAmount(int cents) => state = state.copyWith(
    amountCents: cents,
    ownerRefused: false,
    errors: const [],
  );

  void setCategory(String id) => state = state.copyWith(
    categoryId: id,
    categoryTouched: true,
    errors: const [],
  );

  void setAccount(String id) => state = state.copyWith(accountId: id);

  void setDate(DateTime date) => state = state.copyWith(
    date: DateTime.utc(date.year, date.month, date.day),
    errors: const [],
  );

  void setInstallments(int n) => state = state.copyWith(installments: n);

  void setNote(String note) => state = state.copyWith(note: note);

  void setOwner(OwnerChoice owner) =>
      state = state.copyWith(owner: owner, ownerRefused: false);

  void setOwnTransfer(bool value) => state = state.copyWith(
    ownTransfer: value,
    owner: _ownerAfter(income: state.income, ownTransfer: value),
  );

  /// Entrada usa outras categorias e não parcela (R3.6, R9.7).
  void setIncome(bool value) => state = state.copyWith(
    income: value,
    installments: 1,
    clearCategory: true,
    categoryTouched: false,
    owner: _ownerAfter(income: value, ownTransfer: state.ownTransfer),
  );

  OwnerChoice _ownerAfter({required bool income, required bool ownTransfer}) =>
      income || ownTransfer
      ? const OwnerMine()
      : args.owner ?? const OwnerMine();

  /// R9.8: descrição com regra preenche a categoria, se a pessoa ainda não
  /// escolheu uma.
  Future<void> setDescription(String text) async {
    state = state.copyWith(description: text);
    if (state.categoryTouched || state.income) return;
    final suggested = await _service.suggestCategory(text);
    if (!ref.mounted || state.categoryTouched || state.description != text) {
      return;
    }
    final dropsOwner =
        isInvestmentCategory(suggested) && state.owner is! OwnerMine;
    state = suggested == null || dropsOwner
        ? state.copyWith(clearCategory: true)
        : state.copyWith(categoryId: suggested);
  }

  /// Grava; com erro, os erros ficam no estado para a tela mostrar.
  Future<ManualEntryResult> submit(String defaultAccountId) async {
    if (!state.ownerFits) {
      state = state.copyWith(ownerRefused: true);
      return const ManualEntryRejected([]);
    }
    final result = await _service.save(
      ManualEntryDraft(
        amountCents: state.amountCents,
        categoryId: state.categoryId,
        accountId: state.accountId ?? defaultAccountId,
        date: state.date,
        description: state.description,
        installments: state.installments,
        note: state.note,
        income: state.income,
        ownTransfer: state.ownTransfer,
        batchId: args.batchId,
        shares: state.effectiveOwner.sharesFor(state.amountCents),
      ),
    );
    if (result is ManualEntryRejected && ref.mounted) {
      state = state.copyWith(errors: result.errors);
    }
    return result;
  }

  void resetForNext() => state = LancarForm(
    date: state.date,
    accountId: state.accountId,
    categoryId: state.categoryId,
    categoryTouched: state.categoryTouched,
    income: state.income,
    owner: args.owner == null ? const OwnerMine() : state.owner,
  );
}

final lancarControllerProvider = NotifierProvider.autoDispose
    .family<LancarController, LancarForm, LancarArgs>(LancarController.new);

/// R10.9: prévia do teto para o que está no formulário.
final budgetPreviewProvider = FutureProvider.autoDispose
    .family<BudgetPreview?, ({String categoryId, DateTime date, int cents})>(
      (ref, args) => ref
          .watch(manualEntryServiceProvider)
          .preview(
            categoryId: args.categoryId,
            date: args.date,
            amountCents: args.cents,
          ),
    );

/// R9.9: descrições já usadas que começam com o texto digitado.
final descriptionSuggestionsProvider = FutureProvider.autoDispose
    .family<List<String>, String>(
      (ref, prefix) =>
          ref.watch(manualEntryServiceProvider).descriptionSuggestions(prefix),
    );
