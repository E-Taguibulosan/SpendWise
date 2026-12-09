import 'package:material_ui/material_ui.dart';
import 'data/expense_store.dart';
import 'theme/app_theme.dart';
import 'screens/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Open the SQLite database and load the saved expenses and budget
  // before the first screen is drawn.
  try {
    await ExpenseStore.instance.load();
  } catch (error, stack) {
    debugPrint('Could not load saved data: $error\n$stack');
  }
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SpendWise',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const SplashScreen(),
        
    );
  }
}