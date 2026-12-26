import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../categories/application/categories_provider.dart';
import '../../database/database_provider.dart';
import '../../settings/application/settings_providers.dart';
import '../../theme/tokens.dart';
import '../application/people_providers.dart';
import '../application/person_summary.dart';
import '../data/text_sharer.dart';

const chargeNeedsValuesMessage = 'Para cobrar, desligue o modo discreto.';
const _readFailed = 'Não consegui ler os dados desta pessoa.';
const _nothingDue = 'Não há nada a cobrar até este mês.';
const _shareFailed = 'Não consegui compartilhar.';

Future<void> showSharePreviewSheet(BuildContext context, String personId) {
  final messenger = ScaffoldMessenger.of(context);
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _SharePreview(personId: personId, messenger: messenger),
  );
}

class _SharePreview extends ConsumerStatefulWidget {
  const _SharePreview({required this.personId, required this.messenger});

  final String personId;
  final ScaffoldMessengerState messenger;

  @override
  ConsumerState<_SharePreview> createState() => _SharePreviewState();
}

class _SharePreviewState extends ConsumerState<_SharePreview> {
  var _isSending = false;
  String? _error;

  Future<void> _share(String text) async {
    if (_isSending) return;
    final route = ModalRoute.of(context);
    final navigator = Navigator.of(context);
    final messenger = widget.messenger;
    setState(() {
      _isSending = true;
      _error = null;
    });
    String? failure;
    try {
      await ref.read(textSharerProvider).share(text);
    } on TextShareException catch (e) {
      failure = e.message;
    } on Object catch (error, stack) {
      debugPrint('Falha ao compartilhar: ${error.runtimeType}\n$stack');
      failure = _shareFailed;
    }
    if (!mounted) {
      if (failure != null && messenger.mounted) {
        messenger.showSnackBar(SnackBar(content: Text(failure)));
      }
      return;
    }
    setState(() {
      _isSending = false;
      _error = failure;
    });
    if (failure == null && (route?.isCurrent ?? false)) navigator.pop();
  }

  ({String? text, String? notice}) _content() {
    final people = ref.watch(allPeopleProvider);
    final entries = ref.watch(personEntriesProvider(widget.personId));
    final categories = ref.watch(allCategoriesProvider);
    ref.watch(personBalancesProvider);
    if (ref.watch(discreetModeProvider)) {
      return (text: null, notice: chargeNeedsValuesMessage);
    }
    if (people.hasError || entries.hasError || categories.hasError) {
      return (text: null, notice: _readFailed);
    }
    final person = people.value
        ?.where((p) => p.id == widget.personId)
        .firstOrNull;
    final items = entries.value;
    final known = categories.value;
    if (person == null || items == null || known == null) {
      return (text: null, notice: null);
    }
    final charge = chargeOf(
      name: person.name,
      entries: items,
      categoryNames: [for (final c in known) c.name],
      currentMonth: YearMonth.of(ref.watch(clockProvider)()),
    );
    return charge.dueCents > 0
        ? (text: chargeText(charge), notice: null)
        : (text: null, notice: _nothingDue);
  }

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    final (:text, :notice) = _content();
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        16 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('O que será enviado', style: styles.titleMedium),
                  const SizedBox(height: 12),
                  if (text ?? notice case final shown?)
                    Text(
                      shown,
                      key: const Key('charge-preview'),
                      style: styles.bodyMedium,
                    )
                  else
                    const Center(child: CircularProgressIndicator()),
                ],
              ),
            ),
          ),
          if (_error case final error?)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  error,
                  style: styles.bodyMedium!.copyWith(
                    color: context.colors.danger,
                  ),
                ),
              ),
            ),
          if (text != null)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: FilledButton(
                onPressed: _isSending ? null : () => _share(text),
                child: const Text('Compartilhar'),
              ),
            ),
        ],
      ),
    );
  }
}
