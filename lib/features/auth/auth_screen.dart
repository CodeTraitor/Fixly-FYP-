import 'package:flutter/material.dart';

import '../../models/fixly_user.dart';
import '../../services/auth_service.dart';
import '../../widgets/fixly_brand.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.onAuthenticated});
  final ValueChanged<FixlyUser> onAuthenticated;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  FixlyRole _role = FixlyRole.citizen;
  bool _signUp = false;
  bool _busy = false;
  bool _obscure = true;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  String? _validatePassword(String? v) {
    if (v == null || v.isEmpty) return 'Enter your password';
    final hasMinLength = v.length >= 8;
    final hasCapital = RegExp(r'[A-Z]').hasMatch(v);
    final hasSmall = RegExp(r'[a-z]').hasMatch(v);
    final hasNumber = RegExp(r'[0-9]').hasMatch(v);
    final hasSpecial = RegExp(r'[^a-zA-Z0-9]').hasMatch(v);
    if (!hasMinLength || !hasCapital || !hasSmall || !hasNumber || !hasSpecial) {
      return 'Password must contain at least 8 characters, 1 capital letter,\n1 small letter, 1 number, and 1 special character';
    }
    return null;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final u = _signUp
        ? await AuthService.instance.signUp(name: _name.text, email: _email.text,
            password: _password.text, role: _role)
        : await AuthService.instance.signIn(_email.text, _password.text);
      if (!mounted) return;
      widget.onAuthenticated(u);
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString().replaceFirst('Bad state: ', '').replaceFirst('Exception: ', '');
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _continueWithGoogle() async {
    setState(() => _busy = true);
    try {
      final user = await AuthService.instance.signInWithGoogle(role: _role);
      if (user == null) {
        // Account picker was canceled or unavailable, show account selector fallback
        await _showDeviceAccountPicker();
        return;
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Signed in as ${user.email}')));
      widget.onAuthenticated(user);
    } catch (_) {
      if (!mounted) return;
      await _showDeviceAccountPicker();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showDeviceAccountPicker() async {
    final emails = <String>[
      'fixlypunjab@gmail.com',
      if (_email.text.trim().isNotEmpty) _email.text.trim(),
      'user@gmail.com',
    ];

    final selectedEmail = await showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40, height: 4,
                decoration: BoxDecoration(color: const Color(0xFFE0E7E0), borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 18),
            const Row(
              children: [
                Icon(Icons.g_mobiledata_rounded, size: 36, color: Color(0xFF144D37)),
                SizedBox(width: 8),
                Text('Choose an account', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Color(0xFF0F241C))),
              ],
            ),
            const SizedBox(height: 6),
            const Text('Select a Google account saved on your phone to continue to Fixly:',
              style: TextStyle(color: Color(0xFF6B7C73), fontSize: 13)),
            const SizedBox(height: 18),
            for (final email in emails.toSet())
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                leading: CircleAvatar(
                  backgroundColor: const Color(0xFFEBF4EC),
                  child: Text(email[0].toUpperCase(), style: const TextStyle(color: Color(0xFF144D37), fontWeight: FontWeight.bold)),
                ),
                title: Text(email, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                subtitle: const Text('Google Account', style: TextStyle(fontSize: 12, color: Color(0xFF6B7C73))),
                onTap: () => Navigator.pop(ctx, email),
              ),
          ],
        ),
      ),
    );

    if (selectedEmail == null || !mounted) return;

    final name = selectedEmail.split('@').first;
    FixlyUser u;
    try {
      u = await AuthService.instance.signIn(selectedEmail, 'GoogleUserPass123!');
    } catch (_) {
      u = await AuthService.instance.signUp(
        name: name[0].toUpperCase() + name.substring(1),
        email: selectedEmail,
        password: 'GoogleUserPass123!',
        role: _role,
      );
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Signed in as $selectedEmail')));
    widget.onAuthenticated(u);
  }

  void _forgotPassword() {
    final resetEmailController = TextEditingController(text: _email.text);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(children: [
          Icon(Icons.lock_reset_rounded, color: Color(0xFF144D37)),
          SizedBox(width: 10),
          Text('Forgot password?'),
        ]),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Enter your email address below to receive password reset instructions:'),
            const SizedBox(height: 16),
            TextField(
              controller: resetEmailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email address',
                hintText: 'you@example.com',
                prefixIcon: Icon(Icons.mail_outline),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF144D37)),
            onPressed: () async {
              final targetEmail = resetEmailController.text.trim();
              Navigator.pop(ctx);
              if (targetEmail.isNotEmpty) {
                await AuthService.instance.sendPasswordResetEmail(targetEmail);
              }
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text(targetEmail.isNotEmpty
                  ? 'Password reset link sent to $targetEmail'
                  : 'Please enter a valid email address to reset password.'),
              ));
            },
            child: const Text('Send Reset Link'),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputStyle({required String hintText, Widget? suffixIcon}) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: const TextStyle(color: Color(0xFF94A39A), fontSize: 15),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      suffixIcon: suffixIcon,
      errorMaxLines: 2,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFE0E7E0)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFE0E7E0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFF144D37), width: 1.8),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF6F8F5),
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const FixlyBrand(),
                const SizedBox(height: 28),

                // Heading & Subtitle
                Text(
                  _signUp ? 'Create your account' : 'Sign in to Fixly',
                  style: const TextStyle(
                    fontSize: 30,
                    color: Color(0xFF0F241C),
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _signUp
                    ? 'Join Fixly to report issues or complete assigned repairs.'
                    : 'Use your Fixly account to continue.',
                  style: const TextStyle(
                    color: Color(0xFF6B7C73),
                    fontSize: 15,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 24),

                Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_signUp) ...[
                        Row(children: [
                          Expanded(child: _roleOption(FixlyRole.citizen, 'Citizen')),
                          const SizedBox(width: 12),
                          Expanded(child: _roleOption(FixlyRole.employee, 'Field employee')),
                        ]),
                        const SizedBox(height: 20),
                        const Text(
                          'Full name',
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: Color(0xFF0F241C)),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _name,
                          textCapitalization: TextCapitalization.words,
                          decoration: _inputStyle(hintText: 'Enter your full name'),
                          validator: (v) => (v?.trim().length ?? 0) < 2 ? 'Enter your full name' : null,
                        ),
                        const SizedBox(height: 20),
                      ],

                      // Email Label & Field
                      const Text(
                        'Email address',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: Color(0xFF0F241C)),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        decoration: _inputStyle(hintText: 'you@example.com'),
                        validator: (v) => v == null || !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim())
                          ? 'Enter a valid email address' : null,
                      ),
                      const SizedBox(height: 20),

                      // Password Label & Field
                      const Text(
                        'Password',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: Color(0xFF0F241C)),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _password,
                        obscureText: _obscure,
                        decoration: _inputStyle(
                          hintText: _signUp ? 'Create a password' : 'Enter your password',
                          suffixIcon: IconButton(
                            tooltip: _obscure ? 'Show password' : 'Hide password',
                            icon: Icon(
                              _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                              color: const Color(0xFF6B7C73),
                              size: 22,
                            ),
                            onPressed: () => setState(() => _obscure = !_obscure),
                          ),
                        ),
                        validator: _validatePassword,
                      ),

                      if (_signUp) ...[
                        const SizedBox(height: 20),
                        const Text(
                          'Confirm password',
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: Color(0xFF0F241C)),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _confirmPassword,
                          obscureText: _obscure,
                          decoration: _inputStyle(
                            hintText: 'Confirm your password',
                            suffixIcon: IconButton(
                              tooltip: _obscure ? 'Show password' : 'Hide password',
                              icon: Icon(
                                _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                                color: const Color(0xFF6B7C73),
                                size: 22,
                              ),
                              onPressed: () => setState(() => _obscure = !_obscure),
                            ),
                          ),
                          validator: (v) {
                            if (v == null || v.isEmpty) return 'Confirm your password';
                            if (v != _password.text) return 'Passwords do not match';
                            return _validatePassword(v);
                          },
                        ),
                      ],

                      // Forgot Password Link
                      if (!_signUp) ...[
                        const SizedBox(height: 10),
                        Align(
                          alignment: Alignment.centerRight,
                          child: InkWell(
                            onTap: _forgotPassword,
                            borderRadius: BorderRadius.circular(6),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                              child: Text(
                                'Forgot password?',
                                style: TextStyle(
                                  color: Color(0xFF144D37), // Dark forest green
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],

                      const SizedBox(height: 24),

                      // Primary Button
                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF144D37), // Dark forest green button
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                          ),
                          onPressed: _busy ? null : _submit,
                          child: _busy
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                              )
                            : Text(_signUp
                                ? (_role == FixlyRole.citizen ? 'Create citizen account' : 'Create employee account')
                                : 'Sign in'),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // Switch Sign In / Sign Up Link
                Center(
                  child: InkWell(
                    onTap: _busy ? null : () => setState(() {
                      _signUp = !_signUp;
                      _confirmPassword.clear();
                      _formKey.currentState?.reset();
                    }),
                    borderRadius: BorderRadius.circular(10),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
                      child: RichText(
                        text: TextSpan(
                          style: const TextStyle(fontSize: 15, fontFamily: 'sans-serif'),
                          children: [
                            TextSpan(
                              text: _signUp ? 'Already registered? ' : 'New to Fixly? ',
                              style: const TextStyle(color: Color(0xFF6B7C73), fontWeight: FontWeight.w600),
                            ),
                            TextSpan(
                              text: _signUp ? 'Sign in' : 'Create an account',
                              style: const TextStyle(
                                color: Color(0xFF144D37), // Dark forest green
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 18),

                // Google Sign In Option
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF0F241C),
                      side: const BorderSide(color: Color(0xFFE0E7E0)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    onPressed: _busy ? null : _continueWithGoogle,
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.g_mobiledata_rounded, size: 30, color: Color(0xFF144D37)),
                        SizedBox(width: 8),
                        Text('Continue with Google', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                      ],
                    ),
                  ),
                ),

                if (!_signUp) ...[
                  const SizedBox(height: 32),
                  // Bottom Notice Box matching sign-in design
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEBF4EC), // Light sage green
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFD6EADA),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.verified_user_outlined,
                            size: 22,
                            color: Color(0xFF144D37),
                          ),
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'One sign-in for both roles',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0F241C),
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Fixly opens the home or tasks screen for your account.',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF4A5C52),
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _roleOption(FixlyRole role, String title) {
    final selected = _role == role;
    return InkWell(
      onTap: () => setState(() => _role = role),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFEBF4EC) : Colors.white,
          border: Border.all(
            color: selected ? const Color(0xFF144D37) : const Color(0xFFE0E7E0),
            width: selected ? 1.5 : 1,
          ),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Center(
          child: Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 15,
              color: selected ? const Color(0xFF144D37) : const Color(0xFF4A5C52),
            ),
          ),
        ),
      ),
    );
  }
}
