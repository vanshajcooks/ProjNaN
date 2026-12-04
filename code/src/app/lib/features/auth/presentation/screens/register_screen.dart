import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/projnan_logo.dart';
import '../controllers/auth_state.dart';
import '../widgets/auth_error_banner.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/role_selector.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _githubController = TextEditingController();
  final _classCodeController = TextEditingController();

  String _selectedRole = 'student';
  String _passwordValue = '';

  bool get _hasMinLen => _passwordValue.length >= 8;
  bool get _hasUpperAndLower =>
      RegExp(r'[A-Z]').hasMatch(_passwordValue) && RegExp(r'[a-z]').hasMatch(_passwordValue);
  bool get _hasNumber => RegExp(r'[0-9]').hasMatch(_passwordValue);
  bool get _hasSpecial =>
      RegExp(r'[!@#\$%^&*(),.?":{}|<>\_\-+=\[\]\\\/~`' r"']").hasMatch(_passwordValue);

  @override
  void initState() {
    super.initState();
    _passwordController.addListener(() {
      if (_passwordValue != _passwordController.text) {
        setState(() {
          _passwordValue = _passwordController.text;
        });
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _githubController.dispose();
    _classCodeController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    ref.read(authNotifierProvider.notifier).clearError();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final success = await ref.read(authNotifierProvider.notifier).register(
          name: _nameController.text,
          username: _usernameController.text,
          email: _emailController.text,
          password: _passwordController.text,
          role: _selectedRole,
          githubUsername: _githubController.text.trim().isEmpty ? null : _githubController.text,
          classCode: _selectedRole == 'student' && _classCodeController.text.trim().isNotEmpty
              ? _classCodeController.text
              : null,
        );

    if (success && mounted) {
      context.go('/dashboard');
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: AppTheme.background,
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft, size: 20),
          onPressed: () {
            ref.read(authNotifierProvider.notifier).clearError();
            context.go('/login');
          },
        ),
        title: const ProjNanLogo(fontSize: 20),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.border, width: 1.2),
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Join ProjNaN',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textPrimary,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Turn your commits, tasks, and teamwork into verifiable developer reputation.',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 22),

                      if (authState.hasError)
                        AuthErrorBanner(
                          message: authState.errorMessage!,
                          onDismiss: () => ref.read(authNotifierProvider.notifier).clearError(),
                        ),

                      RoleSelector(
                        selectedRole: _selectedRole,
                        onRoleChanged: (newRole) {
                          setState(() {
                            _selectedRole = newRole;
                          });
                        },
                      ),
                      const SizedBox(height: 18),

                      AuthTextField(
                        controller: _nameController,
                        label: 'Full Name',
                        hint: 'Aryan Thakkar',
                        prefixIcon: LucideIcons.user,
                        validator: Validators.validateName,
                      ),
                      const SizedBox(height: 16),

                      AuthTextField(
                        controller: _usernameController,
                        label: 'Username',
                        hint: 'aryan_dev',
                        prefixIcon: LucideIcons.atSign,
                        validator: Validators.validateUsername,
                      ),
                      const SizedBox(height: 16),

                      AuthTextField(
                        controller: _emailController,
                        label: 'Email Address',
                        hint: 'aryan@example.com',
                        prefixIcon: LucideIcons.mail,
                        keyboardType: TextInputType.emailAddress,
                        validator: Validators.validateEmail,
                      ),
                      const SizedBox(height: 16),

                      AuthTextField(
                        controller: _passwordController,
                        label: 'Password',
                        hint: 'Min. 8 chars, Aa, 1, #',
                        prefixIcon: LucideIcons.lock,
                        isPassword: true,
                        validator: Validators.validatePassword,
                      ),

                      if (_passwordValue.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppTheme.surfaceSubtle,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppTheme.borderSubtle),
                          ),
                          child: Wrap(
                            spacing: 14,
                            runSpacing: 6,
                            children: [
                              _buildComplexityCheck('8+ characters', _hasMinLen),
                              _buildComplexityCheck('Upper & lowercase', _hasUpperAndLower),
                              _buildComplexityCheck('1+ number', _hasNumber),
                              _buildComplexityCheck('1+ special char', _hasSpecial),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),

                      AuthTextField(
                        controller: _githubController,
                        label: 'GitHub Username (Optional — for commit XP)',
                        hint: 'e.g. vanshajcooks',
                        prefixIcon: LucideIcons.gitBranch,
                        textInputAction: _selectedRole == 'student'
                            ? TextInputAction.next
                            : TextInputAction.done,
                        onFieldSubmitted: _selectedRole == 'student' ? null : (_) => _handleRegister(),
                      ),

                      if (_selectedRole == 'student') ...[
                        const SizedBox(height: 16),
                        AuthTextField(
                          controller: _classCodeController,
                          label: 'Class Join Code (Optional)',
                          hint: 'e.g. CS401A',
                          prefixIcon: LucideIcons.key,
                          textInputAction: TextInputAction.done,
                          validator: Validators.validateClassCode,
                          onFieldSubmitted: (_) => _handleRegister(),
                        ),
                      ],
                      const SizedBox(height: 24),

                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: ElevatedButton(
                          onPressed: authState.isLoading ? null : _handleRegister,
                          child: authState.isLoading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(AppTheme.textInverse),
                                  ),
                                )
                              : const Text('Create Account'),
                        ),
                      ),
                      const SizedBox(height: 20),

                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const Text(
                            'Already have an account? ',
                            style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                          ),
                          InkWell(
                            onTap: () {
                              ref.read(authNotifierProvider.notifier).clearError();
                              context.go('/login');
                            },
                            child: const Text(
                              'Sign In',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.cobalt,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildComplexityCheck(String label, bool passed) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          passed ? LucideIcons.checkCircle2 : LucideIcons.circle,
          size: 13,
          color: passed ? AppTheme.emerald : AppTheme.textMuted,
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: passed ? AppTheme.emerald : AppTheme.textSecondary,
            fontWeight: passed ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ],
    );
  }
}
