import 'package:material_ui/material_ui.dart';
import '../data/expense_store.dart';
import '../models/expense.dart';
import '../models/expense_category.dart';
import '../theme/app_theme.dart';
import '../widgets/app_header.dart';
import '../widgets/expense_card.dart';
import 'expense_details_screen.dart';
import 'expense_form_screen.dart';

/// History tab: search, filter by category, and the full list of expenses.
/// Tapping an expense opens the Details screen.
class HistoryScreen extends StatefulWidget {
  /// Opens the Settings tab when the profile button is tapped.
  final VoidCallback? onProfileTap;

  const HistoryScreen({super.key, this.onProfileTap});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String _selectedCategory = 'All';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Expenses after applying the search text and the category filter,
  /// newest first.
  List<Expense> get _filtered {
    final q = _query.trim().toLowerCase();
    final result = ExpenseStore.instance.expenses.where((e) {
      final matchesCategory =
          _selectedCategory == 'All' || e.category == _selectedCategory;
      final matchesSearch = q.isEmpty ||
          e.description.toLowerCase().contains(q) ||
          e.category.toLowerCase().contains(q);
      return matchesCategory && matchesSearch;
    }).toList();
    result.sort((a, b) => b.date.compareTo(a.date));
    return result;
  }

  Future<void> _openAddExpense() async {
    // Navigation: confirmed (History -> Add expense form).
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ExpenseFormScreen()),
    );
    if (mounted) setState(() {}); // show the new expense
  }

  Future<void> _openDetails(Expense expense) async {
    // Navigation: confirmed (History -> Expense details).
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ExpenseDetailsScreen(expense: expense),
      ),
    );
    // The expense may have been edited or deleted, so refresh the list.
    if (mounted) setState(() {});
  }

  void _clearFilters() {
    _searchController.clear();
    setState(() {
      _query = '';
      _selectedCategory = 'All';
    });
  }

  @override
  Widget build(BuildContext context) {
    final expenses = _filtered;
    final hasAnyExpenses = ExpenseStore.instance.expenses.isNotEmpty;

    return SafeArea(
      child: Column(
        children: [
          AppHeader(onProfileTap: widget.onProfileTap),

          // Title + "+ Add expense"
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Expanded(child: PageHeading('History')),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 48),
                  ),
                  onPressed: _openAddExpense,
                  icon: const Icon(Icons.add),
                  label: const Text('Add expense'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Search field
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                hintText: 'Search your expenses',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      ),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Category filter chips (selected chip also shows a check icon).
          // Not in the Figma: remove this block if the group does not want it.
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 24),
              children: [
                _chip('All'),
                for (final c in expenseCategories) _chip(c.name),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // Count
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Total expenses: ${expenses.length}',
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),

          // List or empty states
          Expanded(
            child: !hasAnyExpenses
                ? _StateMessage(
                    icon: Icons.receipt_long,
                    title: 'No expenses yet',
                    message: 'Tap + to add your first one.',
                    actionLabel: 'Add expense',
                    onAction: _openAddExpense,
                  )
                : expenses.isEmpty
                    ? _StateMessage(
                        icon: Icons.search_off,
                        title: 'No matches found',
                        message:
                            'Try a different word or choose another category.',
                        actionLabel: 'Clear filters',
                        onAction: _clearFilters,
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                        itemCount: expenses.length,
                        itemBuilder: (context, index) {
                          final expense = expenses[index];
                          return ExpenseCard(
                            expense: expense,
                            onTap: () => _openDetails(expense),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String name) {
    final selected = _selectedCategory == name;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(name),
        selected: selected,
        showCheckmark: true,
        onSelected: (_) => setState(() => _selectedCategory = name),
      ),
    );
  }
}

/// Empty state and no-results state (icon + text, never color alone).
class _StateMessage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _StateMessage({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: AppColors.textSecondary),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.textMain,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
            if (actionLabel != null) ...[
              const SizedBox(height: 16),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 48),
                ),
                onPressed: onAction,
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}