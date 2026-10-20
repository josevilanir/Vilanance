import 'package:finance_core/finance_core.dart';
import 'package:test/test.dart';

void main() {
  group('CalendarDate', () {
    test('dateOnly descarta hora e fuso', () {
      final local = DateTime(2026, 10, 12, 23, 59);
      expect(local.dateOnly, DateTime.utc(2026, 10, 12));
    });

    test('daysApart é simétrico e em dias de calendário', () {
      final a = DateTime.utc(2026, 10, 12);
      final b = DateTime(2026, 10, 15, 1);
      expect(a.daysApart(b), 3);
      expect(b.daysApart(a), 3);
    });

    test('addMonths limita ao último dia do mês de destino', () {
      expect(DateTime.utc(2026, 1, 31).addMonths(1), DateTime.utc(2026, 2, 28));
      expect(DateTime.utc(2028, 1, 31).addMonths(1), DateTime.utc(2028, 2, 29));
      expect(
        DateTime.utc(2026, 11, 15).addMonths(3),
        DateTime.utc(2027, 2, 15),
      );
      expect(
        DateTime.utc(2026, 3, 15).addMonths(-3),
        DateTime.utc(2025, 12, 15),
      );
    });
  });

  group('YearMonth', () {
    test('tryParse lê o próprio toString e recusa o resto', () {
      expect(YearMonth.tryParse('2026-10'), YearMonth(2026, 10));
      expect(
        YearMonth.tryParse(YearMonth(2027, 1).toString()),
        YearMonth(2027, 1),
      );
      expect(YearMonth.tryParse('2026-13'), isNull);
      expect(YearMonth.tryParse('2026-1x'), isNull);
      expect(YearMonth.tryParse(''), isNull);
      expect(YearMonth.tryParse(null), isNull);
    });

    test('primeiro e último dia', () {
      final feb = YearMonth(2028, 2);
      expect(feb.firstDay, DateTime.utc(2028, 2, 1));
      expect(feb.lastDay, DateTime.utc(2028, 2, 29));
    });

    test('aritmética atravessa o ano', () {
      expect(YearMonth(2026, 12).next, YearMonth(2027, 1));
      expect(YearMonth(2026, 1).previous, YearMonth(2025, 12));
      expect(YearMonth(2026, 10).addMonths(14), YearMonth(2027, 12));
    });

    test('ordenação', () {
      expect(YearMonth(2026, 9).isBefore(YearMonth(2026, 10)), isTrue);
      expect(YearMonth(2027, 1).isAfter(YearMonth(2026, 12)), isTrue);
    });

    test('isCoveredBy exige cobertura até o último dia', () {
      final oct = YearMonth(2026, 10);
      expect(oct.isCoveredBy(DateTime.utc(2026, 10, 25)), isFalse);
      expect(oct.isCoveredBy(DateTime.utc(2026, 10, 31)), isTrue);
      expect(oct.isCoveredBy(DateTime.utc(2026, 11, 25)), isTrue);
    });

    test('mês inválido é rejeitado', () {
      expect(() => YearMonth(2026, 13), throwsArgumentError);
    });
  });

  group('text folding', () {
    test('removeAccents preserva caixa', () {
      expect(removeAccents('Ação São JOÃO'), 'Acao Sao JOAO');
    });

    test('foldForMatching normaliza para comparação', () {
      expect(foldForMatching('  Descrição   do  PIX '), 'descricao do pix');
    });
  });
}
