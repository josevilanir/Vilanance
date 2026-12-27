import 'package:meta/meta.dart';

enum BankNoticeKind { creditPurchase, debitPurchase, purchase, transferSent }

@immutable
sealed class BankNotice {
  const BankNotice();
}

final class UnderstoodNotice extends BankNotice {
  const UnderstoodNotice({
    required this.amountCents,
    required this.merchant,
    required this.kind,
    this.installments = 1,
  });

  final int amountCents;
  final String merchant;
  final BankNoticeKind kind;
  final int installments;
}

final class IgnoredNotice extends BankNotice {
  const IgnoredNotice();
}

final class UnreadNotice extends BankNotice {
  const UnreadNotice();
}
