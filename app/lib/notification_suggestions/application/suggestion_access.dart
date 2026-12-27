import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/app_database.dart';
import '../../database/database_provider.dart';
import '../data/bank_notifications_bridge.dart';

enum SuggestionAccess { off, permissionMissing, on }

class SuggestionAccessNotifier extends AsyncNotifier<SuggestionAccess> {
  BankNotificationsBridge get _bridge =>
      ref.read(bankNotificationsBridgeProvider);

  @override
  Future<SuggestionAccess> build() => _read();

  Future<void> refresh() async {
    if (!ref.mounted) return;
    final next = await AsyncValue.guard(_read);
    if (ref.mounted) state = next;
  }

  Future<void> turnOn() async {
    try {
      final bridge = _bridge;
      await bridge.setEnabled(enabled: true);
      if (!(await bridge.status()).granted) await bridge.openSettings();
    } finally {
      await refresh();
    }
  }

  Future<void> turnOff() async {
    try {
      await _bridge.setEnabled(enabled: false);
    } finally {
      await refresh();
    }
  }

  Future<void> openAppInfo() => _bridge.openAppInfo();

  Future<SuggestionAccess> _read() async {
    final status = await _bridge.status();
    if (!status.enabled) return SuggestionAccess.off;
    return status.granted
        ? SuggestionAccess.on
        : SuggestionAccess.permissionMissing;
  }
}

final suggestionAccessProvider =
    AsyncNotifierProvider.autoDispose<
      SuggestionAccessNotifier,
      SuggestionAccess
    >(SuggestionAccessNotifier.new);

final unreadNoticesProvider = StreamProvider<List<SuggestionRow>>(
  (ref) => ref.watch(suggestionsRepositoryProvider).watchUnread(),
);
