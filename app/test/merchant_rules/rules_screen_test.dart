import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vilanance/categories/data/categories_repository.dart';
import 'package:vilanance/database/app_database.dart';
import 'package:vilanance/l10n/dates.dart';
import 'package:vilanance/merchant_rules/data/merchant_rules_repository.dart';

import '../support/pump_app.dart';
import '../support/test_database.dart';

void main() {
  setUpAll(initDateFormats);

  late AppDatabase db;
  late Map<SystemCategory, String> cat;

  setUp(() async {
    db = openTestDatabase();
    cat = await CategoriesRepository(db).systemIds();
    final rules = MerchantRulesRepository(db);
    await rules.insert(
      RuleProposal(
        pattern: 'PADARIA DO ZE',
        matchType: RuleMatchType.contains,
        cleanName: 'Padaria do Zé',
        categoryId: cat[SystemCategory.groceries],
        origin: RuleOrigin.user,
      ),
      now: DateTime.utc(2026, 10, 1),
    );
    await rules.insert(
      RuleProposal(
        pattern: 'BAR DO JOAO',
        matchType: RuleMatchType.exact,
        cleanName: 'Bar do João',
        origin: RuleOrigin.learned,
      ),
      now: DateTime.utc(2026, 10, 2),
    );
  });

  Future<void> open(WidgetTester tester) async {
    await pumpApp(tester, db);
    await tester.tap(find.text('Ajustes').last);
    await settle(tester);
    await tester.tap(find.text('Regras de estabelecimentos'));
    await settle(tester);
  }

  Future<MerchantRule> rule(String pattern) async =>
      (await MerchantRulesRepository(
        db,
      ).userRules()).singleWhere((r) => r.pattern == pattern);

  testWidgets('T10 regras do usuário e aprendidas; sistema recolhido', (
    tester,
  ) async {
    await open(tester);
    expect(
      find.text('Contém “PADARIA DO ZE” → Padaria do Zé · Mercado'),
      findsOneWidget,
    );
    expect(find.text('Exato “BAR DO JOAO” → Bar do João'), findsOneWidget);
    expect(find.text('Aprendida na conciliação'), findsOneWidget);
    expect(find.textContaining('“IFOOD”'), findsNothing);

    await tester.tap(find.textContaining('Regras do sistema'));
    await settle(tester);
    expect(
      find.text('Contém “IFOOD” → iFood · Restaurantes e Delivery'),
      findsOneWidget,
    );
    await unmountApp(tester);
  });

  testWidgets('T10 editar padrão, tipo, nome e categoria', (tester) async {
    await open(tester);
    await tester.tap(find.text('Exato “BAR DO JOAO” → Bar do João'));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('regra-padrao')), 'BAR JOAO');
    await tester.tap(find.text('Começa com'));
    await tester.enterText(find.byKey(const Key('regra-nome')), 'Bar do Jão');
    await tester.tap(find.text('Nenhuma'));
    await settle(tester);
    await tester.tap(find.text('Lazer').last);
    await settle(tester);
    await tester.tap(find.text('Salvar'));
    await settle(tester);

    expect(
      find.text('Começa com “BAR JOAO” → Bar do Jão · Lazer'),
      findsOneWidget,
    );
    final edited = await rule('BAR JOAO');
    expect(edited.matchType, RuleMatchType.startsWith);
    expect(edited.categoryId, cat[SystemCategory.leisure]);
    expect(edited.origin, RuleOrigin.learned);
    await unmountApp(tester);
  });

  testWidgets('regra sem nome nem categoria não salva', (tester) async {
    await open(tester);
    await tester.tap(find.text('Exato “BAR DO JOAO” → Bar do João'));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('regra-nome')), '');
    await tester.tap(find.text('Salvar'));
    await settle(tester);
    expect(
      find.text('A regra precisa de um nome ou uma categoria'),
      findsOneWidget,
    );
    expect((await rule('BAR DO JOAO')).cleanName, 'Bar do João');
    await unmountApp(tester);
  });

  testWidgets('R7.3 excluir regra', (tester) async {
    await open(tester);
    await tester.tap(find.text('Exato “BAR DO JOAO” → Bar do João'));
    await settle(tester);
    await tester.tap(find.text('Excluir regra'));
    await settle(tester);
    expect(find.text('Exato “BAR DO JOAO” → Bar do João'), findsNothing);
    expect(await MerchantRulesRepository(db).userRules(), hasLength(1));
    await unmountApp(tester);
  });
}
