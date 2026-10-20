import 'package:finance_core/finance_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/database_provider.dart';

/// Todos os tetos, inclusive os encerrados: quem filtra o mês é
/// `activeBudget` (R10).
final budgetsProvider = StreamProvider<List<Budget>>(
  (ref) => ref.watch(budgetsRepositoryProvider).watchAll(),
);
