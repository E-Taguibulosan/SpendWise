import 'package:material_ui/material_ui.dart';
import 'package:spendwise_backend/spendwise_backend.dart' show BackendException;
import '../data/expense_store.dart';
import '../data/session.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import '../widgets/app_header.dart';
import 'about_screen.dart';
import 'auth_screen.dart';
import 'budget_screen.dart';

/// Two-letter initials for the avatar: "lester" -> "LE", "Alex Santos" -> "AS".
String _initials(String name) {
  final parts =
      name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) {
    final word = parts[0];
    return (word.length >= 2 ? word.substring(0, 2) : word).toUpperCase();
  }
  return (parts[0][0] + parts[1][0]).toUpperCase();
}

/// Settings tab: profile card, budget, currency, clear data, about, log out.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Future<void> _openBudget() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const BudgetScreen()),
    );
    if (mounted) setState(() {}); // show the new budget
  }

  Future<void> _openAbout() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AboutScreen()),
    );
  }

  Future<void> _showCurrency() async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Currency'),
        content: const ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.payments_outlined),
          title: Text('Philippine Peso (₱)'),
          subtitle: Text('PHP'),
          trailing: Icon(Icons.check_circle, color: AppColors.primary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _clearData() async {
    final errorColor = Theme.of(context).colorScheme.error;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(Icons.warning_amber_rounded, color: errorColor, size: 40),
        title: const Text('Clear all expense records?'),
        content: const Text(
          'All your expenses will be deleted. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: errorColor,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clear records'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await ExpenseStore.instance.deleteAll();
    } on BackendException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
      return;
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not clear expenses. Try again.')),
      );
      return;
    }

    if (!mounted) return;
    setState(() {}); // refresh this screen
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Row(
          children: [
            Icon(Icons.check_circle, color: Colors.white),
            SizedBox(width: 8),
            Text('All expenses cleared'),
          ],
        ),
      ),
    );
  }

  Future<void> _logOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.logout, size: 40),
        title: const Text('Log out?'),
        content: const Text('You can log back in any time.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    currentUser = null;
    await ExpenseStore.instance.switchUser(0);
    if (!mounted) return;
    // Navigation: confirmed. Clears the whole back stack so Back cannot
    // return to the app after logging out.
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const AuthScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final errorColor = Theme.of(context).colorScheme.error;
    final name = currentUser?.name ?? 'Guest';
    final email = currentUser?.email ?? '';

    return SafeArea(
      child: Column(
        children: [
          const AppHeader(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const PageHeading('Settings'),
                const SizedBox(height: 16),

                // Profile card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 30,
                          backgroundColor: AppColors.lightGreen,
                          child: Text(
                            _initials(name),
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textMain,
                                ),
                              ),
                              if (email.isNotEmpty)
                                Text(
                                  email,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const Icon(Icons.verified_user_outlined,
                            color: AppColors.primary),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Settings rows
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      children: [
                        _SettingsRow(
                          icon: Icons.savings_outlined,
                          label: 'Monthly budget',
                          value: ExpenseStore.instance.monthlyBudget == null
                              ? 'Not set'
                              : formatPeso(ExpenseStore.instance.monthlyBudget!),
                          onTap: _openBudget,
                        ),
                        const _RowDivider(),
                        _SettingsRow(
                          icon: Icons.payments_outlined,
                          label: 'Currency',
                          value: 'PHP',
                          onTap: _showCurrency,
                        ),
                        const _RowDivider(),
                        _SettingsRow(
                          icon: Icons.delete_sweep_outlined,
                          label: 'Clear all expense records',
                          color: errorColor,
                          onTap: _clearData,
                        ),
                        const _RowDivider(),
                        _SettingsRow(
                          icon: Icons.info_outline,
                          label: 'About app and credits',
                          onTap: _openAbout,
                        ),
                        const _RowDivider(),
                        _SettingsRow(
                          icon: Icons.logout,
                          label: 'Log out',
                          showChevron: true,
                          onTap: _logOut,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                const Center(
                  child: Text(
                    'SpendWise v1.0',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RowDivider extends StatelessWidget {
  const _RowDivider();

  @override
  Widget build(BuildContext context) =>
      const Divider(height: 1, indent: 16, endIndent: 16);
}

/// One row: icon, label, optional value on the right, optional chevron.
class _SettingsRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? value;
  final Color? color; // use for the red "danger" row
  final bool showChevron;
  final VoidCallback onTap;

  const _SettingsRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.value,
    this.color,
    this.showChevron = true,
  });

  @override
  Widget build(BuildContext context) {
    final main = color ?? AppColors.textMain;

    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Icon(icon, color: main),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(fontSize: 16, color: main),
                ),
              ),
              if (value != null) ...[
                Text(
                  value!,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(width: 8),
              ],
              if (showChevron) Icon(Icons.chevron_right, color: main),
            ],
          ),
        ),
      ),
    );
  }
}