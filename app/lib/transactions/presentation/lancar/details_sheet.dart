import 'package:flutter/material.dart';

import '../../application/lancar_controller.dart';
import 'more_options.dart';

Future<void> showDetailsSheet(
  BuildContext context,
  LancarArgs args,
) => showModalBottomSheet<void>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        16 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Detalhes', style: Theme.of(context).textTheme.headlineSmall),
          MoreOptions(args: args),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Pronto'),
          ),
        ],
      ),
    ),
  ),
);
