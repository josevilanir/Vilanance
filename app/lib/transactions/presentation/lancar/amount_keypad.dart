import 'dart:async';

import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../theme/tokens.dart';

class AmountKeypad extends StatefulWidget {
  const AmountKeypad({
    required this.cents,
    required this.onChanged,
    required this.onSave,
    required this.onSaveAndNew,
    super.key,
    this.showsSaveAndNew = true,
  });

  static const _keyHeight = 48.0;
  static const _maxKeyTextScale = 1.3;
  static const _gap = 4.0;
  static const _horizontalPadding = 16.0;
  static const _verticalPadding = 8.0;
  static const _stackThreshold = 240.0;
  static const _keyRadius = BorderRadius.all(Radius.circular(VRadius.control));

  final int cents;
  final ValueChanged<int> onChanged;
  final VoidCallback? onSave;
  final VoidCallback? onSaveAndNew;
  final bool showsSaveAndNew;

  @override
  State<AmountKeypad> createState() => _AmountKeypadState();
}

class _AmountKeypadState extends State<AmountKeypad> {
  late int _latest = widget.cents;

  @override
  void didUpdateWidget(AmountKeypad oldWidget) {
    super.didUpdateWidget(oldWidget);
    _latest = widget.cents;
  }

  void _emit(int cents) {
    unawaited(HapticFeedback.selectionClick());
    _latest = cents;
    widget.onChanged(cents);
  }

  void _tapDigit(int digit) => _emit(appendAmountDigit(_latest, digit));

  void _tapDoubleZero() =>
      _emit(appendAmountDigit(appendAmountDigit(_latest, 0), 0));

  void _tapBackspace() => _emit(backspaceAmountDigit(_latest));

  void _clearAll() => _emit(0);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final keyStyle = Theme.of(
      context,
    ).textTheme.headlineSmall!.copyWith(color: c.text);
    final keyScaler = MediaQuery.textScalerOf(
      context,
    ).clamp(maxScaleFactor: AmountKeypad._maxKeyTextScale);

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: c.divider)),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AmountKeypad._horizontalPadding,
          AmountKeypad._verticalPadding,
          AmountKeypad._horizontalPadding,
          AmountKeypad._verticalPadding + MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: keyScaler),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final row in const [
                    [1, 2, 3],
                    [4, 5, 6],
                    [7, 8, 9],
                  ]) ...[
                    _KeypadRow([
                      for (final digit in row)
                        _KeypadKey(
                          key: Key('amount-key-$digit'),
                          semanticLabel: '$digit',
                          onTap: () => _tapDigit(digit),
                          child: Text('$digit', style: keyStyle),
                        ),
                    ]),
                    const SizedBox(height: AmountKeypad._gap),
                  ],
                  _KeypadRow([
                    _KeypadKey(
                      key: const Key('amount-key-00'),
                      semanticLabel: 'Dois zeros',
                      onTap: _tapDoubleZero,
                      child: Text('00', style: keyStyle),
                    ),
                    _KeypadKey(
                      key: const Key('amount-key-0'),
                      semanticLabel: '0',
                      onTap: () => _tapDigit(0),
                      child: Text('0', style: keyStyle),
                    ),
                    _KeypadKey(
                      key: const Key('amount-key-backspace'),
                      semanticLabel: 'Apagar',
                      longPressHint: 'Limpar valor',
                      onTap: _tapBackspace,
                      onLongPress: _clearAll,
                      child: Icon(Icons.backspace_outlined, color: c.text),
                    ),
                  ]),
                ],
              ),
            ),
            const SizedBox(height: AmountKeypad._verticalPadding),
            _KeypadActions(
              onSave: widget.onSave,
              onSaveAndNew: widget.onSaveAndNew,
              showsSaveAndNew: widget.showsSaveAndNew,
            ),
          ],
        ),
      ),
    );
  }
}

class _KeypadRow extends StatelessWidget {
  const _KeypadRow(this.children);

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final (i, child) in children.indexed) ...[
        if (i > 0) const SizedBox(width: AmountKeypad._gap),
        Expanded(child: child),
      ],
    ],
  );
}

class _KeypadKey extends StatelessWidget {
  const _KeypadKey({
    required this.semanticLabel,
    required this.onTap,
    required this.child,
    super.key,
    this.onLongPress,
    this.longPressHint,
  });

  final String semanticLabel;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final String? longPressHint;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    button: true,
    label: semanticLabel,
    onLongPressHint: longPressHint,
    child: Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: AmountKeypad._keyRadius,
        enableFeedback: false,
        onTap: onTap,
        onLongPress: onLongPress,
        child: ExcludeSemantics(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: AmountKeypad._keyHeight,
              minHeight: AmountKeypad._keyHeight,
            ),
            child: Center(child: child),
          ),
        ),
      ),
    ),
  );
}

class _KeypadActions extends StatelessWidget {
  const _KeypadActions({
    required this.onSave,
    required this.onSaveAndNew,
    required this.showsSaveAndNew,
  });

  final VoidCallback? onSave;
  final VoidCallback? onSaveAndNew;
  final bool showsSaveAndNew;

  @override
  Widget build(BuildContext context) {
    final saveAndNew = TextButton(
      key: const Key('lancar-save-and-new'),
      style: TextButton.styleFrom(
        minimumSize: const Size(
          AmountKeypad._keyHeight,
          AmountKeypad._keyHeight,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12),
      ),
      onPressed: onSaveAndNew,
      child: const Text('Salvar e outro', textAlign: TextAlign.center),
    );
    final save = FilledButton(
      key: const Key('lancar-save'),
      style: FilledButton.styleFrom(
        minimumSize: const Size(
          AmountKeypad._keyHeight,
          AmountKeypad._keyHeight,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12),
      ),
      onPressed: onSave,
      child: const Text('Salvar', textAlign: TextAlign.center),
    );

    if (!showsSaveAndNew) return save;

    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(1);
        final stacked =
            constraints.maxWidth / scale < AmountKeypad._stackThreshold;
        if (stacked) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              saveAndNew,
              const SizedBox(height: AmountKeypad._gap),
              save,
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: saveAndNew),
            const SizedBox(width: AmountKeypad._gap),
            Expanded(child: save),
          ],
        );
      },
    );
  }
}
