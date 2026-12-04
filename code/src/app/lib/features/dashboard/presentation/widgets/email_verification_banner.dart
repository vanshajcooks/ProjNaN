import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/app_notifications.dart';
import '../../../auth/presentation/controllers/auth_state.dart';

class EmailVerificationBanner extends ConsumerStatefulWidget {
  const EmailVerificationBanner({super.key});

  @override
  ConsumerState<EmailVerificationBanner> createState() => _EmailVerificationBannerState();
}

class _EmailVerificationBannerState extends ConsumerState<EmailVerificationBanner> {
  bool _isLoading = false;
  bool _dismissed = false;
  String? _devVerificationToken;

  Future<void> _handleResend() async {
    setState(() => _isLoading = true);
    try {
      final res = await ref.read(authNotifierProvider.notifier).resendVerification();
      if (mounted) {
        final message = res['message'] as String? ?? 'Verification link sent to your email!';
        final token = res['verificationToken'] as String?;
        setState(() {
          _devVerificationToken = token;
        });
        AppToast.showSuccess(context, message);
      }
    } catch (e) {
      if (mounted) {
        AppToast.showError(context, e.toString().replaceAll('Exception: ', ''));
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_dismissed) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.amber.withAlpha(22),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.amber.withAlpha(80)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Icon(LucideIcons.alertTriangle, size: 22, color: AppTheme.amber),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Verify Your Email',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFFCD34D),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Please verify your email address to unlock all collaboration tools and team invitations.',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.white.withAlpha(200),
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextButton(
                onPressed: _isLoading
                    ? null
                    : () {
                        if (_devVerificationToken != null && _devVerificationToken!.isNotEmpty) {
                          context.push('/verify-email?token=${Uri.encodeComponent(_devVerificationToken!)}');
                        } else {
                          _handleResend();
                        }
                      },
                style: TextButton.styleFrom(
                  backgroundColor: AppTheme.amber.withAlpha(40),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: BorderSide(color: AppTheme.amber.withAlpha(100)),
                  ),
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 14,
                        width: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation(Color(0xFFFCD34D)),
                        ),
                      )
                    : Text(
                        _devVerificationToken != null ? 'Verify Now' : 'Resend Link',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFFCD34D),
                        ),
                      ),
              ),
              const SizedBox(height: 4),
              InkWell(
                onTap: () => setState(() => _dismissed = true),
                child: Padding(
                  padding: const EdgeInsets.all(2.0),
                  child: Text(
                    'Dismiss',
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.white.withAlpha(140),
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
