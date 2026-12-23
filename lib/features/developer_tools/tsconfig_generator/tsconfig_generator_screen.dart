import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class TsconfigOptions {
  const TsconfigOptions({
    this.target = 'ES2020',
    this.module = 'ESNext',
    this.moduleResolution = 'bundler',
    this.jsx = 'react-jsx',
    this.outDir = 'dist',
    this.rootDir = 'src',
    this.include = 'src',
    this.exclude = 'node_modules\ndist',
    this.strict = true,
    this.declaration = false,
    this.sourceMap = true,
    this.esModuleInterop = true,
    this.skipLibCheck = true,
    this.resolveJsonModule = true,
  });

  final String target;
  final String module;
  final String moduleResolution;
  final String jsx;
  final String outDir;
  final String rootDir;
  final String include;
  final String exclude;
  final bool strict;
  final bool declaration;
  final bool sourceMap;
  final bool esModuleInterop;
  final bool skipLibCheck;
  final bool resolveJsonModule;
}

const _tsTargets = <String, String>{
  'es3': 'ES3',
  'es5': 'ES5',
  'es6': 'ES6',
  'es2015': 'ES2015',
  'es2016': 'ES2016',
  'es2017': 'ES2017',
  'es2018': 'ES2018',
  'es2019': 'ES2019',
  'es2020': 'ES2020',
  'es2021': 'ES2021',
  'es2022': 'ES2022',
  'es2023': 'ES2023',
  'es2024': 'ES2024',
  'esnext': 'ESNext',
};

const _tsModules = <String, String>{
  'commonjs': 'CommonJS',
  'es6': 'ES6',
  'es2015': 'ES2015',
  'es2020': 'ES2020',
  'es2022': 'ES2022',
  'esnext': 'ESNext',
  'node16': 'Node16',
  'nodenext': 'NodeNext',
  'preserve': 'Preserve',
  'none': 'None',
};

const _tsResolutions = <String, String>{
  'classic': 'classic',
  'node': 'node',
  'node10': 'node10',
  'node16': 'node16',
  'nodenext': 'nodenext',
  'bundler': 'bundler',
};

const _tsJsx = <String, String>{
  'none': 'none',
  'preserve': 'preserve',
  'react': 'react',
  'react-jsx': 'react-jsx',
  'react-jsxdev': 'react-jsxdev',
  'react-native': 'react-native',
};

List<String> _tsconfigList(String input) => input
    .replaceAll(',', '\n')
    .split('\n')
    .map((item) => item.trim())
    .where((item) => item.isNotEmpty)
    .toList();

String _lookupOption(String value, Map<String, String> options, String label) {
  final normalized = value.trim().toLowerCase();
  final match = options[normalized];
  if (match == null) {
    throw FormatException(
      'Invalid $label "$value". Allowed: ${options.values.join(', ')}.',
    );
  }
  return match;
}

/// Builds a pretty-printed TypeScript `tsconfig.json` with validation.
String buildTsconfig(TsconfigOptions options) {
  final compilerOptions = <String, Object>{
    'target': _lookupOption(options.target, _tsTargets, 'target'),
    'module': _lookupOption(options.module, _tsModules, 'module'),
    'moduleResolution': _lookupOption(
      options.moduleResolution,
      _tsResolutions,
      'moduleResolution',
    ),
  };
  final jsx = _lookupOption(options.jsx, _tsJsx, 'jsx');
  if (jsx != 'none') compilerOptions['jsx'] = jsx;
  compilerOptions['strict'] = options.strict;
  compilerOptions['esModuleInterop'] = options.esModuleInterop;
  compilerOptions['skipLibCheck'] = options.skipLibCheck;
  compilerOptions['resolveJsonModule'] = options.resolveJsonModule;
  compilerOptions['sourceMap'] = options.sourceMap;
  compilerOptions['declaration'] = options.declaration;
  final outDir = options.outDir.trim();
  if (outDir.contains('\n') || outDir.contains('\r')) {
    throw const FormatException('Out directory must be a single line.');
  }
  if (outDir.isNotEmpty) compilerOptions['outDir'] = outDir;
  final rootDir = options.rootDir.trim();
  if (rootDir.contains('\n') || rootDir.contains('\r')) {
    throw const FormatException('Root directory must be a single line.');
  }
  if (rootDir.isNotEmpty) compilerOptions['rootDir'] = rootDir;
  final config = <String, Object>{'compilerOptions': compilerOptions};
  final include = _tsconfigList(options.include);
  if (include.isNotEmpty) config['include'] = include;
  final exclude = _tsconfigList(options.exclude);
  if (exclude.isNotEmpty) config['exclude'] = exclude;
  const encoder = JsonEncoder.withIndent('  ');
  return '${encoder.convert(config)}\n';
}

class TsconfigGeneratorScreen extends StatefulWidget {
  const TsconfigGeneratorScreen({super.key});

  @override
  State<TsconfigGeneratorScreen> createState() =>
      _TsconfigGeneratorScreenState();
}

