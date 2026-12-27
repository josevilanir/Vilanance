import 'package:finance_core/finance_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:statement_parser/statement_parser.dart';

import '../../database/database_provider.dart';
import '../../settings/data/settings_repository.dart';
import '../../transactions/data/transactions_repository.dart';
import '../data/bank_notifications_bridge.dart';
import '../data/suggestions_repository.dart';

class SuggestionIntake {
  SuggestionIntake({
    required BankNotificationsBridge bridge,
    required SuggestionsRepository suggestions,
    required TransactionsRepository transactions,
    required SettingsRepository settings,
    required DateTime Function() clock,
  }) : _bridge = bridge,
       _suggestions = suggestions,
       _transactions = transactions,
       _settings = settings,
       _clock = clock;

  final BankNotificationsBridge _bridge;
  final SuggestionsRepository _suggestions;
  final TransactionsRepository _transactions;
  final SettingsRepository _settings;
  final DateTime Function() _clock;

  Future<void> _queue = Future.value();
  bool _mustDisable = false;

  Future<void> collect() async {
    if (_bridge.isSupported) await _inOrder(_collect);
  }

  Future<void> eraseWith(Future<void> Function() wipe) async {
    if (_bridge.isSupported) await _tryDisable();
    await _inOrder(wipe);
    if (_mustDisable) await _tryDisable();
  }

  Future<void> _inOrder(Future<void> Function() task) {
    final result = _queue.then((_) => task());
    _queue = result.then((_) {}, onError: (_) {});
    return result;
  }

  Future<void> _tryDisable() async {
    _mustDisable = true;
    try {
      await _disable();
    } catch (error) {
      debugPrint('Falha ao desligar as sugestões: ${error.runtimeType}');
    }
  }

  Future<void> _disable() async {
    await _bridge.setEnabled(enabled: false);
    _mustDisable = false;
  }

  Future<void> _collect() async {
    if (_mustDisable) await _disable();
    if (!(await _settings.get()).onboardingDone) {
      if ((await _bridge.status()).enabled) await _disable();
      return;
    }
    final stored = <String>{};
    (Object, StackTrace)? failure;
    for (final notice in await _bridge.peek()) {
      try {
        await _store(notice);
        stored.add(notice.id);
      } catch (error, stack) {
        failure ??= (error, stack);
      }
    }
    if (stored.isNotEmpty) await _bridge.ack(stored);
    await _suggestions.pruneUnread(now: _clock());
    if (failure case (final error, final stack)) {
      Error.throwWithStackTrace(error, stack);
    }
  }

  Future<void> _store(QueuedNotice notice) async {
    final read = readBankNotice(
      package: notice.package,
      title: notice.title,
      text: notice.text,
    );
    if (read is IgnoredNotice) return;
    final stamp = NoticeStamp(
      noticeKey: notice.key,
      package: notice.package,
      fingerprint: noticeFingerprint(
        package: notice.package,
        title: notice.title,
        text: notice.text,
      ),
      postedAt: notice.postedAt,
    );
    await _transactions.atomically(() async {
      if (!(await _settings.get()).onboardingDone) return;
      final known = await _suggestions.stampsLike(
        noticeKey: stamp.noticeKey,
        fingerprint: stamp.fingerprint,
      );
      if (!isRepeatedNotice(stamp, known)) await _save(read, stamp, notice);
    });
  }

  Future<void> _save(
    BankNotice read,
    NoticeStamp stamp,
    QueuedNotice notice,
  ) async {
    switch (read) {
      case UnderstoodNotice():
        await _suggestions.saveUnderstood(
          noticeKey: stamp.noticeKey,
          package: stamp.package,
          fingerprint: stamp.fingerprint,
          postedAt: stamp.postedAt,
          amountCents: read.amountCents,
          merchant: read.merchant,
          kind: read.kind,
          installments: read.installments,
          now: _clock(),
        );
      case UnreadNotice():
        await _suggestions.saveUnread(
          noticeKey: stamp.noticeKey,
          package: stamp.package,
          fingerprint: stamp.fingerprint,
          postedAt: stamp.postedAt,
          rawText: '${notice.title}\n${notice.text}'.trim(),
          now: _clock(),
        );
      case IgnoredNotice():
        return;
    }
  }
}

final suggestionIntakeProvider = Provider(
  (ref) => SuggestionIntake(
    bridge: ref.watch(bankNotificationsBridgeProvider),
    suggestions: ref.watch(suggestionsRepositoryProvider),
    transactions: ref.watch(transactionsRepositoryProvider),
    settings: ref.watch(settingsRepositoryProvider),
    clock: ref.watch(clockProvider),
  ),
);
