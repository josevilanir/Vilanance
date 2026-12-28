import 'package:finance_core/finance_core.dart';

enum DemoAccount { card, checking, bb, wallet }

class DemoEntry {
  const DemoEntry(
    this.day,
    this.account,
    this.cents,
    this.name,
    this.category, {
    String? bankText,
    this.launched = false,
    this.ruled = false,
    this.monthlyStepCents = 0,
    this.launchedDifferenceCents = 0,
    this.singleMonth,
  }) : bankText = bankText ?? name;

  final int day;
  final DemoAccount account;
  final int cents;
  final String name;
  final SystemCategory category;
  final String bankText;
  final bool launched;
  final bool ruled;
  final int monthlyStepCents;
  final int launchedDifferenceCents;
  final int? singleMonth;

  int centsIn(int month) => cents + cents.sign * monthlyStepCents * month;
}

const demoEntries = [
  DemoEntry(
    1,
    DemoAccount.checking,
    580000,
    'Salário',
    SystemCategory.salary,
    bankText: 'Transferência recebida pelo Pix - EMPRESA EXEMPLO LTDA',
    launched: true,
    ruled: true,
  ),
  DemoEntry(
    1,
    DemoAccount.checking,
    -165000,
    'Aluguel',
    SystemCategory.housing,
    bankText: 'Pagamento de boleto efetuado - IMOBILIARIA MODELO',
    launched: true,
    ruled: true,
  ),
  DemoEntry(
    1,
    DemoAccount.checking,
    -60000,
    'Aplicação RDB',
    SystemCategory.investment,
  ),
  DemoEntry(
    1,
    DemoAccount.card,
    -5590,
    'Netflix',
    SystemCategory.subscriptions,
    launched: true,
  ),
  DemoEntry(
    1,
    DemoAccount.card,
    -2190,
    'Spotify',
    SystemCategory.subscriptions,
  ),
  DemoEntry(
    1,
    DemoAccount.card,
    -26000,
    'Ingressos Arena',
    SystemCategory.leisure,
    launched: true,
    ruled: true,
  ),
  DemoEntry(
    2,
    DemoAccount.wallet,
    -6200,
    'Feira',
    SystemCategory.groceries,
    monthlyStepCents: 450,
  ),
  DemoEntry(
    3,
    DemoAccount.card,
    -31240,
    'Carrefour',
    SystemCategory.groceries,
    launched: true,
    monthlyStepCents: 1370,
  ),
  DemoEntry(
    4,
    DemoAccount.card,
    -5890,
    'iFood',
    SystemCategory.restaurants,
    bankText: 'Ifd*Ifood',
    launched: true,
    monthlyStepCents: 610,
  ),
  DemoEntry(
    5,
    DemoAccount.bb,
    -18240,
    'Energia',
    SystemCategory.bills,
    bankText: 'Energia Eletrica',
    ruled: true,
    monthlyStepCents: 940,
  ),
  DemoEntry(
    6,
    DemoAccount.card,
    -2350,
    'Uber',
    SystemCategory.transport,
    bankText: 'Uber *Trip',
  ),
  DemoEntry(
    7,
    DemoAccount.checking,
    -3850,
    'Padaria do Bairro',
    SystemCategory.restaurants,
    bankText: 'Compra no débito - PADARIA DO BAIRRO',
    ruled: true,
  ),
  DemoEntry(
    8,
    DemoAccount.bb,
    -11990,
    'Internet',
    SystemCategory.bills,
    bankText: 'Internet Fibra',
    launched: true,
    ruled: true,
  ),
  DemoEntry(
    8,
    DemoAccount.card,
    -7430,
    'Drogasil',
    SystemCategory.health,
    monthlyStepCents: 820,
  ),
  DemoEntry(9, DemoAccount.card, -6400, 'Cinemark', SystemCategory.leisure),
  DemoEntry(
    11,
    DemoAccount.card,
    -22000,
    'Posto Shell',
    SystemCategory.transport,
    launched: true,
    monthlyStepCents: 730,
  ),
  DemoEntry(
    12,
    DemoAccount.bb,
    -9990,
    'Academia',
    SystemCategory.health,
    bankText: 'Academia Corpo Livre',
    ruled: true,
  ),
  DemoEntry(
    13,
    DemoAccount.wallet,
    -4500,
    'Barbearia',
    SystemCategory.personalCare,
  ),
  DemoEntry(
    14,
    DemoAccount.card,
    -9680,
    'Restaurante Sabor',
    SystemCategory.restaurants,
    launched: true,
    ruled: true,
    launchedDifferenceCents: 180,
  ),
  DemoEntry(
    15,
    DemoAccount.checking,
    85000,
    'Freelance',
    SystemCategory.freelance,
    bankText: 'Transferência recebida pelo Pix - ESTUDIO AURORA',
    ruled: true,
  ),
  DemoEntry(
    17,
    DemoAccount.card,
    -26815,
    'Carrefour',
    SystemCategory.groceries,
    monthlyStepCents: 990,
  ),
  DemoEntry(
    18,
    DemoAccount.checking,
    20000,
    'Resgate RDB',
    SystemCategory.investmentWithdrawal,
    singleMonth: 1,
  ),
  DemoEntry(
    19,
    DemoAccount.wallet,
    -2800,
    'Lanche',
    SystemCategory.restaurants,
  ),
  DemoEntry(
    21,
    DemoAccount.card,
    -8990,
    'Amazon',
    SystemCategory.shopping,
    monthlyStepCents: 1250,
  ),
  DemoEntry(
    24,
    DemoAccount.card,
    -4750,
    'iFood',
    SystemCategory.restaurants,
    bankText: 'Ifd*Ifood',
  ),
  DemoEntry(
    27,
    DemoAccount.card,
    -3120,
    'Uber',
    SystemCategory.transport,
    bankText: 'Uber *Trip',
  ),
  DemoEntry(
    31,
    DemoAccount.card,
    -1990,
    'Uber',
    SystemCategory.transport,
    bankText: 'Uber *Trip',
  ),
  DemoEntry(
    31,
    DemoAccount.checking,
    312,
    'Rendimento da conta',
    SystemCategory.investmentIncome,
    ruled: true,
  ),
  DemoEntry(
    31,
    DemoAccount.bb,
    -2990,
    'Tarifa Pacote de Servicos',
    SystemCategory.feesAndInterest,
  ),
];

const demoBudgets = {
  SystemCategory.groceries: 150000,
  SystemCategory.subscriptions: 9000,
  SystemCategory.leisure: 20000,
};

const demoInstallmentDay = 12;
const demoInstallmentCount = 6;
const demoInstallmentTotalCents = 119940;
const demoInstallmentName = 'Magazine Luiza';
const demoInstallmentBankText = 'Magazineluiza';

const demoFirstBillCents = 152340;
const demoBillDay = 10;

const demoReferenceIncomeCents = 580000;
const demoInvestmentGoalCents = 80000;

const demoFriends = ['Ana', 'Bruno'];
const demoSplitName = 'Pizzaria com amigos';
const demoSplitCents = 18000;
const demoFriendShareCents = 6000;
