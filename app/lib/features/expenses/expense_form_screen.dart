import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_exception.dart';
import '../../core/money.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../ai/ai_repository.dart';
import '../categories/categories_repository.dart';
import '../categories/category.dart';
import 'expense.dart';
import 'expenses_repository.dart';

/// Add a new expense, or edit one when [expenseKey] is given.
/// The amber field at the top lets AI fill the form from "lunch 45k yesterday".
class ExpenseFormScreen extends ConsumerStatefulWidget {
  const ExpenseFormScreen({super.key, this.expenseKey});

  final String? expenseKey;

  @override
  ConsumerState<ExpenseFormScreen> createState() => _ExpenseFormScreenState();
}

class _ExpenseFormScreenState extends ConsumerState<ExpenseFormScreen> {
  final _amount = TextEditingController();
  final _note = TextEditingController();
  final _quick = TextEditingController();

  Expense? _editing;
  String _currency = 'UZS';
  String? _categoryId;
  String _payment = 'card';
  String _source = 'manual';
  DateTime _spentAt = DateTime.now();
  bool _aiBusy = false;
  String? _amountError;

  // The text field edits the merchant when there is one (receipts, AI), else the note.
  // The other of the two is kept here so saving doesn't lose it.
  String _merchant = '';
  String _hiddenNote = '';

  @override
  void initState() {
    super.initState();
    final key = widget.expenseKey;
    if (key != null) {
      final e = ref.read(expensesRepositoryProvider).byKey(key);
      if (e != null) {
        _editing = e;
        _amount.text = amountInputText(e.amountMinor, e.currency);
        _note.text = e.title;
        _merchant = e.merchant;
        _hiddenNote = e.merchant.isNotEmpty ? e.note : '';
        _currency = e.currency;
        _categoryId = e.categoryId;
        _payment = e.paymentMethod;
        _source = e.source;
        _spentAt = e.spentAt;
      }
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    _quick.dispose();
    super.dispose();
  }

  Future<void> _quickAdd() async {
    final text = _quick.text.trim();
    if (text.isEmpty || _aiBusy) return;
    FocusScope.of(context).unfocus();
    setState(() => _aiBusy = true);
    try {
      final d = await ref.read(aiRepositoryProvider).parseText(text);
      if (!mounted) return;
      setState(() => _applyDraft(d));
      _quick.clear();
      context.showMessage(context.l10n.quickAddDone);
    } catch (e) {
      if (mounted) context.showMessage(describeError(e, context.l10n));
    } finally {
      if (mounted) setState(() => _aiBusy = false);
    }
  }

  void _applyDraft(Draft d) {
    _amount.text = amountInputText(d.amountMinor, d.currency);
    _note.text = d.merchant.isNotEmpty ? d.merchant : d.note;
    _merchant = d.merchant;
    _hiddenNote = d.merchant.isNotEmpty ? d.note : '';
    _currency = d.currency;
    _categoryId = d.categoryId ?? _categoryId;
    _payment = d.paymentMethod;
    _spentAt = d.spentAt;
    _source = 'ai_text';
    _amountError = null;
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _spentAt,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked == null) return;
    final now = DateTime.now();
    final sameDay = picked.year == now.year && picked.month == now.month && picked.day == now.day;
    setState(() => _spentAt = sameDay ? now : DateTime(picked.year, picked.month, picked.day, 12));
  }

  Future<void> _newCategory() async {
    final created = await showDialog<Category>(context: context, builder: (_) => const _NewCategoryDialog());
    if (created != null) setState(() => _categoryId = created.id);
  }

  Future<void> _save() async {
    final minor = parseAmount(_amount.text);
    if (minor == null) {
      setState(() => _amountError = context.l10n.enterAmount);
      return;
    }
    final repo = ref.read(expensesRepositoryProvider);
    final text = _note.text.trim();
    final hasMerchant = _merchant.isNotEmpty && text.isNotEmpty;
    final merchant = hasMerchant ? text : '';
    final note = hasMerchant ? _hiddenNote : text;
    final editing = _editing;

    if (editing == null) {
      await repo.add(
        amountMinor: minor,
        currency: _currency,
        categoryId: _categoryId,
        merchant: merchant,
        note: note,
        paymentMethod: _payment,
        source: _source,
        spentAt: _spentAt,
      );
    } else {
      await repo.update(editing.copyWith(
        amountMinor: minor,
        currency: _currency,
        categoryId: _categoryId,
        clearCategory: _categoryId == null,
        merchant: merchant,
        note: note,
        paymentMethod: _payment,
        spentAt: _spentAt,
      ));
    }
    if (mounted) context.pop();
  }

