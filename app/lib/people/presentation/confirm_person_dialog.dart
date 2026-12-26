import 'package:flutter/material.dart';

Future<bool> confirmPersonAction(
  BuildContext context, {
  required String title,
  required String body,
  required String action,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) {
        void close(bool value) {
          if (ModalRoute.of(context)?.isCurrent ?? false) {
            Navigator.pop(context, value);
          }
        }

        return AlertDialog(
          scrollable: true,
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(
              onPressed: () => close(false),
              child: const Text('Cancelar'),
            ),
            TextButton(onPressed: () => close(true), child: Text(action)),
          ],
        );
      },
    ) ??
    false;
