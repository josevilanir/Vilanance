import 'package:finance_core/finance_core.dart';

/// Caminhos das telas (spec §8).
abstract final class Routes {
  static const home = '/inicio';
  static const transactions = '/transacoes';
  static const settings = '/ajustes';
  static const budgets = '/tetos';

  /// T08, T09 e T10, empilhadas a partir dos Ajustes.
  static const accounts = '/contas';
  static const categories = '/categorias';
  static const rules = '/regras';

  static const people = '/pessoas';

  static const investments = '/investimentos';

  static const reviewQueue = '/para-revisar';

  static const bankSuggestions = '/sugestoes-do-banco';

  /// T01, só na primeira execução.
  static const welcome = '/boas-vindas';

  /// T05 Recebimento, em tela cheia por cima da barra.
  static const receipt = '/recebimento';

  /// T11 Histórico de recebimentos.
  static const receiptHistory = '/recebimentos';

  static const analysis = '/analise';

  static String analysisOf(
    LedgerSide side, {
    ({String? categoryId})? selected,
  }) => Uri(
    path: analysis,
    queryParameters: {
      'lado': side.name,
      if (selected != null) 'categoria': selected.categoryId ?? '',
    },
  ).toString();

  /// T03 filtrada por uma categoria num mês (toque numa categoria no Início).
  static String transactionsInCategory(String categoryId, YearMonth month) =>
      Uri(
        path: transactions,
        queryParameters: {'categoria': categoryId, 'mes': '$month'},
      ).toString();

  /// T08 detalhe de uma conta.
  static String account(String id) => '$accounts/$id';

  static String person(String id) => '$people/$id';

  /// T04, empilhada por cima da barra.
  static String transaction(String id) => '$transactions/$id';
}

/// T01: enquanto o onboarding não foi feito, tudo leva a ele; depois, ele leva
/// ao Início. Nulo = configurações ainda carregando (o T00 cobre a tela).
String? onboardingRedirect({required bool? done, required String location}) {
  if (done == null) return null;
  if (!done) return location == Routes.welcome ? null : Routes.welcome;
  return location == Routes.welcome ? Routes.home : null;
}
