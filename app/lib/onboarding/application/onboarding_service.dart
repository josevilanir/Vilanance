import 'package:drift/drift.dart' show Value;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../accounts/data/accounts_repository.dart';
import '../../budgets/application/tracking_service.dart';
import '../../categories/data/categories_repository.dart';
import '../../database/app_database.dart';
import '../../database/database_provider.dart';
import '../../settings/data/settings_repository.dart';
import '../../transactions/application/transactions_service.dart';

/// T01 passo 3: uma conta marcada. Cartão leva os dias de fechamento e
/// vencimento.
@immutable
class AccountChoice {
  const AccountChoice(
    this.name,
    this.institution,
    this.kind, {
    this.closingDay,
    this.dueDay,
  });

  final String name;
  final Institution institution;
  final AccountKind kind;
  final int? closingDay;
  final int? dueDay;

  bool get isCard => kind == AccountKind.creditCard;

  /// Cartão sem os dois dias (1 a 31) não segue.
  bool get isComplete =>
      !isCard || (_validDay(closingDay) && _validDay(dueDay));

  AccountChoice withDays({int? closingDay, int? dueDay}) => AccountChoice(
    name,
    institution,
    kind,
    closingDay: closingDay,
    dueDay: dueDay,
  );
}

bool _validDay(int? day) => day != null && day >= 1 && day <= 31;

/// T01 passo 3. A Carteira já existe (seed).
const accountPresets = [
  AccountChoice('Nubank Cartão', Institution.nubank, AccountKind.creditCard),
  AccountChoice('Nubank Conta', Institution.nubank, AccountKind.checking),
  AccountChoice('BB Cartão', Institution.bancoDoBrasil, AccountKind.creditCard),
  AccountChoice('BB Corrente', Institution.bancoDoBrasil, AccountKind.checking),
];

/// Tudo o que o T01 grava, de uma vez, no fim.
@immutable
class OnboardingDraft {
  const OnboardingDraft({
    this.biometrics = false,
    this.accounts = const [],
    this.tracked,
    this.budgets = const {},
    this.referenceIncomeCents,
  });

  final bool biometrics;
  final List<AccountChoice> accounts;

  /// Ids das categorias acompanhadas. Nulo = não mexeu: valem as do banco
  /// (R3.2).
  final Set<String>? tracked;

  /// Teto opcional (valor fixo) por categoria acompanhada.
  final Map<String, int> budgets;
  final int? referenceIncomeCents;

  OnboardingDraft copyWith({
    bool? biometrics,
    List<AccountChoice>? accounts,
    Set<String>? tracked,
    Map<String, int>? budgets,
    Value<int?>? referenceIncomeCents,
  }) => OnboardingDraft(
    biometrics: biometrics ?? this.biometrics,
    accounts: accounts ?? this.accounts,
    tracked: tracked ?? this.tracked,
    budgets: budgets ?? this.budgets,
    referenceIncomeCents: referenceIncomeCents == null
        ? this.referenceIncomeCents
        : referenceIncomeCents.value,
  );
}

/// T01: grava contas, acompanhamento (R3.1–R3.3), tetos, renda de referência
/// (R10.3) e biometria (R13.1) numa transação só, e marca o onboarding como
/// feito.
class OnboardingService {
  OnboardingService({
    required AccountsRepository accounts,
    required CategoriesRepository categories,
    required SettingsRepository settings,
    required TrackingService tracking,
    required InTransaction inTransaction,
    required DateTime Function() clock,
  }) : _accounts = accounts,
       _categories = categories,
       _settings = settings,
       _tracking = tracking,
       _inTransaction = inTransaction,
       _clock = clock;

  final AccountsRepository _accounts;
  final CategoriesRepository _categories;
  final SettingsRepository _settings;
  final TrackingService _tracking;
  final InTransaction _inTransaction;
  final DateTime Function() _clock;

  Future<void> complete(OnboardingDraft draft) => _inTransaction(() async {
    for (final a in draft.accounts) {
      if (!a.isComplete) {
        throw ArgumentError.value(a.name, 'accounts', 'cartão sem os dias');
      }
      await _accounts.create(
        name: a.name,
        institution: a.institution,
        kind: a.kind,
        closingDay: a.closingDay,
        dueDay: a.dueDay,
        now: _clock(),
      );
    }
    final tracked = draft.tracked;
    if (tracked != null) {
      for (final c in await _categories.all()) {
        if (c.archived || !isTrackable(c.systemKey, c.nature)) continue;
        final wanted = tracked.contains(c.id);
        if (wanted != c.tracked) {
          await _tracking.setTracked(c.id, tracked: wanted);
        }
      }
    }
    for (final MapEntry(key: id, value: cents) in draft.budgets.entries) {
      if (tracked != null && !tracked.contains(id)) continue;
      await _tracking.setBudget(id, BudgetTarget.fixed(cents));
    }
    await _settings.update(
      AppSettingsCompanion(
        biometricsEnabled: Value(draft.biometrics),
        referenceIncomeCents: Value(draft.referenceIncomeCents),
        onboardingDone: const Value(true),
      ),
    );
  });
}

final onboardingServiceProvider = Provider(
  (ref) => OnboardingService(
    accounts: ref.watch(accountsRepositoryProvider),
    categories: ref.watch(categoriesRepositoryProvider),
    settings: ref.watch(settingsRepositoryProvider),
    tracking: ref.watch(trackingServiceProvider),
    inTransaction: ref.watch(appDatabaseProvider).transaction,
    clock: ref.watch(clockProvider),
  ),
);
