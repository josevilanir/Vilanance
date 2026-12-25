import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';

import '../../database/app_database.dart';
import '../../theme/money_input.dart';
import '../../theme/tokens.dart';
import '../application/owner_choice.dart';
import 'new_person_field.dart';
import 'pick_row.dart';

const _pinnedFooterMinHeight = 300.0;

class SplitEditor extends StatefulWidget {
  const SplitEditor({
    required this.amountCents,
    required this.current,
    required this.people,
    required this.discreet,
    required this.onDone,
    required this.onBack,
    super.key,
  });

  final int amountCents;
  final OwnerChoice current;
  final List<PersonRow> people;
  final bool discreet;
  final ValueChanged<OwnerChoice> onDone;
  final VoidCallback onBack;

  @override
  State<SplitEditor> createState() => _SplitEditorState();
}

class _SplitEditorState extends State<SplitEditor> {
  late final _selected = {..._initialValues.keys};
  late var _isEqual = widget.current is! OwnerCustom;
  late var _isUntouched =
      widget.current is OwnerEqualSplit || widget.current is OwnerCustom;
  late var _typed = {..._initialValues};

  Map<String, int> get _initialValues =>
      widget.current is OwnerCustom && widget.amountCents != 0
      ? {
          for (final share in widget.current.sharesFor(widget.amountCents))
            share.personId: share.amountCents.abs(),
        }
      : {for (final id in widget.current.personIds) id: 0};

  bool get _hasTotal => widget.amountCents != 0;

  Map<String, int> get _values => _isEqual
      ? {
          for (final s in splitEqually(widget.amountCents, [..._selected]))
            s.personId: s.amountCents.abs(),
        }
      : {for (final id in _selected) id: _typed[id] ?? 0};

  int get _ownerCents =>
      widget.amountCents.abs() -
      _values.values.fold<int>(0, (sum, cents) => sum + cents);

  String? get _problem {
    if (_isUntouched || _selected.isEmpty || !_hasTotal) return null;
    final values = _values;
    if (values.isEmpty) return 'O valor é pequeno demais para dividir.';
    if (_ownerCents < 0) {
      final excess = formatBrl(-_ownerCents, discreet: widget.discreet);
      return 'Passou $excess do valor.';
    }
    for (final person in widget.people) {
      if (values[person.id] == 0) return 'Falta o valor de ${person.name}.';
    }
    return values.containsValue(0) ? 'Falta um valor.' : null;
  }

  OwnerChoice get _result {
    if (_isUntouched) return widget.current;
    if (_selected.isEmpty) return const OwnerMine();
    if (_isEqual) return OwnerEqualSplit([..._selected]);
    final sign = widget.amountCents.sign;
    return OwnerCustom([
      for (final e in _values.entries) PersonShare(e.key, sign * e.value),
    ], totalCents: widget.amountCents);
  }

  void _change(VoidCallback change) => setState(() {
    change();
    _isUntouched = false;
    if (!_hasTotal) _isEqual = true;
  });

  void _toggle(String id) => _change(() {
    if (!_selected.remove(id)) _selected.add(id);
  });

  void _type(String id, int cents) => _change(() {
    if (_isEqual) _typed = _values;
    _isEqual = false;
    _typed[id] = cents;
  });

  void _done() {
    if (_problem == null) widget.onDone(_result);
  }

  String get _summary {
    if (_hasTotal) {
      return 'Sua parte: '
          '${formatBrl(_ownerCents, discreet: widget.discreet)}';
    }
    return _isEqual
        ? 'Partes iguais.'
        : 'Digite o valor da compra para mudar as partes.';
  }

