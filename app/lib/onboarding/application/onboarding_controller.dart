import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'onboarding_service.dart';

/// T01 passo 5: o que abrir quando o app aparecer.
enum StartAction { lancar, receive }

/// Uso único: o shell consome ao montar, depois do onboarding.
class PendingStartAction extends Notifier<StartAction?> {
  @override
  StartAction? build() => null;

  void set(StartAction? action) => state = action;

  StartAction? take() {
    final action = state;
    state = null;
    return action;
  }
}

final pendingStartActionProvider =
    NotifierProvider<PendingStartAction, StartAction?>(PendingStartAction.new);

/// O rascunho do T01, preenchido passo a passo e gravado no fim.
class OnboardingController extends Notifier<OnboardingDraft> {
  @override
  OnboardingDraft build() => const OnboardingDraft();

  void setBiometrics({required bool enabled}) =>
      state = state.copyWith(biometrics: enabled);

  /// Passo 3: marcar ou desmarcar uma conta da lista.
  void toggleAccount(AccountChoice preset, {required bool selected}) {
    final rest = state.accounts.where((a) => a.name != preset.name);
    state = state.copyWith(accounts: [...rest, if (selected) preset]);
  }

  void setDays(String accountName, {int? closingDay, int? dueDay}) =>
      state = state.copyWith(
        accounts: [
          for (final a in state.accounts)
            a.name == accountName
                ? a.withDays(closingDay: closingDay, dueDay: dueDay)
                : a,
        ],
      );

  /// Passo 4. [current] é o conjunto em tela (o do banco até a primeira
  /// mudança).
  void setTracked(
    String categoryId, {
    required bool tracked,
    required Set<String> current,
  }) => state = state.copyWith(
    tracked: tracked
        ? {...current, categoryId}
        : ({...current}..remove(categoryId)),
  );

  void setBudget(String categoryId, int? cents) => state = state.copyWith(
    budgets: {
      for (final MapEntry(:key, :value) in state.budgets.entries)
        if (key != categoryId) key: value,
      categoryId: ?cents,
    },
  );

  void setReferenceIncome(int? cents) =>
      state = state.copyWith(referenceIncomeCents: Value(cents));

  /// Grava tudo. O app sai do T01 sozinho quando o onboarding fica feito.
  Future<void> finish(StartAction? next) async {
    final pending = ref.read(pendingStartActionProvider.notifier)..set(next);
    try {
      await ref.read(onboardingServiceProvider).complete(state);
    } catch (_) {
      pending.set(null);
      rethrow;
    }
  }
}

final onboardingControllerProvider =
    NotifierProvider.autoDispose<OnboardingController, OnboardingDraft>(
      OnboardingController.new,
    );
