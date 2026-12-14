import 'package:material_ui/material_ui.dart';
import 'package:spendwise_backend/spendwise_backend.dart';
import '../data/expense_store.dart';
import '../data/session.dart';
import '../theme/app_theme.dart';
import '../widgets/app_logo.dart';
import '../widgets/app_text_field.dart';
import 'main_screen.dart';

/// One screen with two tabs: Sign up and Log in (matches the Figma design).
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isSignUp = true; // true = Sign up tab, false = Log in tab
  bool _hidePassword = true;
  bool _loginFailed = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // Switch tabs and clear any old error messages
  void _setMode(bool signUp) {
    if (_isSignUp == signUp) return;
    setState(() {
      _isSignUp = signUp;
      _loginFailed = false;
      _formKey = GlobalKey<FormState>(); // resets the form errors
    });
  }

  // ----- Validators (return an error message, or null if OK) -----
  String? _validateName(String value) {
    if (value.trim().isEmpty) return 'Name is required';
    return null;
  }

  String? _validateEmail(String value) {
    final email = value.trim().toLowerCase();
    final pattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!pattern.hasMatch(email)) return 'Enter a valid email';
    return null;
  }

  String? _validatePassword(String value) {
    if (!_isSignUp) {
      return value.isEmpty ? 'Enter your password' : null;
    }
    if (value.length < 6) return 'Password must be at least 6 characters';
    final hasLetter = RegExp(r'[A-Za-z]').hasMatch(value);
    final hasNumber = RegExp(r'\d').hasMatch(value);
    if (!hasLetter || !hasNumber) {
      return 'Password must have a letter and a number';
    }
    return null;
  }

  Future<void> _submit() async {
    setState(() => _loginFailed = false);
    if (!_formKey.currentState!.validate()) return;

    final email = _emailController.text.trim().toLowerCase();
    final accounts = AccountRepository(SpendWiseDatabase());

    if (_isSignUp) {
      final existing = await accounts.findByEmail(email);
      if (existing != null) {
        if (!mounted) return;
        setState(() => _loginFailed = true);
        return;
      }
      final account = await accounts.create(
        name: _nameController.text,
        email: email,
        password: _passwordController.text,
      );
      currentUser = AppUser(id: account.id, name: account.name, email: account.email);
      await ExpenseStore.instance.switchUser(account.id);
      if (!mounted) return;
      _goToApp('Welcome to SpendWise. Your fresh start begins here!');
    } else {
      final account = await accounts.authenticate(
        email: email,
        password: _passwordController.text,
      );
      if (account == null) {
        if (!mounted) return;
        setState(() => _loginFailed = true);
        return;
      }
      currentUser = AppUser(id: account.id, name: account.name, email: account.email);
      await ExpenseStore.instance.switchUser(account.id);
      if (!mounted) return;
      _goToApp(null);
    }
  }

  void _goToApp(String? welcomeMessage) {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => MainScreen(welcomeMessage: welcomeMessage),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Align(alignment: Alignment.centerLeft, child: AppLogo()),
              const SizedBox(height: AppSpacing.md),

              // ----- Hero card -----
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.lightGreen,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.circle, size: 8, color: AppColors.primary),
                          SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              'A little clarity. A lot more peace of mind.',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text('Small steps.\nSmarter spending.',
                        style: textTheme.headlineMedium),
                    Text(
                      'A better tomorrow.',
                      style: textTheme.headlineMedium
                          ?.copyWith(color: AppColors.primary),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Make room for what matters. Build better money habits, one peso at a time.',
                      style: textTheme.bodyMedium,
                    ),
                    // TODO: add the designer's illustration here:
                    // Image.asset('assets/imgs/welcome.png', height: 160)
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // ----- Heading -----
              const Text(
                'YOUR MONEY, MADE SIMPLE',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.4,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _isSignUp ? 'A fresh start for your finances.' : 'Welcome back.',
                style: textTheme.headlineMedium,
              ),
              const SizedBox(height: 4),
              Text('Track every peso. Stay on budget.',
                  style: textTheme.bodyMedium),
              const SizedBox(height: AppSpacing.sm),

              // ----- Sign up / Log in tabs -----
              _AuthTabs(isSignUp: _isSignUp, onChanged: _setMode),
              const SizedBox(height: AppSpacing.md),

              // ----- Form -----
              Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Error banner for a failed login (icon + text)
                    if (_loginFailed) ...[
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFBEAEA),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.error),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.error_outline, color: AppColors.error),
                            SizedBox(width: AppSpacing.xs),
                            Expanded(
                              child: Text(
                                'Incorrect email or password',
                                style: TextStyle(color: AppColors.error),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],

                    if (_isSignUp) ...[
                      AppTextField(
                        label: 'Name or username',
                        hint: 'What should we call you?',
                        controller: _nameController,
                        validator: _validateName,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],

                    AppTextField(
                      label: 'Email address',
                      hint: 'you@gmail.com',
                      helper: 'Gmail or any email address you use.',
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      validator: _validateEmail,
                    ),
                    const SizedBox(height: AppSpacing.sm),

                    AppTextField(
                      label: 'Password',
                      hint: 'Enter your password',
                      helper: _isSignUp
                          ? 'At least 6 characters, with a letter and a number'
                          : null,
                      controller: _passwordController,
                      obscureText: _hidePassword,
                      validator: _validatePassword,
                      suffix: IconButton(
                        tooltip:
                            _hidePassword ? 'Show password' : 'Hide password',
                        icon: Icon(_hidePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined),
                        onPressed: () =>
                            setState(() => _hidePassword = !_hidePassword),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    ElevatedButton(
                      onPressed: _submit,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_isSignUp ? 'Create my account' : 'Log in'),
                          const SizedBox(width: 8),
                          const Icon(Icons.arrow_forward, size: 20),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xs),

              // ----- Switch link -----
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _isSignUp ? 'Already have an account?' : 'No account yet?',
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                  TextButton(
                    onPressed: () => _setMode(!_isSignUp),
                    child: Text(_isSignUp ? 'Log in' : 'Sign up'),
                  ),
                ],
              ),

              if (!_isSignUp) ...[
                const SizedBox(height: AppSpacing.xs),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.lock_outline,
                        size: 16, color: AppColors.textSecondary),
                    SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Your financial information stays yours. Always.',
                        style: TextStyle(
                            fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The "Sign up | Log in" switch under the heading.
class _AuthTabs extends StatelessWidget {
  final bool isSignUp;
  final ValueChanged<bool> onChanged;

  const _AuthTabs({required this.isSignUp, required this.onChanged});

  Widget _tab(String label, bool selected, VoidCallback onTap) {
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        child: Material(
          color: selected ? Colors.white : Colors.transparent,
          elevation: selected ? 1 : 0,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: onTap,
            child: SizedBox(
              height: 48,
              child: Center(
                child: Text(
                  label,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: selected
                        ? AppColors.primary
                        : AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFE8EEEC),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          _tab('Sign up', isSignUp, () => onChanged(true)),
          _tab('Log in', !isSignUp, () => onChanged(false)),
        ],
      ),
    );
  }
}