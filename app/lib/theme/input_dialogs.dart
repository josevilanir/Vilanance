import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Diálogo com um campo de texto. Devolve o texto confirmado, ou nulo se
/// cancelado.
Future<String?> showTextInputDialog(
  BuildContext context, {
  required String title,
  String initial = '',
  String? label,
  TextInputType keyboardType = TextInputType.text,
  List<TextInputFormatter> inputFormatters = const [],
  int maxLines = 1,
}) => showDialog<String>(
  context: context,
  builder: (context) => _TextInputDialog(
    title: title,
    initial: initial,
    label: label,
    keyboardType: keyboardType,
    inputFormatters: inputFormatters,
    maxLines: maxLines,
  ),
);

class _TextInputDialog extends StatefulWidget {
  const _TextInputDialog({
    required this.title,
    required this.initial,
    required this.label,
    required this.keyboardType,
    required this.inputFormatters,
    required this.maxLines,
  });

  final String title;
  final String initial;
  final String? label;
  final TextInputType keyboardType;
  final List<TextInputFormatter> inputFormatters;
  final int maxLines;

  @override
  State<_TextInputDialog> createState() => _TextInputDialogState();
}

class _TextInputDialogState extends State<_TextInputDialog> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: TextField(
      key: const Key('input-dialog-field'),
      controller: _controller,
      autofocus: true,
      keyboardType: widget.keyboardType,
      inputFormatters: widget.inputFormatters,
      maxLines: widget.maxLines,
      decoration: InputDecoration(labelText: widget.label),
      onSubmitted: (v) => Navigator.pop(context, v),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
        onPressed: () => Navigator.pop(context, _controller.text),
        child: const Text('Salvar'),
      ),
    ],
  );
}
