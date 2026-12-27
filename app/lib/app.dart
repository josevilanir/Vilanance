import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'home_widget/presentation/widget_publisher.dart';
import 'notification_suggestions/presentation/suggestion_collector.dart';
import 'security/presentation/lock_gate.dart';
import 'shell/router.dart';
import 'theme/app_theme.dart';

const _ptBr = Locale('pt', 'BR');

class VilananceApp extends ConsumerWidget {
  const VilananceApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp.router(
    title: 'Vilanance',
    debugShowCheckedModeBanner: false,
    routerConfig: ref.watch(routerProvider),
    // T00 por cima de todas as rotas, inclusive as em tela cheia.
    builder: (context, child) => WidgetPublisher(
      child: SuggestionCollector(child: LockGate(child: child!)),
    ),
    theme: buildTheme(Brightness.light),
    darkTheme: buildTheme(Brightness.dark),
    locale: _ptBr,
    supportedLocales: const [_ptBr],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
  );
}
