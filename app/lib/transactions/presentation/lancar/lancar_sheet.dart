import 'package:flutter/material.dart';

/// T06 "+ Lançar". [categoryId] vem preenchido quando aberto pelo "+" de uma
/// linha do bloco Acompanhados.
Future<void> showLancarSheet(BuildContext context, {String? categoryId}) =>
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => const SizedBox(height: 320),
    );
