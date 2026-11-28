import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';

/// SpendWise logo: green square with a wallet icon + "SpendWise."
class AppLogo extends StatelessWidget {
  const AppLogo({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.account_balance_wallet,
              color: Colors.white, size: 20),
        ),
        const SizedBox(width: AppSpacing.xs),
        const Text.rich(
          TextSpan(
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            children: [
              TextSpan(text: 'Spend', style: TextStyle(color: AppColors.textMain)),
              TextSpan(text: 'Wise.', style: TextStyle(color: AppColors.primary)),
            ],
          ),
        ),
      ],
    );
  }
}