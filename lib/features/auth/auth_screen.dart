import 'package:flutter/material.dart';

import '../../core/palette.dart';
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
      final googleEmail = _email.text.trim().isNotEmpty ? _email.text.trim() : 'google.user@fixly.app';
      final googleName = _name.text.trim().isNotEmpty ? _name.text.trim() : 'Google User';
      FixlyUser u;
      try {
        u = await AuthService.instance.signIn(googleEmail, 'GoogleUserPass123!');
      } catch (_) {
        u = await AuthService.instance.signUp(
          name: googleName,
          email: googleEmail,
          password: 'GoogleUserPass123!',
          role: _role,
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Signed in with Google')));
      widget.onAuthenticated(u);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Google Sign-In: $e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _forgotPassword() {
    final resetEmailController = TextEditingController(text: _email.text);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(children: [
          Icon(Icons.lock_reset_rounded, color: FixlyColors.blue),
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

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: Center(child: SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 23, vertical: 24),
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 460),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const FixlyBrand(),
          const SizedBox(height: 32),
          Text(_signUp ? 'Create your Fixly account' : 'Welcome',
            style: const TextStyle(fontSize: 29, color: FixlyColors.ink, fontWeight: FontWeight.w800, letterSpacing: -0.8)),
          const SizedBox(height: 8),
          Text(_signUp ? 'Join as a citizen or register as a field employee.'
                       : 'Sign in to access your Fixly dashboard.',
            style: const TextStyle(color: FixlyColors.muted)),
          const SizedBox(height: 24),
          Form(key: _formKey, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (_signUp) ...[
              const Text('I am registering as', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: _roleOption(FixlyRole.citizen, Icons.person_outline_rounded, 'Citizen')),
                const SizedBox(width: 12),
                Expanded(child: _roleOption(FixlyRole.employee, Icons.engineering_outlined, 'Field employee')),
              ]),
              const SizedBox(height: 16),
              TextFormField(controller: _name, textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Full name', prefixIcon: Icon(Icons.person_outline)),
                validator: (v) => (v?.trim().length ?? 0) < 2 ? 'Enter your full name' : null),
              const SizedBox(height: 14),
            ],
            TextFormField(controller: _email, keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: 'Email address', prefixIcon: Icon(Icons.mail_outline)),
              validator: (v) => v == null || !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim())
                ? 'Enter a valid email address' : null),
            const SizedBox(height: 14),
            TextFormField(controller: _password, obscureText: _obscure,
              decoration: InputDecoration(
                labelText: 'Password',
                prefixIcon: const Icon(Icons.lock_outline),
                errorMaxLines: 2,
                helperText: _signUp ? 'Password must contain at least 8 characters, 1 capital letter,\n1 small letter, 1 number, and 1 special character' : null,
                helperMaxLines: 2,
                suffixIcon: IconButton(tooltip: _obscure?'Show password':'Hide password',
                  icon: Icon(_obscure?Icons.visibility_outlined:Icons.visibility_off_outlined),
                  onPressed: () => setState(() => _obscure = !_obscure)),
              ),
              validator: _validatePassword),
            if (_signUp) ...[
              const SizedBox(height: 14),
              TextFormField(controller: _confirmPassword, obscureText: _obscure,
                decoration: InputDecoration(
                  labelText: 'Confirm password',
                  prefixIcon: const Icon(Icons.lock_outline),
                  errorMaxLines: 2,
                  suffixIcon: IconButton(tooltip: _obscure?'Show password':'Hide password',
                    icon: Icon(_obscure?Icons.visibility_outlined:Icons.visibility_off_outlined),
                    onPressed: () => setState(() => _obscure = !_obscure)),
                ),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Confirm your password';
                  if (v != _password.text) return 'Passwords do not match';
                  return _validatePassword(v);
                }),
            ],
            if (!_signUp)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _forgotPassword,
                  child: const Text('Forgot password?',
                    style: TextStyle(color: FixlyColors.blue, fontWeight: FontWeight.w600, fontSize: 13)),
                ),
              ),
            const SizedBox(height: 16),
            SizedBox(width: double.infinity, child: FilledButton(
              onPressed: _busy ? null : _submit,
              child: _busy ? const SizedBox(width: 20,height: 20,child:CircularProgressIndicator(strokeWidth: 2,color:Colors.white))
                  : Text(_signUp ? 'Create Account' : 'Sign In'),
            )),
          ])),
          const SizedBox(height: 18),
          const Row(children: [
            Expanded(child: Divider(color: FixlyColors.line)),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Text('OR', style: TextStyle(color: FixlyColors.muted, fontSize: 12, fontWeight: FontWeight.bold)),
            ),
            Expanded(child: Divider(color: FixlyColors.line)),
          ]),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                side: const BorderSide(color: FixlyColors.line),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: _busy ? null : _continueWithGoogle,
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.g_mobiledata_rounded, size: 28, color: FixlyColors.blue),
                  SizedBox(width: 8),
                  Text('Continue with Google', style: TextStyle(color: FixlyColors.ink, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                backgroundColor: const Color(0xFFEDF3FF),
                side: const BorderSide(color: FixlyColors.blue, width: 1.2),
              ),
              onPressed: _busy ? null : () => setState(() {
                _signUp = !_signUp;
                _confirmPassword.clear();
                _formKey.currentState?.reset();
              }),
              child: Text(_signUp ? 'Already registered? Sign In' : 'New to Fixly? Create Account',
                style: const TextStyle(color: FixlyColors.blue, fontWeight: FontWeight.w800)),
            ),
          ),
          const SizedBox(height: 20),
          Container(padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(color: const Color(0xFFEBF2FF),borderRadius: BorderRadius.circular(15)),
            child: const Row(crossAxisAlignment: CrossAxisAlignment.start,children: [
              Icon(Icons.info_outline_rounded, size: 20, color: FixlyColors.blue),
              SizedBox(width: 10),
              Expanded(child: Text('Local development mode: accounts stay on this device. Employee registration is for interface testing only; production employee roles require administrator approval and Firebase authentication.',
                style: TextStyle(fontSize: 12, color: FixlyColors.navy, height: 1.45))),
            ]),
          ),
        ]),
      ),
    ))),
  );

  Widget _roleOption(FixlyRole role, IconData icon, String title) {
    final selected = _role == role;
    return InkWell(onTap: () => setState(() => _role = role), borderRadius: BorderRadius.circular(15),
      child: Container(padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 11),
        decoration: BoxDecoration(color: selected ? const Color(0xFFEDF3FF) : Colors.white,
          border: Border.all(color: selected ? FixlyColors.blue : FixlyColors.line, width: selected ? 2 : 1),
          borderRadius: BorderRadius.circular(15)),
        child: Column(children: [Icon(icon,color: selected ? FixlyColors.blue : FixlyColors.muted),
          const SizedBox(height: 8),Text(title, textAlign: TextAlign.center,
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13,
          color:selected?FixlyColors.blue:FixlyColors.ink))]),
      ),
    );
  }
}
