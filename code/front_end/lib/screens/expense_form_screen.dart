import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:spendwise_backend/spendwise_backend.dart' show BackendException;
import '../data/expense_store.dart';
import '../models/expense.dart';
import '../models/expense_category.dart';
import '../theme/app_theme.dart';
import '../widgets/app_header.dart';
import '../widgets/app_text_field.dart';

/// Add expense screen. If an [expense] is passed in, it works as the
/// Edit expense screen (the fields are pre-filled).
class ExpenseFormScreen extends StatefulWidget {
  final Expense? expense; // null = add, not null = edit

  const ExpenseFormScreen({super.key, this.expense});

  @override
  State<ExpenseFormScreen> createState() => _ExpenseFormScreenState();
}

class _ExpenseFormScreenState extends State<ExpenseFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _dateController = TextEditingController();

  String? _category;
  bool _saving = false; // blocks double taps while saving
  String _paymentMethod = paymentMethods.first; // Cash
  DateTime _date = DateTime.now();

  bool get _isEditing => widget.expense != null;

  @override
  void initState() {
    super.initState();
    final e = widget.expense;
    if (e != null) {
      _amountController.text = e.amount == e.amount.roundToDouble()
          ? e.amount.toStringAsFixed(0)
          : e.amount.toStringAsFixed(2);
      _descriptionController.text = e.description;
      _category = e.category;
      _paymentMethod = e.paymentMethod;
      _date = e.date;
    }
    _dateController.text = _formatDateField(_date);
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  // Shows the date like 11/26/2026
  String _formatDateField(DateTime d) {
    final mm = d.month.toString().padLeft(2, '0');
    final dd = d.day.toString().padLeft(2, '0');
    return '$mm/$dd/${d.year}';
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date.isAfter(now) ? now : _date,
      firstDate: DateTime(2020),
      lastDate: now, // can't record future expenses
    );
    if (picked != null) {
      setState(() {
        // keep the time of day so same-day expenses stay in order
        var next = DateTime(
            picked.year, picked.month, picked.day, _date.hour, _date.minute);
        // Picking today with a later saved time would be in the future
        // (the backend rejects that), so never go past the current time.
        if (next.isAfter(now)) next = now;
        _date = next;
        _dateController.text = _formatDateField(_date);
      });
    }
  }

  // ----- Validators (return an error message, or null if OK) -----
  String? _validateAmount(String value) {
    final text = value.trim();
    if (text.isEmpty) return 'Enter the amount';
    final amount = double.tryParse(text);
    if (amount == null) return 'Enter a valid number';
    if (amount <= 0) return 'Amount must be more than ₱0';
    if (amount > 1000000) return 'Amount is too large';
    return null;
  }

  String? _validateDescription(String value) {
    if (value.trim().isEmpty) return 'Add a short description';
    return null;
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;

    final amount = double.parse(_amountController.text.trim());
    final description = _descriptionController.text.trim();
    final messenger = ScaffoldMessenger.of(context);

    setState(() => _saving = true);
    try {
      final expense = Expense(
        id: widget.expense?.id,
        description: description,
        amount: amount,
        category: _category!,
        paymentMethod: _paymentMethod,
        date: _date,
      );
      if (_isEditing) {
        await ExpenseStore.instance.update(expense);
      } else {
        await ExpenseStore.instance.add(expense);
      }
    } on BackendException catch (e) {
      // For example: a validation message from the backend.
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
      return;
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not save. Please try again.')),
      );
      return;
    }
    if (!mounted) return;

    // Show a confirmation message on the previous screen
    Navigator.pop(context, true);
    messenger.showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check, color: Colors.white, size: 20),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                _isEditing ? 'Expense updated' : 'Expense saved',
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Same top bar as the other screens (logo + profile button)
            const AppHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // ----- Title + back button -----
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: PageHeading(
                                _isEditing ? 'Edit expense' : 'Add expense'),
                          ),
                          IconButton.outlined(
                            tooltip: 'Back',
                            icon: const Icon(Icons.arrow_back),
                            onPressed: () => Navigator.pop(context),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),

                      // ----- Amount -----
                      FormField<String>(
                        validator: (_) =>
                            _validateAmount(_amountController.text),
                        builder: (state) {
                          final hasError = state.hasError;
                          return Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(AppSpacing.sm),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: hasError
                                        ? AppColors.error
                                        : AppColors.border,
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    Text('How much did you spend?',
                                        style: textTheme.bodyMedium),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        const Text(
                                          '₱',
                                          style: TextStyle(
                                            fontSize: 32,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        SizedBox(
                                          width: 180,
                                          child: TextField(
                                            controller: _amountController,
                                            textAlign: TextAlign.center,
                                            keyboardType: const TextInputType
                                                .numberWithOptions(
                                                decimal: true),
                                            inputFormatters: [
                                              // digits and one decimal point, max 2 decimals
                                              FilteringTextInputFormatter.allow(
                                                  RegExp(r'^\d*\.?\d{0,2}')),
                                            ],
                                            style: const TextStyle(
                                              fontSize: 32,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.textMain,
                                            ),
                                            onChanged: (_) {
                                              if (state.hasError) {
                                                state.validate();
                                              }
                                            },
                                            decoration: const InputDecoration(
                                              hintText: '0.00',
                                              filled: false,
                                              border: InputBorder.none,
                                              enabledBorder: InputBorder.none,
                                              focusedBorder: InputBorder.none,
                                              errorBorder: InputBorder.none,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              if (hasError) ...[
                                const SizedBox(height: 4),
                                _FieldError(message: state.errorText ?? ''),
                              ],
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),

                      // ----- Category grid -----
                      Text('Choose a category', style: textTheme.titleMedium),
                      const SizedBox(height: AppSpacing.xs),
                      FormField<String>(
                        validator: (_) =>
                            _category == null ? 'Choose a category' : null,
                        builder: (state) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              GridView.count(
                                crossAxisCount: 4,
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                mainAxisSpacing: 8,
                                crossAxisSpacing: 8,
                                childAspectRatio: 0.8,
                                children: [
                                  for (final c in expenseCategories)
                                    _CategoryTile(
                                      category: c,
                                      selected: _category == c.name,
                                      onTap: () {
                                        setState(() => _category = c.name);
                                        state.didChange(c.name);
                                        if (state.hasError) state.validate();
                                      },
                                    ),
                                ],
                              ),
                              if (state.hasError) ...[
                                const SizedBox(height: 4),
                                _FieldError(message: state.errorText ?? ''),
                              ],
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),

                      // ----- Description -----
                      AppTextField(
                        label: 'Description',
                        hint: 'What was it for?',
                        controller: _descriptionController,
                        textCapitalization: TextCapitalization.sentences,
                        validator: _validateDescription,
                      ),
                      const SizedBox(height: AppSpacing.md),

                      // ----- Payment method -----
                      Text('Payment method', style: textTheme.titleMedium),
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.xs,
                        children: [
                          for (final method in paymentMethods)
                            ChoiceChip(
                              label: Text(method),
                              selected: _paymentMethod == method,
                              showCheckmark: true,
                              selectedColor: AppColors.lightGreen,
                              backgroundColor: Colors.white,
                              side: BorderSide(
                                color: _paymentMethod == method
                                    ? AppColors.primary
                                    : AppColors.border,
                              ),
                              onSelected: (_) =>
                                  setState(() => _paymentMethod = method),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),

                      // ----- Date -----
                      AppTextField(
                        label: 'Date',
                        hint: 'MM/DD/YYYY',
                        controller: _dateController,
                        readOnly: true,
                        onTap: _pickDate,
                        suffix: const Icon(Icons.calendar_today_outlined),
                        validator: (_) => null,
                      ),
                      const SizedBox(height: AppSpacing.md),

                      ElevatedButton(
                        onPressed: _saving ? null : _save,
                        child: Text(
                            _isEditing ? 'Save changes' : 'Save expense'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Error message with an icon (not color alone).
class _FieldError extends StatelessWidget {
  final String message;

  const _FieldError({required this.message});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.error_outline, size: 16, color: AppColors.error),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            message,
            style: const TextStyle(fontSize: 12, color: AppColors.error),
          ),
        ),
      ],
    );
  }
}

/// One tile in the category grid. A selected tile gets a colored border
/// AND a check icon (not color alone).
class _CategoryTile extends StatelessWidget {
  final ExpenseCategory category;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryTile({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tint = Color.alphaBlend(category.color.withAlpha(38), Colors.white);

    return Semantics(
      button: true,
      selected: selected,
      label: category.name,
      child: Material(
        color: selected ? tint : Colors.white,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? category.color : AppColors.border,
                width: selected ? 2 : 1,
              ),
            ),
            child: Stack(
              children: [
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(category.icon, color: category.color),
                      const SizedBox(height: 4),
                      Text(
                        category.name,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.textMain,
                        ),
                      ),
                    ],
                  ),
                ),
                if (selected)
                  Positioned(
                    top: 0,
                    right: 0,
                    child: Icon(Icons.check_circle,
                        size: 16, color: category.color),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}