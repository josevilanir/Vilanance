/// Tipo do lançamento (§4 Transaction.tipo). O que entra no gasto do mês está
/// na tabela da §5.2 e é aplicado por `summarizeMonth`.
enum TransactionType {
  purchase,
  refund,
  fee,
  iof,
  billPayment,
  transferIn,
  transferOut,
  income,
  adjustment,
}

/// Origem do lançamento (§4 Transaction.origem).
enum TransactionOrigin { imported, manual }

/// Situação de conciliação de um lançamento **manual** (§4, R9.4, R11).
enum ReconciliationStatus {
  /// Manual na Carteira: nunca será conferido.
  none,

  /// Aguardando o arquivo que cobre a data dele.
  awaiting,

  /// Unido a um importado: sai de todas as somas (R11.6).
  reconciled,

  /// Data dentro do período de um arquivo recebido, mas sem par nele (R11.8).
  notFound;

  /// Manuais que ainda contam nos números e podem receber par (R11.1, R10.4).
  bool get isOpen => this == awaiting || this == notFound;
}

/// Status de lançamento e de lote (§4): staging nunca aparece nos números (R4.3).
enum RecordStatus { staging, confirmed }
