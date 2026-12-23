import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const connectionUriEngines = <String>['postgresql', 'mysql', 'sqlite'];
const postgresqlSslModes = <String>[
  'disable',
  'allow',
  'prefer',
  'require',
  'verify-ca',
  'verify-full',
];
const mysqlSslModes = <String>[
  'disabled',
  'preferred',
  'required',
  'verify_ca',
  'verify_identity',
];

class DatabaseConnectionOptions {
  const DatabaseConnectionOptions({
    this.engine = 'postgresql',
    this.host = 'localhost',
    this.port = 5432,
    this.username = 'postgres',
    this.password = '',
    this.database = 'app',
    this.sslMode = 'prefer',
  });

  final String engine;
  final String host;
  final int port;
  final String username;
  final String password;
  final String database;
  final String sslMode;
}

/// Builds a ready-to-use PostgreSQL, MySQL, or SQLite connection URI.
String buildDatabaseConnectionUri(DatabaseConnectionOptions options) {
  final engine = options.engine.trim().toLowerCase();
  if (!connectionUriEngines.contains(engine)) {
    throw ArgumentError('Engine must be postgresql, mysql, or sqlite.');
  }
  final database = options.database.trim();
  if (database.isEmpty) {
    throw ArgumentError('Database name or file path is required.');
  }
  if (database.contains('\n') || database.contains('\r')) {
    throw ArgumentError('Database must be a single line.');
  }
  if (engine == 'sqlite') {
    if (database.contains('?') || database.contains('#')) {
      throw ArgumentError('SQLite path cannot contain ? or #.');
    }
    final encodedPath = database.split('/').map(Uri.encodeComponent).join('/');
    return 'sqlite:///$encodedPath';
  }
  final host = options.host.trim();
  if (host.isEmpty) {
    throw ArgumentError('Host is required.');
  }
  if (RegExp(r'\s').hasMatch(host) ||
      host.contains('/') ||
      host.contains('?') ||
      host.contains('#')) {
    throw ArgumentError('Host must be a hostname or IP address.');
  }
  if (options.port < 1 || options.port > 65535) {
    throw ArgumentError('Port must be between 1 and 65535.');
  }
  final username = options.username.trim();
  if (username.isEmpty) {
    throw ArgumentError('Username is required.');
  }
  if (RegExp(r'[\s/?#]').hasMatch(database)) {
    throw ArgumentError('Database name cannot contain spaces, /, ?, or #.');
  }
  final allowedSslModes = engine == 'postgresql'
      ? postgresqlSslModes
      : mysqlSslModes;
  final sslMode = options.sslMode.trim().toLowerCase();
  if (!allowedSslModes.contains(sslMode)) {
    throw ArgumentError(
      'SSL mode for $engine must be one of: ${allowedSslModes.join(', ')}.',
    );
  }
  final encodedUser = Uri.encodeComponent(username);
  final userInfo = options.password.isEmpty
      ? encodedUser
      : '$encodedUser:${Uri.encodeComponent(options.password)}';
  final formattedHost = host.contains(':') && !host.startsWith('[')
      ? '[$host]'
      : host;
  final scheme = engine == 'postgresql' ? 'postgresql' : 'mysql';
  final query = engine == 'postgresql'
      ? 'sslmode=${Uri.encodeComponent(sslMode)}'
      : 'ssl-mode=${Uri.encodeComponent(sslMode.toUpperCase())}';
  return '$scheme://$userInfo@$formattedHost:${options.port}/'
      '${Uri.encodeComponent(database)}?$query';
}

class DatabaseConnectionUriScreen extends StatefulWidget {
  const DatabaseConnectionUriScreen({super.key});

  @override
  State<DatabaseConnectionUriScreen> createState() =>
      _DatabaseConnectionUriScreenState();
}

