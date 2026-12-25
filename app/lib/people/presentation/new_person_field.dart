import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../database/app_database.dart';
import '../application/people_service.dart';
import 'pick_row.dart';

const _emptyName = 'Escreva um nome.';
const _createFailed = 'Não consegui criar a pessoa.';

class NewPersonField extends ConsumerStatefulWidget {
  const NewPersonField({required this.onCreated, super.key});

  final ValueChanged<PersonRow> onCreated;

  @override
  ConsumerState<NewPersonField> createState() => _NewPersonFieldState();
}

class _NewPersonFieldState extends ConsumerState<NewPersonField> {
  final _controller = TextEditingController();
  var _isOpen = false;
  var _isBusy = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    if (_isBusy) return;
    _isBusy = true;
    try {
      final person = await ref
          .read(peopleServiceProvider)
          .createPerson(_controller.text);
      if (!mounted) return;
      _controller.clear();
      setState(() {
        _isOpen = false;
        _error = null;
      });
      widget.onCreated(person);
    } on ShareRefusedException catch (refused) {
      _fail(
        refused.reason == ShareRefusal.emptyName ? _emptyName : _createFailed,
      );
    } on Object catch (error, stack) {
      debugPrint('Falha ao criar pessoa: ${error.runtimeType}\n$stack');
      _fail(_createFailed);
    } finally {
      _isBusy = false;
    }
  }

  void _fail(String message) {
    if (mounted) setState(() => _error = message);
  }

  @override
  Widget build(BuildContext context) {
    if (!_isOpen) {
      return PickRow(
        label: 'Nova pessoa',
        icon: Icons.person_add_alt_rounded,
        onTap: () => setState(() => _isOpen = true),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              key: const Key('new-person-name'),
              controller: _controller,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                hintText: 'Nome',
                errorText: _error,
                errorMaxLines: 3,
              ),
              onEditingComplete: _add,
            ),
          ),
          IconButton(
            tooltip: 'Adicionar',
            icon: const Icon(Icons.check_rounded),
            onPressed: _add,
          ),
        ],
      ),
    );
  }
}
