import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../theme/tokens.dart';
import '../../application/manual_entry_service.dart';
import '../undo_snack_bar.dart';

typedef SavedEntry = ({String message, Set<String> ids});

enum _Undo { offered, done, failed }

class SavedLine extends ConsumerStatefulWidget {
  const SavedLine(this.entry, {required this.onUndone, super.key});

  static const _stackThreshold = 240.0;

  final SavedEntry entry;
  final VoidCallback onUndone;

  @override
  ConsumerState<SavedLine> createState() => _SavedLineState();
}

class _SavedLineState extends ConsumerState<SavedLine> {
  _Undo _status = _Undo.offered;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Scrollable.ensureVisible(
        context,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      );
    });
  }

  Future<void> _undo() async {
    if (_status != _Undo.offered) return;
    setState(() => _status = _Undo.done);
    final service = ref.read(manualEntryServiceProvider);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await service.undo(widget.entry.ids);
      if (mounted) widget.onUndone();
    } catch (error, stack) {
      debugPrint('Falha ao desfazer: ${error.runtimeType}\n$stack');
      if (mounted) {
        setState(() => _status = _Undo.failed);
      } else if (messenger.mounted) {
        messenger.showSnackBar(
          const SnackBar(content: Text(undoFailedMessage)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return Semantics(
      liveRegion: true,
      child: switch (_status) {
        _Undo.offered => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final message = Text(
                widget.entry.message,
                textAlign: TextAlign.center,
                style: text.bodyMedium,
              );
              final undo = TextButton(
                onPressed: _undo,
                child: const Text('Desfazer'),
              );
              final scale = MediaQuery.textScalerOf(context).scale(1);
              if (constraints.maxWidth / scale < SavedLine._stackThreshold) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [message, undo],
                );
              }
              return Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(child: message),
                  const SizedBox(width: 4),
                  const ExcludeSemantics(child: Text('·')),
                  undo,
                ],
              );
            },
          ),
        ),
        _Undo.done => const SizedBox.shrink(),
        _Undo.failed => Text(
          undoFailedMessage,
          textAlign: TextAlign.center,
          style: text.bodyMedium!.copyWith(color: c.danger),
        ),
      },
    );
  }
}