class _DatabaseConnectionUriScreenState
    extends State<DatabaseConnectionUriScreen> {
  final _hostController = TextEditingController(text: 'localhost');
  final _portController = TextEditingController(text: '5432');
  final _usernameController = TextEditingController(text: 'postgres');
  final _passwordController = TextEditingController();
  final _databaseController = TextEditingController(text: 'app');
  String _engine = 'postgresql';
  String _sslMode = 'prefer';

  @override
  void dispose() {
    _hostController.dispose();
    _portController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _databaseController.dispose();
    super.dispose();
  }

  void _changeEngine(String engine) {
    setState(() {
      if (engine == 'mysql' && _portController.text.trim() == '5432') {
        _portController.text = '3306';
      } else if (engine == 'postgresql' &&
          _portController.text.trim() == '3306') {
        _portController.text = '5432';
      }
      _engine = engine;
      if (engine == 'sqlite') {
        _sslMode = '';
      } else if (engine == 'mysql') {
        if (!mysqlSslModes.contains(_sslMode)) _sslMode = 'preferred';
      } else if (!postgresqlSslModes.contains(_sslMode)) {
        _sslMode = 'prefer';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isSqlite = _engine == 'sqlite';
    final sslModes = _engine == 'postgresql'
        ? postgresqlSslModes
        : mysqlSslModes;
    var output = '';
    var error = '';
    try {
      final portText = _portController.text.trim();
      final port = isSqlite ? 0 : int.tryParse(portText);
      if (!isSqlite && port == null) {
        throw const FormatException('Port must be a whole number.');
      }
      output = buildDatabaseConnectionUri(
        DatabaseConnectionOptions(
          engine: _engine,
          host: _hostController.text,
          port: port ?? 0,
          username: _usernameController.text,
          password: _passwordController.text,
          database: _databaseController.text,
          sslMode: _sslMode,
        ),
      );
    } on FormatException catch (exception) {
      error = exception.message;
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Database Connection URI Builder')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Build a connection URI for PostgreSQL, MySQL, or SQLite with '
            'properly percent-encoded credentials and SSL settings.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _engine,
            decoration: const InputDecoration(
              labelText: 'Engine',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'postgresql', child: Text('PostgreSQL')),
              DropdownMenuItem(value: 'mysql', child: Text('MySQL')),
              DropdownMenuItem(value: 'sqlite', child: Text('SQLite')),
            ],
            onChanged: (value) => _changeEngine(value ?? 'postgresql'),
          ),
          const SizedBox(height: 12),
          if (!isSqlite) ...[
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: TextField(
                    controller: _hostController,
                    onChanged: (_) => setState(() {}),
                    style: const TextStyle(fontFamily: 'monospace'),
                    decoration: const InputDecoration(
                      labelText: 'Host',
                      hintText: 'localhost',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _portController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                    style: const TextStyle(fontFamily: 'monospace'),
                    decoration: const InputDecoration(
                      labelText: 'Port',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _usernameController,
                    onChanged: (_) => setState(() {}),
                    style: const TextStyle(fontFamily: 'monospace'),
                    decoration: const InputDecoration(
                      labelText: 'Username',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _passwordController,
                    onChanged: (_) => setState(() {}),
                    style: const TextStyle(fontFamily: 'monospace'),
                    decoration: const InputDecoration(
                      labelText: 'Password',
                      helperText: 'Optional.',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          TextField(
            controller: _databaseController,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: InputDecoration(
              labelText: isSqlite ? 'Database file' : 'Database',
              hintText: isSqlite ? 'app.db or /data/app.db' : 'app',
              helperText: isSqlite
                  ? 'Relative or absolute SQLite file path.'
                  : 'Database name without spaces or slashes.',
              border: const OutlineInputBorder(),
            ),
          ),
          if (!isSqlite) ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: ValueKey('ssl-$_engine-$_sslMode'),
              initialValue: _sslMode,
              decoration: const InputDecoration(
                labelText: 'SSL mode',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final mode in sslModes)
                  DropdownMenuItem(value: mode, child: Text(mode)),
              ],
              onChanged: (value) =>
                  setState(() => _sslMode = value ?? sslModes.first),
            ),
          ],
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
                          'Connection URI',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: output),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: output,
                    onChanged: (_) {},
                    readOnly: true,
                    minLines: 2,
                    maxLines: 5,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              _engine == 'postgresql'
                  ? 'PostgreSQL'
                  : _engine == 'mysql'
                  ? 'MySQL'
                  : 'SQLite',
              isSqlite ? 'file database' : 'SSL $_sslMode',
              '${output.length} char(s)',
            ],
          ),
        ],
      ),
    );
  }
}
