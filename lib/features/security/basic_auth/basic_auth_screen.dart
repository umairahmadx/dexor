import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

/// Builds an HTTP Basic Authorization header value from credentials.
String basicAuthHeader(String username, String password) {
  if (username.isEmpty) {
    throw ArgumentError('Username must not be empty.');
  }
  if (username.contains(':')) {
    throw ArgumentError('Username must not contain a colon.');
  }
  final encoded = base64Encode(utf8.encode('$username:$password'));
  return 'Basic $encoded';
}

class BasicAuthScreen extends StatefulWidget {
  const BasicAuthScreen({super.key});

  @override
  State<BasicAuthScreen> createState() => _BasicAuthScreenState();
}

class _BasicAuthScreenState extends State<BasicAuthScreen> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final username = _usernameController.text;
    final password = _passwordController.text;
    var header = '';
    var error = '';
    if (username.isNotEmpty) {
      try {
        header = basicAuthHeader(username, password);
      } on ArgumentError catch (exception) {
        error = '${exception.message}';
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Basic Auth Header Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Encode a username and password into an HTTP Basic Authorization '
            'header value. Use only over HTTPS connections.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _usernameController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Username',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'Password',
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
                icon: Icon(
                  _obscurePassword ? Icons.visibility : Icons.visibility_off,
                ),
              ),
            ),
          ),
          if (error.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              error,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Authorization header',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: header),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: header,
                    onChanged: (_) {},
                    readOnly: true,
                    minLines: 2,
                    maxLines: 4,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              error.isNotEmpty
                  ? 'Invalid credentials'
                  : header.isEmpty
                  ? 'Enter a username to generate a header'
                  : '${header.length} character header generated',
            ],
          ),
        ],
      ),
    );
  }
}
