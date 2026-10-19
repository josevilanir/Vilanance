import 'package:finance_core/finance_core.dart';

const nubankCard = 'nubank-cartao';
const bbChecking = 'bb-corrente';
const wallet = 'carteira';

const leisure = 'cat-lazer';
const restaurants = 'cat-restaurantes';
const shopping = 'cat-compras';
const transport = 'cat-transporte';
const groceries = 'cat-mercado';

const tracked = {leisure, restaurants, shopping};

DateTime d(int month, int day, {int year = 2026}) =>
    DateTime.utc(year, month, day);

var _seq = 0;

ManualEntry manual(
  int cents, {
  required DateTime date,
  String account = nubankCard,
  String category = leisure,
  String description = 'Manual',
  ReconciliationStatus status = ReconciliationStatus.awaiting,
  DateTime? createdAt,
  Installment? installment,
  String? groupId,
  String? id,
  String? note,
}) => ManualEntry(
  id: id ?? 'm${++_seq}',
  accountId: account,
  date: date,
  amountCents: -cents,
  status: status,
  createdAt: createdAt ?? date,
  cleanDescription: description,
  categoryId: category,
  note: note,
  installment: installment,
  installmentGroupId: groupId,
);

ImportedEntry imported(
  int cents, {
  required DateTime date,
  String account = nubankCard,
  String? category,
  String description = 'BANCO',
  TransactionType type = TransactionType.purchase,
  Installment? installment,
  String? id,
}) => ImportedEntry(
  id: id ?? 'i${++_seq}',
  accountId: account,
  date: date,
  amountCents: -cents,
  originalDescription: description,
  type: type,
  categoryId: category,
  installment: installment,
);

/// Fatura do Nubank que fecha no dia 25 (período 26/09 a 25/10).
final octoberStatement = BatchPeriod(d(9, 26), d(10, 25));
