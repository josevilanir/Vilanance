import 'package:flutter/material.dart';

void showInvestmentRefusal(
  ScaffoldMessengerState messenger, {
  required String categoryName,
  required bool isMany,
}) {
  if (!messenger.mounted) return;
  final subject = isMany ? 'Algum dos lançamentos tem pessoa. ' : '';
  messenger
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        content: Text(
          '${subject}Tire a pessoa antes de mudar para $categoryName.',
        ),
      ),
    );
}
