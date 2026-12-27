import 'package:statement_parser/statement_parser.dart';
import 'package:test/test.dart';

void main() {
  String of({
    String package = 'com.nu.production',
    String title = 'Compra aprovada',
    String text = r'R$ 10,00 em Café',
  }) => noticeFingerprint(package: package, title: title, text: text);

  test('R14.4 o mesmo aviso tem a mesma impressão digital', () {
    expect(of(), of());
    expect(of(), matches(RegExp(r'^[0-9a-f]{64}$')));
  });

  test('R14.4 outro pacote, título ou texto muda a impressão', () {
    expect({
      of(),
      of(package: 'br.com.bb.android'),
      of(title: 'Compra'),
      of(text: r'R$ 11,00 em Café'),
      of(title: 'Compra aprovadaR', text: r'$ 10,00 em Café'),
    }, hasLength(5));
  });

  test('R14.4 a impressão não deixa ler o aviso', () {
    expect(of(), isNot(contains('Café')));
  });
}
