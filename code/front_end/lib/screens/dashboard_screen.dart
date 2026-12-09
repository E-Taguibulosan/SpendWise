import 'package:material_ui/material_ui.dart';
import '../data/expense_store.dart';
import '../data/session.dart';
import '../models/expense.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/app_logo.dart';
import '../widgets/budget_card.dart';
import '../widgets/expense_card.dart';
import 'expense_form_screen.dart';
import 'expense_details_screen.dart';

class DashboardScreen extends StatefulWidget {
  /// Message shown once after signing up (for example, the welcome toast).
  final String? welcomeMessage;

  /// Called when "See all" is tapped (MainScreen switches to History).
  final VoidCallback? onSeeAll;

  /// Called when "Manage monthly budget" is tapped.
  final VoidCallback? onManageBudget;

  const DashboardScreen({
    super.key,
    this.welcomeMessage,
    this.onSeeAll,
    this.onManageBudget,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    final message = widget.welcomeMessage;
    if (message != null) {
      // Show the welcome toast after the first frame is drawn
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check, color: Colors.white, size: 20),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(message,
                      style: const TextStyle(color: Colors.white)),
                ),
              ],
            ),
          ),
        );
      });
    }
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 18) return 'Good afternoon';
    return 'Good evening';
  }

  Future<void> _openAddExpense() async {
  await Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const ExpenseFormScreen()),
  );
  if (mounted) setState(() {}); // refresh totals after saving
}

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final name = currentUser?.name ?? 'there';
    final store = ExpenseStore.instance;
    final allExpenses = store.expenses;
    final budget = store.monthlyBudget; // null = not set yet

    // Totals from the expense list
    final thisMonth = allExpenses
        .where((e) => e.date.year == now.year && e.date.month == now.month)
        .toList();
    final monthSpent = thisMonth.fold<double>(0, (sum, e) => sum + e.amount);
    final todayTotal = allExpenses
        .where((e) => isSameDay(e.date, now))
        .fold<double>(0, (sum, e) => sum + e.amount);

    // 3 newest expenses
    final List<Expense> sorted = [...allExpenses]
      ..sort((a, b) => b.date.compareTo(a.date));
    final recentThree = sorted.take(3).toList();

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            // ----- Top row: logo + avatar -----
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const AppLogo(),
                CircleAvatar(
                  radius: 18,
                  backgroundColor: AppColors.lightGreen,
                  child: Text(
                    name.isEmpty ? '?' : name[0].toUpperCase(),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),

            // ----- Greeting -----
            const Text(
              'A LITTLE CLARITY, EVERY DAY',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.4,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 4),
            Text('${_greeting()}, $name',
                style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 4),
            Text("Let's make every peso count today.",
                style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: AppSpacing.sm),

            // ----- Add expense button -----
            ElevatedButton.icon(
              onPressed: _openAddExpense,
              icon: const Icon(Icons.add),
              label: const Text('Add expense'),
            ),
            const SizedBox(height: AppSpacing.sm),

            // ----- Budget card -----
            if (budget == null)
              _NoBudgetCard(onSet: widget.onManageBudget)
            else
              BudgetCard(
                spent: monthSpent,
                budget: budget,
                onManageBudget: widget.onManageBudget,
              ),
            const SizedBox(height: AppSpacing.sm),

            // ----- Two stat tiles -----
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _StatTile(
                      label: "Today's total",
                      value: formatPeso(todayTotal),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: _StatTile(
                      label: 'Expenses this month',
                      value: '${thisMonth.length}',
                      caption: thisMonth.length == 1
                          ? 'little moment tracked'
                          : 'little moments tracked',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // ----- Recent expenses -----
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Recent expenses',
                    style: Theme.of(context).textTheme.titleMedium),
                TextButton(
                  onPressed: widget.onSeeAll,
                  child: const Text('See all →'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),

            if (recentThree.isEmpty)
              _EmptyRecent(onAdd: _openAddExpense)
            else
              for (final expense in recentThree) ...[
                ExpenseCard(
                expense: expense,
                  onTap: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ExpenseDetailsScreen(expense: expense),
                      ),
                    );
                    if (mounted) {
                      setState(() {}); // refresh totals after edit or delete
                    }
                  },
                ),
              ],
          ],
        ),
      ),
    );
  }
}

/// Small white tile with a label, a big value, and an optional caption.
class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final String? caption;

  const _StatTile({required this.label, required this.value, this.caption});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(
                    fontSize: 12, color: AppColors.textSecondary)),
            const SizedBox(height: 4),
            Text(value,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMain,
                )),
            if (caption != null)
              Text(caption!,
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}

/// Shown instead of the budget card until a budget is set for this month.
class _NoBudgetCard extends StatelessWidget {
  final VoidCallback? onSet;

  const _NoBudgetCard({this.onSet});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('No monthly budget yet',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            const Text(
              'Set a budget to see how much you have left this month.',
              style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton(
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
              onPressed: onSet,
              child: const Text('Set monthly budget'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shown when there are no expenses yet.
class _EmptyRecent extends StatelessWidget {
  final VoidCallback onAdd;

  const _EmptyRecent({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(
                color: AppColors.lightGreen,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.receipt_long,
                  size: 32, color: AppColors.primary),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text('Your story starts here',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            const Text(
              'No expenses yet. Tap + to add your first one.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton(
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
              onPressed: onAdd,
              child: const Text('Add your first expense'),
            ),
          ],
        ),
      ),
    );
  }
} 