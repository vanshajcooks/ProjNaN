import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/app_notifications.dart';
import '../../../../core/widgets/projnan_logo.dart';
import '../controllers/auth_state.dart';

class VerifyEmailScreen extends ConsumerStatefulWidget {
  final String? initialToken;

  const VerifyEmailScreen({super.key, this.initialToken});

  @override
  ConsumerState<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends ConsumerState<VerifyEmailScreen> {
  late final TextEditingController _tokenController;
  String _status = 'idle'; // idle, verifying, success, error
  String _message = 'Paste your email verification token below to confirm your address.';

  @override
  void initState() {
    super.initState();
    _tokenController = TextEditingController(text: widget.initialToken ?? '');
    if (widget.initialToken != null && widget.initialToken!.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _verifyToken(widget.initialToken!);
      });
    }
  }

  @override
  void dispose() {
    _tokenController.dispose();
    super.dispose();
  }

  Future<void> _verifyToken(String rawToken) async {
    final token = rawToken.trim();
    if (token.isEmpty) {
      setState(() {
        _status = 'error';
        _message = 'Verification token is required.';
      });
      return;
    }

    setState(() {
      _status = 'verifying';
      _message = 'Verifying your email address...';
    });

    try {
      final res = await ref.read(authNotifierProvider.notifier).verifyEmail(token);
      if (mounted) {
        final msg = res['message'] as String? ?? 'Email verified successfully!';
        setState(() {
          _status = 'success';
          _message = msg;
        });
        AppToast.showSuccess(context, msg);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _status = 'error';
          _message = e.toString().replaceAll('Exception: ', '');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAuthenticated = ref.watch(authNotifierProvider).isAuthenticated;

    Color accentColor = AppTheme.cobalt;
    IconData statusIcon = LucideIcons.mailCheck;
    if (_status == 'success') {
      accentColor = AppTheme.emerald;
      statusIcon = LucideIcons.check;
    } else if (_status == 'error') {
      accentColor = AppTheme.pink;
      statusIcon = LucideIcons.x;
    }

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: AppTheme.background,
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft, size: 20),
          onPressed: () => context.go(isAuthenticated ? '/dashboard' : '/login'),
        ),
        title: const ProjNanLogo(fontSize: 20),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.border, width: 1.2),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: accentColor.withAlpha(30),
                          shape: BoxShape.circle,
                          border: Border.all(color: accentColor.withAlpha(110)),
                        ),
                        child: _status == 'verifying'
                            ? Padding(
                                padding: const EdgeInsets.all(16),
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation(accentColor),
                                ),
                              )
                            : Icon(statusIcon, size: 26, color: accentColor),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      _status == 'success'
                          ? 'Email Verified'
                          : _status == 'error'
                              ? 'Verification Failed'
                              : _status == 'verifying'
                                  ? 'Verifying...'
                                  : 'Verify Email',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _message,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.textSecondary,
                        height: 1.4,
                      ),
                    ),
                    if (_status != 'success') ...[
                      const SizedBox(height: 20),
                      TextField(
                        controller: _tokenController,
                        style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                        decoration: const InputDecoration(
                          labelText: 'Verification Token',
                          hintText: 'Paste 64-character token',
                          prefixIcon: Icon(LucideIcons.shieldCheck, size: 18),
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 46,
                        child: ElevatedButton(
                          onPressed: _status == 'verifying'
                              ? null
                              : () => _verifyToken(_tokenController.text),
                          child: const Text('Verify Email'),
                        ),
                      ),
                    ] else ...[
                      const SizedBox(height: 22),
                      SizedBox(
                        height: 46,
                        child: ElevatedButton(
                          onPressed: () => context.go(isAuthenticated ? '/dashboard' : '/login'),
                          child: Text(isAuthenticated ? 'Go to Dashboard' : 'Go to Sign In'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
