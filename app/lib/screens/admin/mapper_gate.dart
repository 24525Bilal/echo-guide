import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import 'admin_home_screen.dart';

class MapperGate extends StatefulWidget {
  const MapperGate({super.key});
  @override
  State<MapperGate> createState() => _MapperGateState();
}

class _MapperGateState extends State<MapperGate> {
  final username = TextEditingController();
  final password = TextEditingController();
  bool register = false, busy = false, signedIn = false, showPassword = false;
  String? error;

  @override
  void dispose() {
    ApiService.signOut();
    username.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (busy) return;
    if (username.text.trim().isEmpty || password.text.isEmpty) {
      setState(() => error = 'Enter your username and password.');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await ApiService.signIn(username.text.trim(), password.text,
          register: register);
      if (!mounted) {
        ApiService.signOut();
        return;
      }
      password.clear();
      signedIn = true;
    } on FormatException catch (e) {
      error = e.message;
    } catch (_) {
      error = 'Could not reach the mapper. Check your server connection.';
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    if (signedIn) return const AdminHomeScreen();
    return PopScope(
        canPop: !busy,
        child: Scaffold(
            appBar: AppBar(title: const Text('Building mapper')),
            body: SafeArea(
                child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Center(
                        child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 460),
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                      register
                                          ? 'Create an account'
                                          : 'Sign in to manage maps',
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineMedium),
                                  const SizedBox(height: 12),
                                  const Text(
                                      'Visitors can browse listed floors without an account. Leaving the mapper signs you out.'),
                                  const SizedBox(height: 24),
                                  TextField(
                                      controller: username,
                                      enabled: !busy,
                                      autocorrect: false,
                                      textInputAction: TextInputAction.next,
                                      decoration: const InputDecoration(
                                          labelText: 'Username')),
                                  const SizedBox(height: 16),
                                  TextField(
                                      controller: password,
                                      enabled: !busy,
                                      autocorrect: false,
                                      enableSuggestions: false,
                                      obscureText: !showPassword,
                                      onSubmitted: (_) => submit(),
                                      decoration: InputDecoration(
                                          labelText: 'Password',
                                          helperText: register
                                              ? 'Use at least 8 characters.'
                                              : null,
                                          suffixIcon: IconButton(
                                              tooltip: showPassword
                                                  ? 'Hide password'
                                                  : 'Show password',
                                              icon: Icon(showPassword
                                                  ? Icons
                                                      .visibility_off_outlined
                                                  : Icons.visibility_outlined),
                                              onPressed: () => setState(() =>
                                                  showPassword =
                                                      !showPassword)))),
                                  if (error != null)
                                    Semantics(
                                        liveRegion: true,
                                        child: Padding(
                                            padding:
                                                const EdgeInsets.only(top: 16),
                                            child: Text(error!,
                                                style: TextStyle(
                                                    color: Theme.of(context)
                                                        .colorScheme
                                                        .error)))),
                                  const SizedBox(height: 24),
                                  FilledButton(
                                      onPressed: busy ? null : submit,
                                      child: Text(busy
                                          ? 'Please wait…'
                                          : register
                                              ? 'Create account'
                                              : 'Sign in')),
                                  TextButton(
                                      onPressed: busy
                                          ? null
                                          : () => setState(() {
                                                register = !register;
                                                error = null;
                                                password.clear();
                                              }),
                                      child: Text(register
                                          ? 'Use an existing account'
                                          : 'Create a mapper account')),
                                ])))))));
  }
}
