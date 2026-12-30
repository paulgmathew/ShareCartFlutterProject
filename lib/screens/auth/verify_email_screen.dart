import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../services/api_client.dart';
import '../../theme/sharecart_theme.dart';

class VerifyEmailScreen extends StatefulWidget {
  final String? email;
  final String? token;

  const VerifyEmailScreen({super.key, this.email, this.token});

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  final _emailController = TextEditingController();
  final _codeController = TextEditingController();
  bool _verified = false;

  @override
  void initState() {
    super.initState();
    _emailController.text = widget.email?.trim() ?? '';
    if (widget.token?.trim().isNotEmpty == true) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _verifyToken(widget.token!.trim());
      });
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _verifyToken(String token) async {
    try {
      await context.read<AuthProvider>().verifyEmail(token);
      if (!mounted) return;
      setState(() => _verified = true);
    } on ApiException {
      if (!mounted) return;
      _showError(
        context.read<AuthProvider>().errorMessage ??
            'Could not verify this link. Enter the 6-digit code instead.',
      );
    }
  }

  Future<void> _verifyCode() async {
    final email = _emailController.text.trim();
    final code = _codeController.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      _showError('Enter the email used to create your account.');
      return;
    }
    if (!RegExp(r'^\d{6}$').hasMatch(code)) {
      _showError('Enter the 6-digit verification code.');
      return;
    }

    try {
      await context.read<AuthProvider>().verifyEmailCode(
        email: email,
        code: code,
      );
      if (!mounted) return;
      setState(() => _verified = true);
    } on ApiException {
      if (!mounted) return;
      _showError(
        context.read<AuthProvider>().errorMessage ??
            'Could not verify the code.',
      );
    }
  }

  Future<void> _resendVerification() async {
    final email = _emailController.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      _showError('Enter a valid email address to resend verification.');
      return;
    }

    try {
      await context.read<AuthProvider>().resendVerification(email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.read<AuthProvider>().successMessage ??
                'A new verification email has been sent.',
          ),
          backgroundColor: ShareCartColors.primary,
        ),
      );
    } on ApiException {
      if (!mounted) return;
      _showError(
        context.read<AuthProvider>().errorMessage ??
            'Could not resend verification email.',
      );
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFEAF7F1), ShareCartColors.background],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton.filledTonal(
                        onPressed:
                            auth.isSubmitting
                                ? null
                                : () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.arrow_back),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Container(
                      width: 92,
                      height: 92,
                      decoration: BoxDecoration(
                        color:
                            _verified
                                ? ShareCartColors.primary
                                : ShareCartColors.mint,
                        borderRadius: BorderRadius.circular(28),
                      ),
                      child: Icon(
                        _verified
                            ? Icons.check_rounded
                            : Icons.mark_email_read_outlined,
                        size: 50,
                        color:
                            _verified ? Colors.white : ShareCartColors.primary,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      _verified ? 'Email verified!' : 'Check your inbox',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _verified
                          ? 'Your account is ready. Continue to login and start sharing lists.'
                          : 'Tap the verification button in the email, or enter the 6-digit code below.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: ShareCartColors.muted,
                      ),
                    ),
                    const SizedBox(height: 28),
                    if (_verified)
                      FilledButton.icon(
                        onPressed:
                            () => Navigator.of(
                              context,
                            ).popUntil((route) => route.isFirst),
                        icon: const Icon(Icons.login),
                        label: const Text('Continue to Login'),
                      )
                    else ...[
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        decoration: const InputDecoration(
                          labelText: 'Email address',
                          prefixIcon: Icon(Icons.mail_outline),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _codeController,
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        maxLength: 6,
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 10,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        onChanged: (value) {
                          if (value.length == 6 && !auth.isSubmitting) {
                            _verifyCode();
                          }
                        },
                        decoration: const InputDecoration(
                          labelText: '6-digit code',
                          counterText: '',
                          hintText: '000000',
                        ),
                      ),
                      const SizedBox(height: 18),
                      FilledButton(
                        onPressed: auth.isSubmitting ? null : _verifyCode,
                        child:
                            auth.isSubmitting
                                ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                                : const Text('Verify Email'),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed:
                            auth.isSubmitting ? null : _resendVerification,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Resend verification email'),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Codes expire after 10 minutes.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall,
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
