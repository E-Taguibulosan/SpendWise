import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';
import '../widgets/app_logo.dart';

const List<({String name, String role})> teamMembers = [
  (name: 'Christian James C. Camban', role: 'Project Leader and Documentation'),
  (name: 'John Lester C. Doma', role: 'UI/UX Designer'),
  (name: 'Efren V. Taguibulosan', role: 'Frontend Developer'),
  (name: 'Woddie Sarmiento', role: 'Navigation Developer'),
  (name: 'Bernard Angelo Baclig', role: 'Backend Developer'),
  (name: 'Charlston Casanova', role: 'Functionality and Testing'),
];

/// About the app and credits (required screen).
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('About SpendWise')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Center(child: AppLogo()),
            const SizedBox(height: 8),
            const Center(
              child: Text(
                'Version 1.0.0',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
            ),
            const SizedBox(height: 24),

            Text('What is SpendWise?',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            const Text(
              'SpendWise is a personal expense tracker for students. It helps '
              'you record what you spend, see where your money goes, and stay '
              'within a monthly budget, one little moment at a time.',
              style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 24),

            Text('Our team', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: [
                  for (var i = 0; i < teamMembers.length; i++) ...[
                    ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: AppColors.lightGreen,
                        child: Icon(Icons.person, color: AppColors.primary),
                      ),
                      title: Text(teamMembers[i].name),
                      subtitle: Text(teamMembers[i].role),
                    ),
                    if (i != teamMembers.length - 1) const Divider(height: 1),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
