import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../categories/application/categories_provider.dart';
import '../../database/seed.dart';
import '../../theme/tokens.dart';

class YieldNote extends StatelessWidget {
  const YieldNote({super.key});

  @override
  Widget build(BuildContext context) => const _Note(
    'O app não vê o rendimento dentro da corretora: o guardado é o que você '
    'aplicou menos o que resgatou.',
  );
}

class NothingSavedNote extends ConsumerWidget {
  const NothingSavedNote({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = ref
        .watch(allCategoriesProvider)
        .value
        ?.where((c) => c.id == investmentCategoryId)
        .firstOrNull
        ?.name;
    final where = name == null ? '' : ', na categoria "$name"';
    return _Note(
      'Nada guardado ainda. Lance um aporte pelo "+"$where, ou receba o '
      'extrato do banco: aplicações e resgates conhecidos entram sozinhos.',
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Text(
    message,
    style: Theme.of(
      context,
    ).textTheme.bodySmall!.copyWith(color: context.colors.textVariant),
  );
}
