import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/money.dart';
import '../../core/router.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../ai/ai_repository.dart';
import '../categories/categories_repository.dart';
import '../expenses/expenses_repository.dart';

/// Shows what AI read from the receipt. Nothing is saved until the user taps Save.
class ReviewScreen extends ConsumerStatefulWidget {
  const ReviewScreen({super.key, required this.draft});

  final Draft draft;

  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen> {
  late final _merchant = TextEditingController(text: widget.draft.merchant);
  late final _total = TextEditingController(text: amountInputText(widget.draft.amountMinor, widget.draft.currency));
  late String _currency = widget.draft.currency;
  late String? _categoryId = widget.draft.categoryId;
  late DateTime _spentAt = widget.draft.spentAt;
  String? _totalError;

  @override
  void dispose() {
    _merchant.dispose();
    _total.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(context: context, initialDate: _spentAt, firstDate: DateTime(2020), lastDate: DateTime.now());
    if (picked != null) {
      setState(() => _spentAt = DateTime(picked.year, picked.month, picked.day, _spentAt.hour, _spentAt.minute));
    }
  }

  Future<void> _save() async {
    final minor = parseAmount(_total.text);
    if (minor == null) {
      setState(() => _totalError = context.l10n.enterAmount);
      return;
    }
    await ref.read(expensesRepositoryProvider).add(
          amountMinor: minor,
          currency: _currency,
          categoryId: _categoryId,
          merchant: _merchant.text.trim(),
          note: widget.draft.note,
          paymentMethod: widget.draft.paymentMethod,
          source: 'receipt',
          spentAt: _spentAt,
        );
    if (mounted) context.go(Routes.home);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final draft = widget.draft;
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final locale = Localizations.localeOf(context).toString();
    final amountUnsure = draft.uncertain.contains('amount');
    final dateUnsure = draft.uncertain.contains('spent_at');

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(tooltip: l10n.back, icon: const Icon(Icons.arrow_back), onPressed: () => context.pop()),
        title: Text(l10n.reviewTitle, style: displayStyle(20)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(16)),
            child: Row(
              children: [
                const Icon(Icons.auto_awesome, size: 20, color: AppColors.primary),
                const SizedBox(width: 12),
                Expanded(child: Text(l10n.aiFilled, style: const TextStyle(fontSize: 13, height: 1.4, color: AppColors.primaryDeep))),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Column(
              children: [
                TextField(
                  controller: _merchant,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  decoration: InputDecoration(
                    labelText: l10n.merchant,
                    filled: false,
                    border: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                ),
                const Divider(),
                InkWell(
                  onTap: _pickDate,
                  child: Container(
                    color: dateUnsure ? AppColors.amberSoft : null,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(l10n.date, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                              const SizedBox(height: 4),
                              Text(DateFormat.yMMMd(locale).add_Hm().format(_spentAt),
                                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                              if (dateUnsure)
                                Text(l10n.checkThis,
                                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.amberText)),
                            ],
                          ),
                        ),
                        SegmentedButton<String>(
                          segments: const [
                            ButtonSegment(value: 'UZS', label: Text('UZS')),
                            ButtonSegment(value: 'USD', label: Text('USD')),
                          ],
                          selected: {_currency},
                          showSelectedIcon: false,
                          onSelectionChanged: (s) => setState(() => _currency = s.first),
                        ),
                      ],
                    ),
                  ),
                ),
                const Divider(),
                Container(
                  color: amountUnsure ? AppColors.amberSoft : null,
                  child: TextField(
                    controller: _total,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    style: displayStyle(26, weight: FontWeight.w700),
                    onChanged: (_) => setState(() => _totalError = null),
                    decoration: InputDecoration(
                      labelText: l10n.total,
                      helperText: amountUnsure ? l10n.checkThis : null,
                      errorText: _totalError,
                      filled: false,
                      border: InputBorder.none,
                      focusedBorder: InputBorder.none,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(l10n.category, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.muted)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in categories)
                ChoicePill(
                  label: c.label(l10n),
                  selected: c.id == _categoryId,
                  onTap: () => setState(() => _categoryId = c.id),
                ),
            ],
          ),
          if (draft.items.isNotEmpty) ...[
            const SizedBox(height: 16),
            AppCard(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(l10n.items(draft.items.length),
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.muted)),
                      ),
                      Text(draft.currency, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.muted)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  for (final item in draft.items)
                    Container(
                      margin: const EdgeInsets.symmetric(vertical: 2),
                      padding: EdgeInsets.symmetric(horizontal: item.uncertain ? 8 : 0, vertical: 6),
                      decoration: item.uncertain
                          ? BoxDecoration(color: AppColors.amberSoft, borderRadius: BorderRadius.circular(10))
                          : null,
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(item.name, style: const TextStyle(fontSize: 14)),
                                if (item.uncertain)
                                  Text(l10n.checkThis,
                                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.amberText)),
                              ],
                            ),
                          ),
                          Text(formatAmount(item.amountMinor, draft.currency),
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: Row(
            children: [
              OutlinedButton(onPressed: () => context.pushReplacement(Routes.scan), child: Text(l10n.retake)),
              const SizedBox(width: 12),
              Expanded(child: FilledButton(onPressed: _save, child: Text(l10n.saveExpense))),
            ],
          ),
        ),
      ),
    );
  }
}
