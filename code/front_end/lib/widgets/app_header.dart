import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';
import 'app_logo.dart';

const Color _headerBorder = Color(0xFFDDE7E3);

/// White top bar shown on every tab screen: logo on the left,
/// profile button on the right, thin line at the bottom.
class AppHeader extends StatelessWidget {
  /// Optional: what happens when the profile button is tapped.
  final VoidCallback? onProfileTap;

  const AppHeader({super.key, this.onProfileTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: _headerBorder)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const AppLogo(),
          Semantics(
            button: true,
            label: 'Profile',
            child: Material(
              color: Colors.white,
              shape: const CircleBorder(
                side: BorderSide(color: _headerBorder),
              ),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onProfileTap,
                child: const SizedBox(
                  width: 44,
                  height: 44,
                  child: Icon(Icons.person_outline, color: AppColors.textMain),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Small grey line + big page title, for example
/// "YOUR PERSONAL MONEY SPACE" above "Reports".
class PageHeading extends StatelessWidget {
  final String title;

  const PageHeading(this.title, {super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'YOUR PERSONAL MONEY SPACE',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.4,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          title,
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w700,
            color: AppColors.textMain,
          ),
        ),
      ],
    );
  }
}