import 'package:flutter/material.dart';
import '../core/palette.dart';
import '../models/fixly_user.dart';
import '../services/auth_service.dart';
import '../features/auth/auth_screen.dart';
import '../features/citizen/citizen_shell.dart';
import '../features/employee/employee_shell.dart';
import '../features/auth/splash_screen.dart';

class FixlyApp extends StatefulWidget {
  const FixlyApp({super.key});
  @override
  State<FixlyApp> createState() => _FixlyAppState();
}

class _FixlyAppState extends State<FixlyApp> {
  FixlyUser? _user;
  bool _showSplash = true;

  @override
  void initState() {
    super.initState();
    _user = AuthService.instance.currentUser;
  }

  void _authenticated(FixlyUser user) => setState(() { _user = user; _showSplash = false; });
  Future<void> _logout() async {
    await AuthService.instance.signOut();
    if (!mounted) return;
    setState(() => _user = null);
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Fixly',
    debugShowCheckedModeBanner: false,
    theme: fixlyTheme(),
    home: _showSplash
      ? SplashScreen(
          isLoggedIn: _user != null,
          onContinue: () => setState(() => _showSplash = false),
        )
      : _user == null
      ? AuthScreen(onAuthenticated: _authenticated)
      : _user!.role == FixlyRole.citizen
      ? CitizenShell(key: ValueKey(_user!.id), user: _user!, onLogout: _logout)
      : EmployeeShell(key: ValueKey(_user!.id), user: _user!, onLogout: _logout),
  );
}