class _TsconfigGeneratorScreenState extends State<TsconfigGeneratorScreen> {
  final _outDirController = TextEditingController(text: 'dist');
  final _rootDirController = TextEditingController(text: 'src');
  final _includeController = TextEditingController(text: 'src');
  final _excludeController = TextEditingController(text: 'node_modules\ndist');
  String _target = 'ES2020';
  String _module = 'ESNext';
  String _moduleResolution = 'bundler';
  String _jsx = 'react-jsx';
  bool _strict = true;
  bool _declaration = false;
  bool _sourceMap = true;
  bool _esModuleInterop = true;
  bool _skipLibCheck = true;
  bool _resolveJsonModule = true;

  @override
  void dispose() {
    _outDirController.dispose();
    _rootDirController.dispose();
    _includeController.dispose();
    _excludeController.dispose();
    super.dispose();
  }

  Widget _switchTile(String title, bool value, ValueChanged<bool> onChanged) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      title: Text(title),
      value: value,
      onChanged: (next) => setState(() => onChanged(next)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    try {
      output = buildTsconfig(
        TsconfigOptions(
          target: _target,
          module: _module,
          moduleResolution: _moduleResolution,
          jsx: _jsx,
          outDir: _outDirController.text,
          rootDir: _rootDirController.text,
          include: _includeController.text,
          exclude: _excludeController.text,
          strict: _strict,
          declaration: _declaration,
          sourceMap: _sourceMap,
          esModuleInterop: _esModuleInterop,
          skipLibCheck: _skipLibCheck,
          resolveJsonModule: _resolveJsonModule,
        ),
      );
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('tsconfig.json Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate a TypeScript tsconfig.json with sensible compiler '
            'options, JSX mode, module resolution, and include/exclude globs.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _target,
                  decoration: const InputDecoration(
                    labelText: 'Target',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: const [
                    DropdownMenuItem(value: 'ES5', child: Text('ES5')),
                    DropdownMenuItem(value: 'ES2015', child: Text('ES2015')),
                    DropdownMenuItem(value: 'ES2020', child: Text('ES2020')),
                    DropdownMenuItem(value: 'ES2022', child: Text('ES2022')),
                    DropdownMenuItem(value: 'ESNext', child: Text('ESNext')),
                  ],
                  onChanged: (value) => setState(() {
                    _target = value ?? 'ES2020';
                  }),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _module,
                  decoration: const InputDecoration(
                    labelText: 'Module',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'CommonJS',
                      child: Text('CommonJS'),
                    ),
                    DropdownMenuItem(value: 'ES2020', child: Text('ES2020')),
                    DropdownMenuItem(value: 'ESNext', child: Text('ESNext')),
                    DropdownMenuItem(
                      value: 'NodeNext',
                      child: Text('NodeNext'),
                    ),
                    DropdownMenuItem(
                      value: 'Preserve',
                      child: Text('Preserve'),
                    ),
                  ],
                  onChanged: (value) => setState(() {
                    _module = value ?? 'ESNext';
                  }),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _moduleResolution,
                  decoration: const InputDecoration(
                    labelText: 'Module resolution',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: const [
                    DropdownMenuItem(value: 'bundler', child: Text('bundler')),
                    DropdownMenuItem(value: 'node', child: Text('node')),
                    DropdownMenuItem(value: 'node16', child: Text('node16')),
                    DropdownMenuItem(
                      value: 'nodenext',
                      child: Text('nodenext'),
                    ),
                    DropdownMenuItem(value: 'classic', child: Text('classic')),
                  ],
                  onChanged: (value) => setState(() {
                    _moduleResolution = value ?? 'bundler';
                  }),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _jsx,
                  decoration: const InputDecoration(
                    labelText: 'JSX',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: const [
                    DropdownMenuItem(value: 'none', child: Text('None')),
                    DropdownMenuItem(value: 'react', child: Text('react')),
                    DropdownMenuItem(
                      value: 'react-jsx',
                      child: Text('react-jsx'),
                    ),
                    DropdownMenuItem(
                      value: 'react-jsxdev',
                      child: Text('react-jsxdev'),
                    ),
                    DropdownMenuItem(
                      value: 'preserve',
                      child: Text('preserve'),
                    ),
                  ],
                  onChanged: (value) => setState(() {
                    _jsx = value ?? 'react-jsx';
                  }),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _outDirController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Out directory',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _rootDirController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Root directory',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _includeController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Include',
              helperText: 'Comma or newline separated globs.',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _excludeController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Exclude',
              helperText: 'Comma or newline separated globs.',
              border: OutlineInputBorder(),
            ),
          ),
          _switchTile('Strict mode', _strict, (value) => _strict = value),
          _switchTile(
            'Declaration files',
            _declaration,
            (value) => _declaration = value,
          ),
          _switchTile('Source maps', _sourceMap, (value) => _sourceMap = value),
          _switchTile(
            'ES module interop',
            _esModuleInterop,
            (value) => _esModuleInterop = value,
          ),
          _switchTile(
            'Skip library check',
            _skipLibCheck,
            (value) => _skipLibCheck = value,
          ),
          _switchTile(
            'Resolve JSON modules',
            _resolveJsonModule,
            (value) => _resolveJsonModule = value,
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
                          'tsconfig.json',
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
                    minLines: 10,
                    maxLines: 26,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
