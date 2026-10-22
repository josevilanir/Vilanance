import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/data_wipe.dart';
import '../../theme/components.dart';
import '../../theme/tokens.dart';

/// T07 Dados: apagar tudo com confirmação dupla (R13.6). Backup fica fora da
/// v0.1.
class DataSection extends ConsumerWidget {
  const DataSection({super.key});

  Future<bool> _confirm(
    BuildContext context, {
    required String title,
    required String body,
    required String action,
  }) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: context.colors.danger,
              ),
              onPressed: () => Navigator.pop(context, true),
              child: Text(action),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _wipe(BuildContext context, WidgetRef ref) async {
    final first = await _confirm(
      context,
      title: 'Apagar todos os dados?',
      body:
          'Lançamentos, recebimentos, contas, categorias, tetos e regras '
          'serão apagados deste aparelho.',
      action: 'Continuar',
    );
    if (!first || !context.mounted) return;
    final second = await _confirm(
      context,
      title: 'Tem certeza?',
      body:
          'Não dá para desfazer. O app volta ao começo, como recém-instalado.',
      action: 'Apagar tudo',
    );
    if (!second) return;
    // O app sai daqui sozinho: sem onboarding feito, tudo leva ao T01.
    await ref.read(wipeAllDataProvider)();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final danger = context.colors.danger;
    return Column(
      children: [
        const Overline('Dados', height: 40),
        ListTile(
          leading: Icon(Icons.delete_forever_outlined, color: danger),
          title: Text('Apagar todos os dados', style: TextStyle(color: danger)),
          onTap: () => _wipe(context, ref),
        ),
      ],
    );
  }
}