  Future<void> _delete() async {
    final l10n = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.deleteConfirm),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.cancel)),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l10n.delete)),
        ],
      ),
    );
    if (ok != true || _editing == null) return;
    await ref.read(expensesRepositoryProvider).delete(_editing!);
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final categories = ref.watch(categoriesProvider).value ?? const <Category>[];
    final locale = Localizations.localeOf(context).toString();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(tooltip: l10n.close, icon: const Icon(Icons.close), onPressed: () => context.pop()),
        title: Text(_editing == null ? l10n.newExpense : l10n.editExpense, style: displayStyle(17)),
        centerTitle: true,
        actions: [
          if (_editing != null)
            IconButton(tooltip: l10n.delete, icon: const Icon(Icons.delete_outline), onPressed: _delete),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          // amount + currency
          Center(
            child: IntrinsicWidth(
              child: TextField(
                controller: _amount,
                autofocus: _editing == null,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                textAlign: TextAlign.center,
                style: displayStyle(44, weight: FontWeight.w700),
                onChanged: (_) => setState(() => _amountError = null),
                decoration: InputDecoration(
                  hintText: '0',
                  filled: false,
                  border: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  errorText: _amountError,
                  suffixText: _currency,
                  suffixStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.muted),
                  constraints: const BoxConstraints(minWidth: 160),
                ),
              ),
            ),
          ),
          Center(
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'UZS', label: Text('UZS')),
                ButtonSegment(value: 'USD', label: Text('USD')),
              ],
              selected: {_currency},
              showSelectedIcon: false,
              onSelectionChanged: (s) => setState(() => _currency = s.first),
            ),
          ),
          const SizedBox(height: 16),

          // AI quick add (new expenses only)
          if (_editing == null)
            TextField(
              controller: _quick,
              enabled: !_aiBusy,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _quickAdd(),
              decoration: InputDecoration(
                fillColor: AppColors.amberSoft,
                hintText: l10n.quickAddHint,
                prefixIcon: const Icon(Icons.auto_awesome, color: AppColors.amberText, size: 20),
                suffixIcon: _aiBusy
                    ? const Padding(
                        padding: EdgeInsets.all(14),
                        child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                      )
                    : IconButton(tooltip: l10n.send, icon: const Icon(Icons.arrow_upward), onPressed: _quickAdd),
              ),
            ),
          const SizedBox(height: 16),

          Text(l10n.category, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.muted)),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 4,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 1.05,
            children: [
              for (final c in categories)
                _CategoryCell(
                  label: c.label(l10n),
                  color: c.colorValue,
                  selected: c.id == _categoryId,
                  onTap: () => setState(() => _categoryId = c.id == _categoryId ? null : c.id),
                ),
              _CategoryCell(label: l10n.newCategory, onTap: _newCategory),
            ],
          ),
          const SizedBox(height: 16),

          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Column(
              children: [
                TextField(
                  controller: _note,
                  textCapitalization: TextCapitalization.sentences,
                  maxLength: 120,
                  decoration: InputDecoration(
                    labelText: l10n.noteOrShop,
                    filled: false,
                    border: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    counterText: '',
                  ),
                ),
                const Divider(),
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: _pickDate,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(l10n.date, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                              const SizedBox(height: 4),
                              Text(DateFormat.yMMMd(locale).format(_spentAt),
                                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                      ),
                    ),
                    ChoicePill(label: l10n.cash, selected: _payment == 'cash', dark: true, onTap: () => setState(() => _payment = 'cash')),
                    const SizedBox(width: 6),
                    ChoicePill(label: l10n.card, selected: _payment == 'card', dark: true, onTap: () => setState(() => _payment = 'card')),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: FilledButton(onPressed: _save, child: Text(l10n.saveExpense)),
        ),
      ),
    );
  }
}

class _CategoryCell extends StatelessWidget {
  const _CategoryCell({required this.label, required this.onTap, this.color, this.selected = false});

  final String label;
  final Color? color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isNew = color == null;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: isNew ? Colors.transparent : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: selected ? AppColors.primary : (isNew ? const Color(0xFFAEB5C0) : Colors.transparent),
            width: selected ? 2 : 1.5,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (!isNew) ...[CategoryDot(color!, size: 14), const SizedBox(height: 8)],
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NewCategoryDialog extends ConsumerStatefulWidget {
  const _NewCategoryDialog();

  @override
  ConsumerState<_NewCategoryDialog> createState() => _NewCategoryDialogState();
}

class _NewCategoryDialogState extends ConsumerState<_NewCategoryDialog> {
  final _name = TextEditingController();
  String _color = categoryPalette.last;
  String _icon = 'tag';
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final c = await ref.read(categoriesRepositoryProvider).create(name: name, color: _color, icon: _icon);
      if (mounted) Navigator.pop(context, c);
    } catch (e) {
      if (mounted) setState(() => _error = describeError(e, context.l10n));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.newCategoryTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _name,
            autofocus: true,
            maxLength: 32,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(labelText: l10n.categoryName, fillColor: AppColors.background),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final hex in categoryPalette)
                Semantics(
                  selected: hex == _color,
                  button: true,
                  label: hex,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => setState(() => _color = hex),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: parseHexColor(hex),
                        shape: BoxShape.circle,
                        border: Border.all(color: hex == _color ? AppColors.ink : Colors.transparent, width: 2.5),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 4,
            children: [
              for (final entry in categoryIcons.entries)
                IconButton(
                  tooltip: entry.key,
                  isSelected: entry.key == _icon,
                  onPressed: () => setState(() => _icon = entry.key),
                  icon: Icon(entry.value, size: 20),
                  style: IconButton.styleFrom(
                    backgroundColor: entry.key == _icon ? AppColors.primarySoft : null,
                    foregroundColor: entry.key == _icon ? AppColors.primary : AppColors.muted,
                  ),
                ),
            ],
          ),
          if (_error != null) Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(_error!, style: const TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        TextButton(onPressed: _busy ? null : _create, child: Text(l10n.create)),
      ],
    );
  }
}
