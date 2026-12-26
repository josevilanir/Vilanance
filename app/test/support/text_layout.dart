import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

void expectWholeWords(
  WidgetTester tester,
  Finder finder,
  String text, {
  List<String> inOneLine = const [],
}) {
  final paragraph = tester.renderObject<RenderParagraph>(
    find.descendant(of: finder, matching: find.byType(RichText)),
  );
  expect(paragraph.didExceedMaxLines, isFalse);
  expect(
    paragraph.getMaxIntrinsicHeight(paragraph.size.width),
    lessThanOrEqualTo(paragraph.size.height + 0.5),
    reason: '"$text" cortado',
  );
  final pieces = [
    for (final word in RegExp(r'\S+').allMatches(text))
      (start: word.start, end: word.end),
    for (final piece in inOneLine)
      (start: text.indexOf(piece), end: text.indexOf(piece) + piece.length),
  ];
  for (final (:start, :end) in pieces) {
    expect(start, isNonNegative, reason: 'trecho fora de "$text"');
    final boxes = paragraph.getBoxesForSelection(
      TextSelection(baseOffset: start, extentOffset: end),
    );
    expect(
      {for (final box in boxes) box.top.round()},
      hasLength(1),
      reason: '"${text.substring(start, end)}" quebrou em "$text"',
    );
    expect(
      boxes.last.right,
      lessThanOrEqualTo(paragraph.size.width + 0.5),
      reason: '"$text" passou da largura',
    );
  }
}
