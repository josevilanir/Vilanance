import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/dates.dart';
import '../../settings/application/settings_providers.dart';
import '../../theme/components.dart';
import '../application/suggestion_access.dart';

class UnreadNotices extends ConsumerWidget {
  const UnreadNotices({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(unreadNoticesProvider);
    if (unread.hasError) {
      return const _Note('Não consegui ler os avisos não entendidos.');
    }
    final notices = unread.value ?? const [];
    if (notices.isEmpty) return const SizedBox.shrink();
    final isDiscreet = ref.watch(discreetModeProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Overline('Avisos que não entendi', height: 40),
        const _Note(
          'Têm valor, mas não viraram sugestão. Confira se falta lançar algum.',
        ),
        if (isDiscreet)
          const _Note('Escondidos no modo discreto.')
        else
          for (final notice in notices)
            ListTile(
              title: Text(notice.rawText ?? ''),
              subtitle: Text(fullDate(notice.postedAt.toLocal())),
            ),
      ],
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
    child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
  );
}
