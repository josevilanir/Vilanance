import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/app_database.dart';
import '../application/people_service.dart';

const _renameFailed = 'Não consegui renomear.';

class RenamePersonDialog extends ConsumerStatefulWidget {
  const RenamePersonDialog({required this.person, super.key});

  final PersonRow person;

  @override
  ConsumerState<RenamePersonDialog> createState() => _RenamePersonDialogState();
}

class _RenamePersonDialogState extends ConsumerState<RenamePersonDialog> {
  late final _controller = TextEditingController(text: widget.person.name);
  var _isBusy = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _close() {
    if (ModalRoute.of(context)?.isCurrent ?? false) Navigator.pop(context);
  }

  Future<void> _save() async {
    if (_isBusy) return;
    _isBusy = true;
    try {
      await ref
          .read(peopleServiceProvider)
          .rename(widget.person.id, _controller.text);
      if (mounted) _close();
    } on ShareRefusedException catch (refused) {
      _fail(switch (refused.reason) {
        ShareRefusal.emptyName => 'Escreva um nome.',
        ShareRefusal.duplicateName => 'Já existe uma pessoa com esse nome.',
        _ => _renameFailed,
      });
    } on Object catch (error, stack) {
      debugPrint('Falha ao renomear pessoa: ${error.runtimeType}\n$stack');
      _fail(_renameFailed);
    } finally {
      _isBusy = false;
    }
  }

  void _fail(String message) {
    if (mounted) setState(() => _error = message);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: const Text('Renomear'),
    content: TextField(
      key: const Key('rename-person-name'),
      controller: _controller,
      autofocus: true,
      textCapitalization: TextCapitalization.words,
      decoration: InputDecoration(
        labelText: 'Nome',
        errorText: _error,
        errorMaxLines: 3,
      ),
      onEditingComplete: _save,
    ),
    actions: [
      TextButton(onPressed: _close, child: const Text('Cancelar')),
      TextButton(onPressed: _save, child: const Text('Salvar')),
    ],
  );
}
