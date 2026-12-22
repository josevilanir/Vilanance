import 'package:finance_core/finance_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../accounts/presentation/account_fields.dart';
import '../../categories/application/categories_provider.dart';
import '../../database/app_database.dart';
import '../../theme/choice_sheet.dart';
import '../../theme/category_badge.dart';
import '../../theme/tokens.dart';
import '../application/merchant_rules_service.dart';
import 'rule_texts.dart';

/// T10: editar padrão, tipo de correspondência, nome e categoria; excluir.
Future<void> showRuleForm(BuildContext context, MerchantRule rule) =>
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => RuleFormSheet(rule: rule),
    );

class RuleFormSheet extends ConsumerStatefulWidget {
  const RuleFormSheet({required this.rule, super.key});

  final MerchantRule rule;

  @override
  ConsumerState<RuleFormSheet> createState() => _RuleFormSheetState();
}

class _RuleFormSheetState extends ConsumerState<RuleFormSheet> {
  late final _pattern = TextEditingController(text: widget.rule.pattern);
  late final _name = TextEditingController(text: widget.rule.cleanName ?? '');
  late RuleMatchType _matchType = widget.rule.matchType;
  late String? _categoryId = widget.rule.categoryId;
  String? _error;

  @override
  void dispose() {
    _pattern.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function(MerchantRulesService) action) async {
    try {
      await action(ref.read(merchantRulesServiceProvider));
      if (mounted) Navigator.pop(context);
    } on RuleRejected catch (e) {
      setState(() => _error = e.message);
    }
  }

  Future<void> _pickCategory(List<CategoryRow> categories) async {
    final picked = await showChoiceSheet<String?>(
      context,
      title: 'Categoria',
      current: _categoryId,
      options: [
        (value: null, label: 'Nenhuma', leading: null),
        for (final c in categories)
          (
            value: c.id,
            label: c.name,
            leading: CategoryBadge(icon: c.icon, hue: c.colorHue, size: 32),
          ),
      ],
    );
    if (picked != null) setState(() => _categoryId = picked.value);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final all = ref.watch(allCategoriesProvider).value ?? const [];
    // Para escolher, só as ativas.
    final active = ref.watch(categoriesProvider).value ?? const <CategoryRow>[];
    final category = all.where((c) => c.id == _categoryId).firstOrNull;
    final error = _error;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          24,
          0,
          24,
          24 + MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Editar regra', style: text.titleLarge),
            const SizedBox(height: 16),
            TextField(
              key: const Key('regra-padrao'),
              controller: _pattern,
              decoration: const InputDecoration(labelText: 'Texto na fatura'),
            ),
            const SizedBox(height: 8),
            ChoiceChipsRow<RuleMatchType>(
              values: const [
                RuleMatchType.contains,
                RuleMatchType.startsWith,
                RuleMatchType.exact,
              ],
              selected: _matchType,
              label: matchTypeLabel,
              onSelected: (v) => setState(() => _matchType = v),
            ),
            const SizedBox(height: 8),
            TextField(
              key: const Key('regra-nome'),
              controller: _name,
              decoration: const InputDecoration(labelText: 'Nome limpo'),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CategoryBadge(
                icon: category?.icon,
                hue: category?.colorHue,
              ),
              title: const Text('Categoria'),
              subtitle: Text(category?.name ?? 'Nenhuma'),
              onTap: () => _pickCategory(active),
            ),
            if (error != null)
              Text(
                error,
                style: text.bodySmall!.copyWith(color: context.colors.danger),
              ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => _run(
                (s) => s.update(
                  widget.rule.id,
                  pattern: _pattern.text,
                  matchType: _matchType,
                  cleanName: _name.text,
                  categoryId: _categoryId,
                ),
              ),
              child: const Text('Salvar'),
            ),
            TextButton(
              onPressed: () => _run((s) => s.delete(widget.rule.id)),
              child: const Text('Excluir regra'),
            ),
          ],
        ),
      ),
    );
  }
}
