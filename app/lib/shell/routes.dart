/// Caminhos das telas (spec §8).
abstract final class Routes {
  static const home = '/inicio';
  static const transactions = '/transacoes';
  static const receive = '/receber';
  static const settings = '/ajustes';
  static const budgets = '/tetos';

  /// T03 filtrada por uma categoria (toque numa categoria no Início).
  static String transactionsInCategory(String categoryId) => Uri(
    path: transactions,
    queryParameters: {'categoria': categoryId},
  ).toString();

  /// T04, empilhada por cima da barra.
  static String transaction(String id) => '$transactions/$id';
}
