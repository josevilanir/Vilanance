import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// Tela de uma área que ainda não foi construída (Receber, Ajustes, Tetos).
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({
    required this.title,
    required this.icon,
    required this.message,
    super.key,
    this.showBack = false,
  });

  final String title;
  final IconData icon;
  final String message;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(title), automaticallyImplyLeading: showBack),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 48, color: c.textVariant),
              const SizedBox(height: 16),
              Text('Em breve', style: text.headlineLarge),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: text.bodyMedium!.copyWith(color: c.textVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
