import 'package:flutter/material.dart';

import 'tokens.dart';

const _leadingSize = 32.0;

typedef Choice<T> = ({T value, String label, Widget? leading});

/// Lista de opções numa bottom sheet. Devolve `(value: escolhido)`, ou nulo se
/// a pessoa fechou sem escolher; assim "Todas" (`null`) é uma escolha válida.
Future<({T value})?> showChoiceSheet<T>(
  BuildContext context, {
  required String title,
  required List<Choice<T>> options,
  required T current,
}) => showModalBottomSheet<({T value})>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final hasLeading = options.any((o) => o.leading != null);
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.7,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(title, style: text.headlineSmall),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final option in options)
                  ListTile(
                    leading:
                        option.leading ??
                        (hasLeading
                            ? const SizedBox.square(dimension: _leadingSize)
                            : null),
                    title: Text(
                      option.label,
                      style: option.value == current
                          ? text.bodyLarge!.copyWith(
                              color: c.primary,
                              fontWeight: FontWeight.w600,
                            )
                          : text.bodyLarge,
                    ),
                    trailing: option.value == current
                        ? Icon(Icons.check_rounded, color: c.primary)
                        : null,
                    onTap: () => Navigator.pop(context, (value: option.value)),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  },
);
