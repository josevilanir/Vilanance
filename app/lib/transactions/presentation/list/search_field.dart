import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../theme/tokens.dart';
import '../../application/transactions_list_providers.dart';

/// T03: busca na descrição limpa e na original.
class SearchField extends ConsumerWidget {
  const SearchField({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    OutlineInputBorder border([BorderSide side = BorderSide.none]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(VRadius.search),
          borderSide: side,
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: TextField(
        key: const Key('transactions-search'),
        onChanged: ref.read(transactionFilterProvider.notifier).setQuery,
        decoration: InputDecoration(
          hintText: 'Buscar lançamentos',
          prefixIcon: Icon(Icons.search_rounded, color: c.textVariant),
          filled: true,
          fillColor: c.surface1,
          border: border(),
          enabledBorder: border(),
          focusedBorder: border(BorderSide(color: c.primary)),
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
        ),
      ),
    );
  }
}
