import 'package:flutter/material.dart';

import '../../../people/presentation/owner_sheet.dart';
import 'lancar_sheet.dart';

const addReceivableLabel = 'Adicionar a receber';

Future<void> addReceivable(BuildContext context) async {
  final owner = await showOwnerSheet(
    context,
    amountCents: 0,
    isReceivable: true,
  );
  if (owner == null || !context.mounted) return;
  await showLancarSheet(context, owner: owner);
}
