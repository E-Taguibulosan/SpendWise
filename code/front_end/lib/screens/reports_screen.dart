import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../data/expense_store.dart';
import '../models/expense.dart';
import '../models/expense_category.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/app_header.dart';

enum _Range { today, week, month, all }

const Map<_Range, String> _rangeLabels = {
  _Range.today: 'Today',
  _Range.week: 'Week',
  _Range.month: 'Month',
  _Range.all: 'All time',
};

const Color _border = Color(0xFFDDE7E3);

/// Reports tab: segmented range, total, donut chart, breakdown,
/// and the highest-spending category.
class ReportsScreen extends StatefulWidget {
  /// Opens the Settings tab when the profile button is tapped.
  final VoidCallback? onProfileTap;

  const ReportsScreen({super.key, this.onProfileTap});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  _Range _range = _Range.month;

  List<Expense> _inRange() {
    final now = DateTime.now();
    final startToday = DateTime(now.year, now.month, now.day);
    final weekStart = startToday.subtract(const Duration(days: 6));

    return ExpenseStore.instance.expenses.where((e) {
      switch (_range) {
        case _Range.today:
          return isSameDay(e.date, now);
        case _Range.week:
          return !e.date.isBefore(weekStart);
        case _Range.month:
          return e.date.year == now.year && e.date.month == now.month;
        case _Range.all:
          return true;
      }
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final expenses = _inRange();
    final total = expenses.fold<double>(0, (sum, e) => sum + e.amount);

    // Total per category (all 8 categories, even if 0)
    final Map<String, double> byCategory = {
      for (final c in expenseCategories) c.name: 0,
    };
    for (final e in expenses) {
      final key = categoryByName(e.category).name;
      byCategory[key] = (byCategory[key] ?? 0) + e.amount;
    }

    // Highest-spending category (only if something was spent)
    String? topName;
    double topAmount = 0;
    byCategory.forEach((name, amount) {
      if (amount > topAmount) {
        topName = name;
        topAmount = amount;
      }
    });

    final count = expenses.length;

    return SafeArea(
      child: Column(
        children: [
          AppHeader(onProfileTap: widget.onProfileTap),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const PageHeading('Reports'),
                const SizedBox(height: 16),

                // Segmented range control
                _Segmented(
                  selected: _range,
                  onChanged: (r) => setState(() => _range = r),
                ),
                const SizedBox(height: 16),

                // Total + donut
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        const Text(
                          'Total spending',
                          style: TextStyle(
                            fontSize: 14,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          formatPeso(total),
                          style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textMain,
                          ),
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          width: 240,
                          height: 240,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              CustomPaint(
                                size: const Size(240, 240),
                                painter: _DonutPainter(
                                  [
                                    for (final c in expenseCategories)
                                      if ((byCategory[c.name] ?? 0) > 0)
                                        _Slice(byCategory[c.name]!, c.color),
                                  ],
                                  total,
                                ),
                              ),
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.pie_chart_outline,
                                    size: 32,
                                    color: AppColors.primary,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '$count ${count == 1 ? 'expense' : 'expenses'}',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          count == 0
                              ? 'Add an expense to bring your insights to life.'
                              : 'Your spending, at a glance.',
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Spending breakdown (all categories)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Spending breakdown',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textMain,
                          ),
                        ),
                        const SizedBox(height: 8),
                        for (final c in expenseCategories)
                          _BreakdownRow(
                            name: c.name,
                            color: c.color,
                            amount: byCategory[c.name] ?? 0,
                            percent: total == 0
                                ? 0
                                : (byCategory[c.name] ?? 0) / total,
                          ),
                      ],
                    ),
                  ),
                ),

                // Highest-spending category
                if (topName != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.lightGreen,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.auto_graph,
                            size: 32, color: AppColors.primary),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Highest-spending category',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '$topName · ${formatPeso(topAmount)}',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textMain,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// White rounded control with 4 options. The selected one is highlighted
/// and bold (so it does not rely on color alone).
class _Segmented extends StatelessWidget {
  final _Range selected;
  final ValueChanged<_Range> onChanged;

  const _Segmented({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Row(
        children: [
          for (final r in _Range.values)
            Expanded(
              child: Semantics(
                button: true,
                selected: r == selected,
                label: _rangeLabels[r],
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => onChanged(r),
                  child: Container(
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: r == selected
                          ? AppColors.lightGreen
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _rangeLabels[r]!,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight:
                            r == selected ? FontWeight.w700 : FontWeight.w500,
                        color: r == selected
                            ? AppColors.primary
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  final String name;
  final Color color;
  final double amount;
  final double percent; // 0 to 1

  const _BreakdownRow({
    required this.name,
    required this.color,
    required this.amount,
    required this.percent,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              name,
              style: const TextStyle(fontSize: 16, color: AppColors.textMain),
            ),
          ),
          Text(
            formatPeso(amount),
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textMain,
            ),
          ),
          SizedBox(
            width: 52,
            child: Text(
              '${(percent * 100).toStringAsFixed(0)}%',
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Slice {
  final double amount;
  final Color color;
  const _Slice(this.amount, this.color);
}

/// Draws the donut with arcs (no extra package needed).
class _DonutPainter extends CustomPainter {
  final List<_Slice> slices;
  final double total;

  _DonutPainter(this.slices, this.total);

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 34.0;
    final rect = Rect.fromLTWH(
      stroke / 2,
      stroke / 2,
      size.width - stroke,
      size.height - stroke,
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;

    // Light grey track (also what you see when there is no data)
    paint.color = const Color(0xFFE8EFEC);
    canvas.drawArc(rect, 0, 2 * math.pi, false, paint);

    if (total <= 0) return;

    var start = -math.pi / 2; // start at the top
    for (final s in slices) {
      final sweep = s.amount / total * 2 * math.pi;
      paint.color = s.color;
      canvas.drawArc(rect, start, sweep, false, paint);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) => true;
}