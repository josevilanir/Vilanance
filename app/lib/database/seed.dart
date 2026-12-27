import 'package:drift/drift.dart';
import 'package:finance_core/finance_core.dart';
import 'package:uuid/uuid.dart';

import 'app_database.dart';

/// Aparência inicial das categorias de sistema. Matizes do protótipo
/// (`design/`: Mercado 150, Restaurantes 75, Transporte 230, Lazer 300,
/// Moradia 190, Cuidados 330, Assinaturas 105, Viagem 265, Salário 165),
/// estendidos às demais; categorias técnicas ficam em cinza (matiz nula).
const systemCategoryAppearance = <SystemCategory, (String icon, int? hue)>{
  SystemCategory.restaurants: ('restaurant', 75),
  SystemCategory.leisure: ('local_activity', 300),
  SystemCategory.shopping: ('shopping_bag', 30),
  SystemCategory.groceries: ('shopping_cart', 150),
  SystemCategory.transport: ('directions_car', 230),
  SystemCategory.housing: ('home', 190),
  SystemCategory.bills: ('receipt_long', 210),
  SystemCategory.subscriptions: ('subscriptions', 105),
  SystemCategory.health: ('medical_services', 0),
  SystemCategory.education: ('school', 50),
  SystemCategory.personalCare: ('content_cut', 330),
  SystemCategory.travel: ('flight', 265),
  SystemCategory.pets: ('pets', 125),
  SystemCategory.giftsAndDonations: ('redeem', 350),
  SystemCategory.feesAndInterest: ('percent', null),
  SystemCategory.transfers: ('swap_horiz', null),
  SystemCategory.investment: ('savings', 140),
  SystemCategory.undetailedBill: ('credit_card', null),
  SystemCategory.other: ('more_horiz', null),
  SystemCategory.salary: ('payments', 165),
  SystemCategory.freelance: ('work', 165),
  SystemCategory.investmentIncome: ('savings', 165),
  SystemCategory.reimbursements: ('undo', 165),
  SystemCategory.otherIncome: ('add_circle', 165),
  SystemCategory.investmentWithdrawal: ('undo', 140),
};

const investmentCategoryId = 'system-investment';
const investmentWithdrawalCategoryId = 'system-investment-withdrawal';

const _fixedCategoryIds = {
  SystemCategory.investment: investmentCategoryId,
  SystemCategory.investmentWithdrawal: investmentWithdrawalCategoryId,
};

const _takenNameSuffix = ' (app)';

const walletName = 'Carteira';

/// Dados iniciais: categorias da §6, a Carteira e a linha de configurações.
/// Idempotente: só insere o que ainda não existe.
Future<void> seedDatabase(AppDatabase db, {DateTime? now}) async {
  final createdAt = (now ?? DateTime.now()).toUtc();
  const uuid = Uuid();
  await db.transaction(() async {
    final existing = await db.select(db.categories).get();
    final present = existing
        .map((c) => c.systemKey)
        .whereType<SystemCategory>();
    final takenNames = {
      for (final c in existing) (c.nature, foldForMatching(c.name)),
    };
    String freeName(SystemCategory category) {
      var name = category.label;
      while (takenNames.contains((category.nature, foldForMatching(name)))) {
        name = '$name$_takenNameSuffix';
      }
      return name;
    }

    for (final category in SystemCategory.values) {
      if (present.contains(category)) continue;
      final (icon, hue) = systemCategoryAppearance[category]!;
      await db
          .into(db.categories)
          .insert(
            CategoriesCompanion.insert(
              id: _fixedCategoryIds[category] ?? uuid.v4(),
              name: freeName(category),
              icon: icon,
              colorHue: Value(hue),
              nature: category.nature,
              tracked: Value(category.trackedByDefault),
              systemKey: Value(category),
              createdAt: createdAt,
            ),
          );
    }

    final wallet = await (db.select(
      db.accounts,
    )..where((a) => a.kind.equalsValue(AccountKind.wallet))).getSingleOrNull();
    if (wallet == null) {
      await db
          .into(db.accounts)
          .insert(
            AccountsCompanion.insert(
              id: uuid.v4(),
              name: walletName,
              institution: Institution.none,
              kind: AccountKind.wallet,
              isSystem: const Value(true),
              createdAt: createdAt,
            ),
          );
    }

    await db
        .into(db.appSettings)
        .insert(
          AppSettingsCompanion.insert(id: const Value(1)),
          mode: InsertMode.insertOrIgnore,
        );
  });
}
