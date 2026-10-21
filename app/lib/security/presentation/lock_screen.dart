import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../theme/tokens.dart';
import '../application/app_lock.dart';

/// T00 Bloqueio: o nome do app e o prompt de biometria. Nenhum dado
/// financeiro. `Material` e não `Scaffold`: os avisos do app (que ficam por
/// baixo) não aparecem aqui.
class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key});

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  @override
  void initState() {
    super.initState();
    // Ao abrir e ao rebloquear, o prompt já vem aberto.
    WidgetsBinding.instance.addPostFrameCallback((_) => _unlock());
  }

  Future<void> _unlock() => ref.read(appLockProvider.notifier).unlock();

  @override
  Widget build(BuildContext context) {
    final lock = ref.watch(appLockProvider);
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return Material(
      color: c.page,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            children: [
              const Spacer(),
              Icon(Icons.lock_outline_rounded, size: 48, color: c.textVariant),
              const SizedBox(height: 16),
              Text('Vilanance', style: text.headlineLarge),
              const SizedBox(height: 8),
              Text(
                lock.lockedOut
                    ? 'Muitas tentativas. Espere um pouco e tente de novo.'
                    : 'Use a biometria ou o bloqueio de tela do aparelho.',
                textAlign: TextAlign.center,
                style: text.bodyMedium!.copyWith(color: c.textVariant),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: lock.authenticating ? null : _unlock,
                  child: const Text('Desbloquear'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
