import 'package:finance_core/finance_core.dart';
import 'package:test/test.dart';

DedupCandidate c(
  String id, {
  String account = 'nu',
  int day = 10,
  int cents = -3000,
  String description = 'CINEMARK',
  Installment? installment,
}) => DedupCandidate(
  id: id,
  accountId: account,
  date: DateTime.utc(2026, 10, day),
  amountCents: cents,
  description: description,
  installment: installment,
);

void main() {
  test('R5.2 impressão digital ignora caixa e acento da descrição', () {
    expect(
      dedupFingerprint(c('a', description: 'Padaria São João')),
      dedupFingerprint(c('b', description: 'PADARIA SAO JOAO')),
    );
  });

  test('R5.2 número da parcela distingue a impressão digital', () {
    expect(
      dedupFingerprint(c('a', installment: Installment(1, 3))),
      isNot(dedupFingerprint(c('b', installment: Installment(2, 3)))),
    );
  });

  test('R5.3 mesma impressão digital → Já existe', () {
    final flags = classifyDuplicates(
      incoming: [c('new')],
      existing: [c('old')],
    );
    expect(flags['new'], DedupFlag.alreadyExists);
  });

  group('R5.3 R4.11 compra do BB recebida antes com a data do banco', () {
    const stamped = 'Compra com Cartão - 05/10 19:40 LOJA';

    test('mesma hora e valor em outro dia → Já existe', () {
      final flags = classifyDuplicates(
        incoming: [c('new', day: 5, description: stamped)],
        existing: [c('old', day: 7, description: stamped)],
      );
      expect(flags['new'], DedupFlag.alreadyExists);
    });

    test('duas iguais contra uma existente: só uma "Já existe"', () {
      final flags = classifyDuplicates(
        incoming: [
          c('n1', day: 5, description: stamped),
          c('n2', day: 5, description: stamped),
        ],
        existing: [c('old', day: 7, description: stamped)],
      );
      expect(flags['n1'], DedupFlag.alreadyExists);
      expect(flags['n2'], isNot(DedupFlag.alreadyExists));
    });

    test('valor, conta ou distância diferente não é a mesma compra', () {
      final flags = classifyDuplicates(
        incoming: [
          c('valor', day: 5, cents: -4000, description: stamped),
          c('conta', day: 5, account: 'bb', description: stamped),
          c('longe', day: 20, description: stamped),
        ],
        existing: [c('old', day: 7, description: stamped)],
      );
      expect(flags.values, everyElement(DedupFlag.none));
    });

    test('sem data e hora no texto, dia diferente continua novo', () {
      final flags = classifyDuplicates(
        incoming: [c('new', day: 5)],
        existing: [c('old', day: 7)],
      );
      expect(flags['new'], DedupFlag.none);
    });
  });

  test('R5.3 dois ingressos novos contra um existente: só um "Já existe"', () {
    final flags = classifyDuplicates(
      incoming: [c('n1'), c('n2')],
      existing: [c('old')],
    );
    expect(
      flags.values.where((f) => f == DedupFlag.alreadyExists),
      hasLength(1),
    );
  });

  test(
    'R5.4 mesmo valor, até 1 dia, descrição diferente → Possível duplicata',
    () {
      final flags = classifyDuplicates(
        incoming: [c('new', day: 11, description: 'CINEMARK IGUATEMI')],
        existing: [c('old')],
      );
      expect(flags['new'], DedupFlag.possibleDuplicate);
    },
  );

  test('R5.4 dois dias de diferença não é duplicata', () {
    final flags = classifyDuplicates(
      incoming: [c('new', day: 12, description: 'OUTRA')],
      existing: [c('old')],
    );
    expect(flags['new'], DedupFlag.none);
  });

  test('R5.5 só compara a mesma conta', () {
    final flags = classifyDuplicates(
      incoming: [c('new', account: 'bb')],
      existing: [c('old')],
    );
    expect(flags['new'], DedupFlag.none);
  });
}
