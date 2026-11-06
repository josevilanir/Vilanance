import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../theme/tokens.dart';
import '../../application/transactions_list_providers.dart';

/// T03: busca na descrição limpa e na original. Acompanha o filtro: vir do
/// Início limpa a busca, e o texto em tela limpa junto.
class SearchField extends ConsumerStatefulWidget {
  const SearchField({super.key});

  @override
  ConsumerState<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends ConsumerState<SearchField> {
  late final TextEditingController _controller = TextEditingController(
    text: ref.read(transactionFilterProvider).query,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(transactionFilterProvider.select((f) => f.query), (_, query) {
      if (query != _controller.text) _controller.text = query;
    });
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
        controller: _controller,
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
