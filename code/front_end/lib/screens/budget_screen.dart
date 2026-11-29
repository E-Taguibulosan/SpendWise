import 'package:material_ui/material_ui.dart';
import '../data/dummy_data.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';

/// Set the monthly budget. Opened from the Dashboard link and from Settings.
class BudgetScreen extends StatefulWidget {
  const BudgetScreen({super.key});

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    final b = dummyMonthlyBudget;
    _controller = TextEditingController(
      text: b == b.roundToDouble() ? b.toStringAsFixed(0) : b.toStringAsFixed(2),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double get _spentThisMonth {
    final now = DateTime.now();
    return dummyExpenses
        .where((e) => e.date.year == now.year && e.date.month == now.month)
        .fold<double>(0, (sum, e) => sum + e.amount);
  }

  String? _validate(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return 'Enter your monthly budget';
    final number = double.tryParse(text);
    if (number == null) return 'Enter numbers only';
    if (number <= 0) return 'Budget must be more than 0';
    if (number > 1000000) return 'Budget is too large';
    return null;
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final value = double.parse(_controller.text.trim());

    // TODO (Backend dev): save the budget to the database / SharedPreferences.
    dummyMonthlyBudget = value;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 8),
            Text('Budget set to ${formatPeso(value)}'),
          ],
        ),
      ),
    );
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final spent = _spentThisMonth;

    return Scaffold(
      appBar: AppBar(title: const Text('Monthly budget')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(formatMonthYear(DateTime.now()),
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'Spent so far: ${formatPeso(spent)}',
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 24),
            Form(
              key: _formKey,
              child: TextFormField(
                controller: _controller,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                autovalidateMode: AutovalidateMode.onUserInteraction,
                validator: _validate,
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
                decoration: const InputDecoration(
                  labelText: 'Budget for this month',
                  prefixText: '₱ ',
                  helperText: 'You can change this any time.',
                ),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: _save,
                child: const Text('Save budget'),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 48,
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}