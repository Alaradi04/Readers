import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/widgets/page_header.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../models/profile.dart';
import '../../../services/auth_service.dart';
import '../../home/presentation/home_shell.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final username = TextEditingController();
  final identifier = TextEditingController();
  bool showPassword = false;
  final password = TextEditingController();
  bool isRegistering = false;
  bool loading = false;
  bool openingHome = false;
  String? error;
  StreamSubscription<AuthState>? authSubscription;

  @override
  void initState() {
    super.initState();
    if (!AuthService.instance.isDemoMode) {
      authSubscription = Supabase.instance.client.auth.onAuthStateChange.listen(
        (state) {
          if (state.event == AuthChangeEvent.signedIn ||
              state.event == AuthChangeEvent.initialSession) {
            _restoreSignedInUser();
          }
        },
        onError: (Object exception) {
          if (mounted) setState(() => error = _friendlyError(exception));
        },
      );
    }
  }

  @override
  void dispose() {
    authSubscription?.cancel();
    username.dispose();
    identifier.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (identifier.text.trim().isEmpty || password.text.length < 6) {
      setState(
        () => error =
            'Enter a username or email and a password with at least 6 characters.',
      );
      return;
    }
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final Profile profile = isRegistering
          ? await AuthService.instance.signUp(
              username.text.trim().isEmpty
                  ? 'New Reader'
                  : username.text.trim(),
              identifier.text.trim(),
              password.text,
            )
          : await AuthService.instance.signIn(
              identifier.text.trim(),
              password.text,
            );
      if (mounted) {
        _openHome(profile);
      }
    } catch (exception) {
      if (mounted) setState(() => error = _friendlyError(exception));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> signInWithGoogle() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      await AuthService.instance.signInWithGoogle();
    } catch (exception) {
      if (mounted) setState(() => error = _friendlyError(exception));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _restoreSignedInUser() async {
    if (openingHome) return;
    try {
      final profile = await AuthService.instance.getCurrentProfile();
      if (profile != null && mounted) _openHome(profile);
    } catch (exception) {
      if (mounted) setState(() => error = _friendlyError(exception));
    }
  }

  void _openHome(Profile profile) {
    if (openingHome || !mounted) return;
    openingHome = true;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => HomeShell(profile: profile)),
      (_) => false,
    );
  }

  String _friendlyError(Object exception) {
    final message = exception.toString();
    if (message.contains('email_send_rate_limit') ||
        message.contains('email rate limit exceeded')) {
      return 'Supabase email limit reached. Disable email confirmation while testing, or wait before trying again.';
    }
    return message.replaceFirst('Exception: ', '');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PageHeader(
                  isRegistering ? 'Join Iqra' : 'Welcome back',
                  isRegistering
                      ? 'Create your library and keep your notes close.'
                      : 'Sign in to pick up where you left off.',
                  Icons.auto_stories_rounded,
                ),
                const SizedBox(height: 24),
                if (isRegistering) ...[
                  TextField(
                    controller: username,
                    decoration: const InputDecoration(
                      labelText: 'Username',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                TextField(
                  controller: identifier,
                  keyboardType: isRegistering
                      ? TextInputType.emailAddress
                      : TextInputType.text,
                  decoration: InputDecoration(
                    labelText: isRegistering
                        ? 'Email address'
                        : 'Username or email',
                    prefixIcon: Icon(
                      isRegistering ? Icons.mail_outline : Icons.person_outline,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: password,
                  obscureText: !showPassword,
                  decoration: InputDecoration(
                    suffixIcon: IconButton(
                      tooltip: showPassword ? 'Hide password' : 'Show password',
                      onPressed: () =>
                          setState(() => showPassword = !showPassword),
                      icon: Icon(
                        showPassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                    ),
                    labelText: 'Password',
                    prefixIcon: const Icon(Icons.lock_outline),
                  ),
                ),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      error!,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    onPressed: loading ? null : submit,
                    child: loading
                        ? const CircularProgressIndicator()
                        : Text(isRegistering ? 'Create account' : 'Sign in'),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: OutlinedButton.icon(
                    onPressed: loading ? null : signInWithGoogle,
                    icon: Image.asset(
                      'assets/google.png',
                      width: 20,
                      height: 20,
                    ),
                    label: const Text('Continue with Google'),
                  ),
                ),
                const SizedBox(height: 14),
                Center(
                  child: TextButton(
                    onPressed: () => setState(() {
                      isRegistering = !isRegistering;
                      showPassword = false;
                      error = null;
                    }),
                    child: Text(
                      isRegistering
                          ? 'Already have an account? Sign in'
                          : 'New here? Create an account',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
