import 'package:finance_core/finance_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/app_database.dart';
import '../../database/database_provider.dart';
import 'manual_entry_service.dart';

/// O que o + Lançar oferece para escolher.
@immutable
class LancarOptions {
  const LancarOptions({
    required this.tracked,
    required this.others,
    required this.income,
    required this.accounts,
    required this.defaultAccountId,
  });

  /// R3.5: acompanhadas numa linha; as outras de gasto recolhidas.
  final List<CategoryRow> tracked;
  final List<CategoryRow> others;
  final List<CategoryRow> income;
  final List<AccountRow> accounts;

  /// R9.3: a última conta usada, se ainda ativa.
  final String defaultAccountId;

  List<CategoryRow> get all => [...tracked, ...others, ...income];
}

final lancarOptionsProvider = FutureProvider.autoDispose<LancarOptions>((
  ref,
) async {
  final categories = await ref.watch(categoriesRepositoryProvider).all();
  final accounts = await ref.watch(accountsRepositoryProvider).active();
  final settings = await ref.watch(settingsRepositoryProvider).get();
  final active = categories.where((c) => !c.archived);
  final expense = active.where((c) => c.nature == CategoryNature.expense);
  final wallet = accounts.firstWhere((a) => a.kind == AccountKind.wallet);
  final last = settings.lastManualAccountId;
  return LancarOptions(
    tracked: expense.where((c) => c.tracked).toList(),
    others: expense.where((c) => !c.tracked).toList(),
    income: active.where((c) => c.nature == CategoryNature.income).toList(),
    accounts: accounts,
    defaultAccountId: accounts.any((a) => a.id == last) ? last! : wallet.id,
  );
});

/// Estado do formulário do T06.
@immutable
class LancarForm {
  const LancarForm({
    required this.date,
    this.amountCents = 0,
    this.categoryId,
    this.categoryTouched = false,
    this.accountId,
    this.description = '',
    this.installments = 1,
    this.note = '',
    this.income = false,
    this.ownTransfer = false,
    this.errors = const [],
    this.generation = 0,
  });

  final int amountCents;
  final String? categoryId;

  /// A pessoa escolheu a categoria: a sugestão por descrição (R9.8) não
  /// sobrescreve.
  final bool categoryTouched;

  /// Nulo = a conta padrão de [LancarOptions.defaultAccountId].
  final String? accountId;
  final DateTime date;
  final String description;
  final int installments;
  final String note;
  final bool income;
  final bool ownTransfer;
  final List<ManualEntryError> errors;

  /// Muda a cada "Salvar e lançar outro": a tela recria os campos de texto.
  final int generation;

  LancarForm copyWith({
    int? amountCents,
    String? categoryId,
    bool clearCategory = false,
    bool? categoryTouched,
    String? accountId,
    DateTime? date,
    String? description,
    int? installments,
    String? note,
    bool? income,
    bool? ownTransfer,
    List<ManualEntryError>? errors,
  }) => LancarForm(
    amountCents: amountCents ?? this.amountCents,
    categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
    categoryTouched: categoryTouched ?? this.categoryTouched,
    accountId: accountId ?? this.accountId,
    date: date ?? this.date,
    description: description ?? this.description,
    installments: installments ?? this.installments,
    note: note ?? this.note,
    income: income ?? this.income,
    ownTransfer: ownTransfer ?? this.ownTransfer,
    errors: errors ?? this.errors,
    generation: generation,
  );
}

/// Com o que a sheet abre: a categoria do "+" de uma linha do Início e, no
/// "Esqueceu algo?" do recebimento (R4.10), o lote em staging.
typedef LancarArgs = ({String? categoryId, String? batchId});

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
  );

  DateTime _today() {
    final now = ref.read(clockProvider)();
    return DateTime.utc(now.year, now.month, now.day);
  }

  void setAmount(int cents) =>
      state = state.copyWith(amountCents: cents, errors: const []);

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

  void setOwnTransfer(bool value) => state = state.copyWith(ownTransfer: value);

  /// Entrada usa outras categorias e não parcela (R3.6, R9.7).
  void setIncome(bool value) => state = state.copyWith(
    income: value,
    installments: 1,
    clearCategory: true,
    categoryTouched: false,
  );

  /// R9.8: descrição com regra preenche a categoria, se a pessoa ainda não
  /// escolheu uma.
  Future<void> setDescription(String text) async {
    state = state.copyWith(description: text);
    if (state.categoryTouched || state.income) return;
    final suggested = await _service.suggestCategory(text);
    if (!ref.mounted || state.categoryTouched || state.description != text) {
      return;
    }
    state = suggested == null
        ? state.copyWith(clearCategory: true)
        : state.copyWith(categoryId: suggested);
  }

  /// Grava; com erro, os erros ficam no estado para a tela mostrar.
  Future<ManualEntryResult> submit(String defaultAccountId) async {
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
      ),
    );
    if (result is ManualEntryRejected && ref.mounted) {
      state = state.copyWith(errors: result.errors);
    }
    return result;
  }

  /// "Salvar e lançar outro": mantém conta, data e categoria.
  void resetForNext() => state = LancarForm(
    date: state.date,
    accountId: state.accountId,
    categoryId: state.categoryId,
    categoryTouched: state.categoryTouched,
    income: state.income,
    generation: state.generation + 1,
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
