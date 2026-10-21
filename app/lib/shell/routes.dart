import 'package:finance_core/finance_core.dart';

/// Caminhos das telas (spec §8).
abstract final class Routes {
  static const home = '/inicio';
  static const transactions = '/transacoes';
  static const receive = '/receber';
  static const settings = '/ajustes';
  static const budgets = '/tetos';

  /// T05 Wizard de Recebimento, em tela cheia por cima da barra.
  static const receipt = '/recebimento';

  /// T11 Histórico de recebimentos.
  static const receiptHistory = '/recebimentos';

  /// T03 filtrada por uma categoria num mês (toque numa categoria no Início).
  static String transactionsInCategory(String categoryId, YearMonth month) =>
      Uri(
        path: transactions,
        queryParameters: {'categoria': categoryId, 'mes': '$month'},
      ).toString();

  /// T04, empilhada por cima da barra.
  static String transaction(String id) => '$transactions/$id';
}
