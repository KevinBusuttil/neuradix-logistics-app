import 'package:flutter/material.dart';

import '../app/ops_branding.dart';
import '../app/ops_controller.dart';
import '../app/ops_theme.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.controller});

  final OpsController controller;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final baseUrl = TextEditingController(
    text: const String.fromEnvironment(
      'OPS_BACKEND_URL',
      defaultValue: 'http://10.0.2.2:8008',
    ),
  );
  final username = TextEditingController();
  final password = TextEditingController();

  @override
  void dispose() {
    baseUrl.dispose();
    username.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              Color(0xFFE5F0EA),
              OpsColors.canvas,
              Color(0xFFF8EBCB),
            ],
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(28),
                  side: const BorderSide(color: OpsColors.line),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Container(
                        width: 64,
                        height: 64,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: OpsColors.teal,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Icon(
                          Icons.local_shipping_outlined,
                          color: Colors.white,
                          size: 34,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        OpsBranding.displayName,
                        style: Theme.of(context).textTheme.headlineLarge
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Plan with Insight. Pick, check, load, and deliver with ERPNext-backed execution.',
                      ),
                      const SizedBox(height: 28),
                      TextField(
                        key: const Key('backend-url'),
                        controller: baseUrl,
                        keyboardType: TextInputType.url,
                        decoration: const InputDecoration(
                          labelText: 'Backend URL',
                          prefixIcon: Icon(Icons.dns_outlined),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        key: const Key('username'),
                        controller: username,
                        decoration: const InputDecoration(
                          labelText: 'Username',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        key: const Key('password'),
                        controller: password,
                        obscureText: true,
                        onSubmitted: (_) => _login(),
                        decoration: const InputDecoration(
                          labelText: 'Password',
                          prefixIcon: Icon(Icons.lock_outline),
                        ),
                      ),
                      if (widget.controller.error.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: OpsColors.danger.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            widget.controller.error,
                            style: const TextStyle(color: OpsColors.danger),
                          ),
                        ),
                      ],
                      const SizedBox(height: 22),
                      ElevatedButton.icon(
                        key: const Key('sign-in'),
                        onPressed: widget.controller.busy ? null : _login,
                        icon:
                            widget.controller.busy
                                ? const SizedBox.square(
                                  dimension: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                                : const Icon(Icons.arrow_forward),
                        label: const Text('Sign in to operations'),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Android emulator: use 10.0.2.2. Physical devices: use the Mac\'s LAN IP. Desktop: use 127.0.0.1.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF617478),
                        ),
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

  Future<void> _login() => widget.controller.login(
    baseUrl: baseUrl.text,
    username: username.text,
    password: password.text,
  );
}
