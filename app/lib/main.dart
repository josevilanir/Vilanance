import 'package:flutter/material.dart';

// Fase 1: só a fundação (domínio + banco). O shell do app — tema
// "Finanças Suíço", barra inferior e telas — chega na Fase 2.
void main() {
  runApp(const VilananceApp());
}

class VilananceApp extends StatelessWidget {
  const VilananceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'Vilanance',
      home: Scaffold(body: Center(child: Text('Vilanance'))),
    );
  }
}
