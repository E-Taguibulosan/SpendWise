import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';

/// Big green card: spent this month, progress bar, remaining, and status.
/// The status always shows an ICON + TEXT (never color alone).
class BudgetCard extends StatelessWidget {
  final double spent;
  final double budget;
  final VoidCallback? onManageBudget;

  const BudgetCard({
    super.key,
    required this.spent,
    required this.budget,
    this.onManageBudget,
  });

  @override
  Widget build(BuildContext context) {
    final percent = budget <= 0 ? 0.0 : spent / budget;
    final remaining = budget - spent;
    final isOver = remaining < 0;
    final isNearLimit = !isOver && percent >= 0.8;

    IconData statusIcon;
    Color statusColor;
    String statusText;
    if (isOver) {
      statusIcon = Icons.error_outline;
      statusColor = AppColors.error;
      statusText = '${formatPeso(-remaining)} over budget';
    } else if (isNearLimit) {
      statusIcon = Icons.warning_amber_rounded;
      statusColor = AppColors.warning;
      statusText = '${(percent * 100).round()}% used';
    } else {
      statusIcon = Icons.check_circle_outline;
      statusColor = AppColors.primary;
      statusText = '${(percent * 100).round()}% used';
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.xs),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title + month chip
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Spent this month',
                  style: TextStyle(fontSize: 14, color: Colors.white)),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(45),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  formatMonthYear(DateTime.now()),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),

          // ₱spent / ₱budget
          Text.rich(
            TextSpan(
              style: const TextStyle(color: Colors.white),
              children: [
                TextSpan(
                  text: formatPeso(spent),
                  style: const TextStyle(
                      fontSize: 32, fontWeight: FontWeight.w700),
                ),
                TextSpan(
                  text: ' / ${formatPeso(budget)}',
                  style: const TextStyle(fontSize: 16),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),

          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: percent.clamp(0.0, 1.0),
              minHeight: 10,
              backgroundColor: Colors.white.withAlpha(70),
              color: Colors.white,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),

          // Remaining + status pill
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  isOver
                      ? 'Budget reached'
                      : '${formatPeso(remaining)} remaining',
                  style: const TextStyle(fontSize: 14, color: Colors.white),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(statusIcon, size: 16, color: statusColor),
                    const SizedBox(width: 4),
                    Text(
                      statusText,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isOver ? AppColors.error : AppColors.textMain,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          const Divider(color: Colors.white24, height: 1),

          // Manage monthly budget link
          InkWell(
            onTap: onManageBudget,
            child: const SizedBox(
              height: 48,
              child: Row(
                children: [
                  Text(
                    'Manage monthly budget',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(width: 4),
                  Icon(Icons.arrow_forward, size: 16, color: Colors.white),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}