import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../theme/app_theme.dart';

class ForgotPasswordDialog extends StatefulWidget {
  const ForgotPasswordDialog({super.key});

  @override
  State<ForgotPasswordDialog> createState() => _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends State<ForgotPasswordDialog> {
  int _currentStep = 1; // 1: Verify PIN, 2: Set New Password

  final _pinController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  final _pinFocusNode = FocusNode();
  final _newPasswordFocusNode = FocusNode();
  final _confirmPasswordFocusNode = FocusNode();

  bool _obscurePin = true;
  bool _obscureNewPassword = true;
  bool _obscureConfirmPassword = true;

  String? _validationError;
  bool _isProcessing = false;

  @override
  void dispose() {
    _pinController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    _pinFocusNode.dispose();
    _newPasswordFocusNode.dispose();
    _confirmPasswordFocusNode.dispose();
    super.dispose();
  }

  void _handleVerifyPin() async {
    final pin = _pinController.text.trim();
    if (pin.isEmpty) {
      setState(() {
        _validationError = 'Incorrect recovery PIN';
      });
      return;
    }

    setState(() {
      _isProcessing = true;
      _validationError = null;
    });

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final isValid = await authProvider.verifyRecoveryPin(pin);

    if (!mounted) return;

    if (isValid) {
      setState(() {
        _isProcessing = false;
        _validationError = null;
        _currentStep = 2;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          FocusScope.of(context).requestFocus(_newPasswordFocusNode);
        }
      });
    } else {
      setState(() {
        _isProcessing = false;
        _validationError = 'Incorrect recovery PIN';
      });
    }
  }

  void _handleResetPassword() async {
    final newPassword = _newPasswordController.text;
    final confirmPassword = _confirmPasswordController.text;

    if (newPassword.length < 8) {
      setState(() {
        _validationError = 'Password must contain at least 8 characters';
      });
      return;
    }

    if (newPassword != confirmPassword) {
      setState(() {
        _validationError = 'Passwords do not match';
      });
      return;
    }

    setState(() {
      _isProcessing = true;
      _validationError = null;
    });

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final success = await authProvider.resetPasswordWithPin(
      pin: _pinController.text.trim(),
      newPassword: newPassword,
    );

    if (!mounted) return;

    if (success) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _isProcessing = false;
        _validationError = authProvider.errorMessage ?? 'Password reset failed';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.cardWhite,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border, width: 1),
      ),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 480),
        padding: const EdgeInsets.all(28.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.lock_reset, color: AppColors.primaryBright, size: 26),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Offline Password Recovery',
                        style: GoogleFonts.poppins(
                          color: AppColors.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        _currentStep == 1
                            ? 'Step 1 of 2: Verify Recovery PIN'
                            : 'Step 2 of 2: Set New Password',
                        style: GoogleFonts.inter(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: AppColors.textSecondary, size: 20),
                  onPressed: () => Navigator.of(context).pop(false),
                ),
              ],
            ),
            const SizedBox(height: 16),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.canvas,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(Icons.security, size: 16, color: AppColors.primaryBright),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '100% Offline Recovery. Requires Administrator PIN.',
                      style: GoogleFonts.inter(color: AppColors.textSecondary, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            if (_validationError != null) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.errorSoft,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.errorBorder, width: 1),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline, color: AppColors.error, size: 18),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _validationError!,
                        style: GoogleFonts.inter(
                          color: AppColors.error,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            if (_currentStep == 1) _buildStep1VerifyPin() else _buildStep2SetPassword(),
          ],
        ),
      ),
    );
  }

  Widget _buildStep1VerifyPin() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Administrator Recovery PIN',
          style: GoogleFonts.inter(
            color: AppColors.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          key: const Key('recovery_pin_field'),
          controller: _pinController,
          focusNode: _pinFocusNode,
          obscureText: _obscurePin,
          autofocus: true,
          style: GoogleFonts.inter(color: AppColors.textPrimary, fontSize: 14),
          onSubmitted: (_) => _handleVerifyPin(),
          decoration: AppTheme.inputDecoration(
            hint: 'Enter recovery PIN (Default: 1234)',
            prefixIcon: const Icon(Icons.pin, color: AppColors.textSecondary),
            suffixIcon: IconButton(
              icon: Icon(
                _obscurePin ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                color: AppColors.textSecondary,
              ),
              onPressed: () {
                setState(() {
                  _obscurePin = !_obscurePin;
                });
              },
            ),
          ),
        ),
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            const SizedBox(width: 12),
            ElevatedButton(
              key: const Key('verify_pin_button'),
              onPressed: _isProcessing ? null : _handleVerifyPin,
              style: AppTheme.accentButtonStyle(padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12)),
              child: _isProcessing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Verify PIN'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStep2SetPassword() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'New Password',
          style: GoogleFonts.inter(
            color: AppColors.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          key: const Key('new_password_field'),
          controller: _newPasswordController,
          focusNode: _newPasswordFocusNode,
          obscureText: _obscureNewPassword,
          autofocus: true,
          style: GoogleFonts.inter(color: AppColors.textPrimary, fontSize: 14),
          onSubmitted: (_) {
            FocusScope.of(context).requestFocus(_confirmPasswordFocusNode);
          },
          decoration: AppTheme.inputDecoration(
            hint: 'Enter new password (min. 8 characters)',
            prefixIcon: const Icon(Icons.lock_outline, color: AppColors.textSecondary),
            suffixIcon: IconButton(
              icon: Icon(
                _obscureNewPassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                color: AppColors.textSecondary,
              ),
              onPressed: () {
                setState(() {
                  _obscureNewPassword = !_obscureNewPassword;
                });
              },
            ),
          ),
        ),
        const SizedBox(height: 16),

        Text(
          'Confirm Password',
          style: GoogleFonts.inter(
            color: AppColors.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          key: const Key('confirm_password_field'),
          controller: _confirmPasswordController,
          focusNode: _confirmPasswordFocusNode,
          obscureText: _obscureConfirmPassword,
          style: GoogleFonts.inter(color: AppColors.textPrimary, fontSize: 14),
          onSubmitted: (_) => _handleResetPassword(),
          decoration: AppTheme.inputDecoration(
            hint: 'Re-enter new password',
            prefixIcon: const Icon(Icons.lock_reset, color: AppColors.textSecondary),
            suffixIcon: IconButton(
              icon: Icon(
                _obscureConfirmPassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                color: AppColors.textSecondary,
              ),
              onPressed: () {
                setState(() {
                  _obscureConfirmPassword = !_obscureConfirmPassword;
                });
              },
            ),
          ),
        ),
        const SizedBox(height: 24),

        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            TextButton(
              onPressed: () {
                setState(() {
                  _currentStep = 1;
                  _validationError = null;
                });
              },
              child: const Text('Back'),
            ),
            const SizedBox(width: 12),
            ElevatedButton(
              key: const Key('reset_password_button'),
              onPressed: _isProcessing ? null : _handleResetPassword,
              style: AppTheme.successButtonStyle(padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12)),
              child: _isProcessing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Reset Password'),
            ),
          ],
        ),
      ],
    );
  }
}
