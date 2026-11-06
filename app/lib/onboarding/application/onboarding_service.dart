import 'package:drift/drift.dart' show Value;
import 'package:finance_core/finance_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../accounts/data/accounts_repository.dart';
import '../../database/app_database.dart';
import '../../database/database_provider.dart';
import '../../settings/data/settings_repository.dart';
import '../../transactions/application/transactions_service.dart';

/// T01 passo 2: uma conta marcada. Cartão leva os dias de fechamento e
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
  bool get isComplete => hasValidBillingDays(kind, closingDay, dueDay);

  AccountChoice withDays({int? closingDay, int? dueDay}) => AccountChoice(
    name,
    institution,
    kind,
    closingDay: closingDay,
    dueDay: dueDay,
  );
}

/// T01 passo 2. A Carteira já existe (seed).
const accountPresets = [
  AccountChoice('Nubank Cartão', Institution.nubank, AccountKind.creditCard),
  AccountChoice('Nubank Conta', Institution.nubank, AccountKind.checking),
  AccountChoice('BB Cartão', Institution.bancoDoBrasil, AccountKind.creditCard),
  AccountChoice('BB Corrente', Institution.bancoDoBrasil, AccountKind.checking),
];

/// Tudo o que o T01 grava, de uma vez, no fim.
@immutable
class OnboardingDraft {
  const OnboardingDraft({this.biometrics = false, this.accounts = const []});

  final bool biometrics;
  final List<AccountChoice> accounts;

  OnboardingDraft copyWith({bool? biometrics, List<AccountChoice>? accounts}) =>
      OnboardingDraft(
        biometrics: biometrics ?? this.biometrics,
        accounts: accounts ?? this.accounts,
      );
}

/// T01: grava contas e biometria (R13.1) numa transação só, e marca o
/// onboarding como feito. O acompanhamento nasce do seed (R3.2); tetos e renda
/// de referência se configuram depois, em T12.
class OnboardingService {
  OnboardingService({
    required AccountsRepository accounts,
    required SettingsRepository settings,
    required InTransaction inTransaction,
    required DateTime Function() clock,
  }) : _accounts = accounts,
       _settings = settings,
       _inTransaction = inTransaction,
       _clock = clock;

  final AccountsRepository _accounts;
  final SettingsRepository _settings;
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
    await _settings.update(
      AppSettingsCompanion(
        biometricsEnabled: Value(draft.biometrics),
        onboardingDone: const Value(true),
      ),
    );
  });
}

final onboardingServiceProvider = Provider(
  (ref) => OnboardingService(
    accounts: ref.watch(accountsRepositoryProvider),
    settings: ref.watch(settingsRepositoryProvider),
    inTransaction: ref.watch(appDatabaseProvider).transaction,
    clock: ref.watch(clockProvider),
  ),
);