  @override
  Widget build(BuildContext context) {
    final footer = _Footer(
      summary: _summary,
      problem: _problem,
      onEqual: _isEqual || !_hasTotal
          ? null
          : () => _change(() => _isEqual = true),
      onBack: widget.onBack,
      onDone: _done,
    );
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    return LayoutBuilder(
      builder: (context, constraints) {
        final isTight =
            constraints.maxHeight < _pinnedFooterMinHeight * textScale;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _Title(),
                    _ShareRows(
                      people: widget.people,
                      selected: _selected,
                      values: _values,
                      hasTotal: _hasTotal,
                      discreet: widget.discreet,
                      onToggle: _toggle,
                      onType: _type,
                    ),
                    NewPersonField(
                      onCreated: (p) => _change(() => _selected.add(p.id)),
                    ),
                    if (isTight) footer,
                  ],
                ),
              ),
            ),
            if (!isTight) footer,
          ],
        );
      },
    );
  }
}

class _ShareRows extends StatelessWidget {
  const _ShareRows({
    required this.people,
    required this.selected,
    required this.values,
    required this.hasTotal,
    required this.discreet,
    required this.onToggle,
    required this.onType,
  });

  final List<PersonRow> people;
  final Set<String> selected;
  final Map<String, int> values;
  final bool hasTotal;
  final bool discreet;
  final ValueChanged<String> onToggle;
  final void Function(String id, int cents) onType;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final person in people) ...[
        PickRow(
          key: ValueKey('split-${person.id}'),
          label: person.name,
          isChecked: selected.contains(person.id),
          onTap: () => onToggle(person.id),
        ),
        if (hasTotal && selected.contains(person.id))
          _ShareField(
            key: ValueKey('share-${person.id}'),
            name: person.name,
            cents: values[person.id] ?? 0,
            discreet: discreet,
            onChanged: (cents) => onType(person.id, cents),
          ),
      ],
    ],
  );
}

class _Title extends StatelessWidget {
  const _Title();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
    child: Text(
      'Dividir a compra',
      style: Theme.of(context).textTheme.headlineSmall,
    ),
  );
}

class _Footer extends StatelessWidget {
  const _Footer({
    required this.summary,
    required this.problem,
    required this.onEqual,
    required this.onBack,
    required this.onDone,
  });

  final String summary;
  final String? problem;
  final VoidCallback? onEqual;
  final VoidCallback onBack;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            liveRegion: problem != null,
            child: Text(
              problem ?? summary,
              style: problem == null
                  ? text.titleSmall
                  : text.titleSmall!.copyWith(color: context.colors.danger),
            ),
          ),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            children: [
              TextButton(onPressed: onBack, child: const Text('Voltar')),
              if (onEqual != null)
                TextButton(
                  onPressed: onEqual,
                  child: const Text('Partes iguais'),
                ),
            ],
          ),
          FilledButton(
            onPressed: problem == null ? onDone : null,
            child: const Text('Concluir'),
          ),
        ],
      ),
    );
  }
}

class _ShareField extends StatefulWidget {
  const _ShareField({
    required this.name,
    required this.cents,
    required this.discreet,
    required this.onChanged,
    super.key,
  });

  final String name;
  final int cents;
  final bool discreet;
  final ValueChanged<int> onChanged;

  @override
  State<_ShareField> createState() => _ShareFieldState();
}

class _ShareFieldState extends State<_ShareField> {
  late final _controller = TextEditingController(text: _text);

  String get _text => widget.cents == 0 ? '' : formatCents(widget.cents);

  @override
  void didUpdateWidget(_ShareField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (parseCents(_controller.text) != widget.cents) _controller.text = _text;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _selectAll() => _controller.selection = TextSelection(
    baseOffset: 0,
    extentOffset: _controller.text.length,
  );

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(56, 0, 16, 8),
    child: Semantics(
      label: 'Parte de ${widget.name}',
      child: TextField(
        controller: _controller,
        obscureText: widget.discreet,
        keyboardType: TextInputType.number,
        inputFormatters: [CentsInputFormatter()],
        decoration: const InputDecoration(prefixText: r'R$ ', hintText: '0,00'),
        onTap: _selectAll,
        onTapOutside: dismissNumericKeyboard,
        onChanged: (v) => widget.onChanged(parseCents(v)),
      ),
    ),
  );
}
