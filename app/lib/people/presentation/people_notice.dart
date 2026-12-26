import 'package:flutter/material.dart';

class PeopleNotice extends StatelessWidget {
  const PeopleNotice(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Text(text, textAlign: TextAlign.center),
    ),
  );
}
