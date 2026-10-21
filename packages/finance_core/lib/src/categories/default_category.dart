import '../transactions/transaction_enums.dart';
import 'system_category.dart';

/// §5.2: categoria que o próprio tipo do lançamento importado já define,
/// quando nenhuma regra de estabelecimento deu uma (R7.1).
SystemCategory? categoryForType(TransactionType type) => switch (type) {
  TransactionType.fee || TransactionType.iof => SystemCategory.feesAndInterest,
  TransactionType.transferOut => SystemCategory.transfers,
  _ => null,
};

/// R7.4: para onde vai o que chega sem categoria à confirmação do lote. O
/// estorno abate gasto, então fica do lado dos gastos.
SystemCategory uncategorizedFallback(TransactionType type) => switch (type) {
  TransactionType.income ||
  TransactionType.transferIn => SystemCategory.otherIncome,
  _ => SystemCategory.other,
};
