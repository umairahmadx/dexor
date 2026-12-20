import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const _draft07Schema = 'http://json-schema.org/draft-07/schema#';

final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
final _dateTimePattern = RegExp(
  r'^\d{4}-\d{2}-\d{2}[Tt ]\d{2}:\d{2}:\d{2}(\.\d+)?([Zz]|[+-]\d{2}:\d{2})$',
);
final _datePattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');
final _timePattern = RegExp(
  r'^\d{2}:\d{2}:\d{2}(\.\d+)?([Zz]|[+-]\d{2}:\d{2})?$',
);
final _uuidPattern = RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
);
final _ipv4Pattern = RegExp(r'^(?:\d{1,3}\.){3}\d{1,3}$');
final _uriPattern = RegExp(r'^https?://\S+$');

String? _detectStringFormat(String value) {
  if (_emailPattern.hasMatch(value)) return 'email';
  if (_dateTimePattern.hasMatch(value)) return 'date-time';
  if (_datePattern.hasMatch(value)) return 'date';
  if (_timePattern.hasMatch(value)) return 'time';
  if (_uuidPattern.hasMatch(value)) return 'uuid';
  if (_ipv4Pattern.hasMatch(value)) {
    final octets = value.split('.').map(int.tryParse).toList();
    if (octets.every((octet) => octet != null && octet >= 0 && octet <= 255)) {
      return 'ipv4';
    }
  }
  if (_uriPattern.hasMatch(value)) return 'uri';
  return null;
}

Map<String, dynamic> _inferSchema(
  dynamic value, {
  required bool allPropertiesRequired,
  required bool detectFormats,
}) {
  if (value == null) return <String, dynamic>{'type': 'null'};
  if (value is bool) return <String, dynamic>{'type': 'boolean'};
  if (value is int) return <String, dynamic>{'type': 'integer'};
  if (value is num) return <String, dynamic>{'type': 'number'};
  if (value is String) {
    final schema = <String, dynamic>{'type': 'string'};
    if (detectFormats) {
      final format = _detectStringFormat(value);
      if (format != null) schema['format'] = format;
    }
    return schema;
  }
  if (value is List) {
    if (value.isEmpty) {
      return <String, dynamic>{'type': 'array', 'items': <String, dynamic>{}};
    }
    final itemSchemas = value
        .map(
          (item) => _inferSchema(
            item,
            allPropertiesRequired: allPropertiesRequired,
            detectFormats: detectFormats,
          ),
        )
        .toList();
    return <String, dynamic>{
      'type': 'array',
      'items': _mergeSchemas(itemSchemas),
    };
  }
  if (value is Map) {
    final properties = <String, dynamic>{};
    for (final entry in value.entries) {
      properties[entry.key.toString()] = _inferSchema(
        entry.value,
        allPropertiesRequired: allPropertiesRequired,
        detectFormats: detectFormats,
      );
    }
    final schema = <String, dynamic>{
      'type': 'object',
      'properties': properties,
    };
    if (allPropertiesRequired && properties.isNotEmpty) {
      schema['required'] = properties.keys.toList();
    }
    return schema;
  }
  return <String, dynamic>{};
}

String _typeKey(Map<String, dynamic> schema) {
  final type = schema['type'];
  return type is String ? type : '';
}

bool _isTypeOnly(Map<String, dynamic> schema) {
  return schema.keys.every((key) => key == 'type' || key == 'format');
}

Map<String, dynamic> _mergeSchemas(List<Map<String, dynamic>> schemas) {
  if (schemas.isEmpty) return <String, dynamic>{};
  if (schemas.length == 1) return schemas.first;

  final normalized = [...schemas];
  final allNumeric = normalized.every((schema) {
    final type = _typeKey(schema);
    return type == 'integer' || type == 'number';
  });
  if (allNumeric) {
    return <String, dynamic>{
      'type': normalized.any((schema) => _typeKey(schema) == 'number')
          ? 'number'
          : 'integer',
    };
  }

  final firstType = _typeKey(normalized.first);
  final sameType = normalized.every((schema) => _typeKey(schema) == firstType);
  if (sameType && firstType == 'object') {
    final propertyNames = <String>[];
    final propertySchemas = <String, List<Map<String, dynamic>>>{};
    List<String>? requiredIntersection;
    for (final schema in normalized) {
      final properties = schema['properties'];
      if (properties is Map) {
        for (final entry in properties.entries) {
          final name = entry.key.toString();
          if (!propertySchemas.containsKey(name)) {
            propertyNames.add(name);
            propertySchemas[name] = [];
          }
          final propertySchema = entry.value;
          if (propertySchema is Map) {
            propertySchemas[name]!.add(
              Map<String, dynamic>.from(propertySchema),
            );
          }
        }
      }
      final required = schema['required'];
      final keys = required is List
          ? required.map((key) => key.toString()).toSet()
          : <String>{};
      if (requiredIntersection == null) {
        requiredIntersection = keys.toList();
      } else {
        requiredIntersection = requiredIntersection
            .where(keys.contains)
            .toList();
      }
    }
    final mergedProperties = <String, dynamic>{};
    for (final name in propertyNames) {
      mergedProperties[name] = _mergeSchemas(propertySchemas[name]!);
    }
    final schema = <String, dynamic>{
      'type': 'object',
      'properties': mergedProperties,
    };
    if (requiredIntersection != null && requiredIntersection.isNotEmpty) {
      schema['required'] = requiredIntersection;
    }
    return schema;
  }

  if (sameType && firstType == 'array') {
    final items = <Map<String, dynamic>>[];
    for (final schema in normalized) {
      final itemSchema = schema['items'];
      if (itemSchema is Map) {
        items.add(Map<String, dynamic>.from(itemSchema));
      }
    }
    return <String, dynamic>{'type': 'array', 'items': _mergeSchemas(items)};
  }

  if (sameType && firstType.isNotEmpty) {
    final formats = normalized
        .map((schema) => schema['format'])
        .whereType<String>()
        .toSet();
    final schema = <String, dynamic>{'type': firstType};
    if (formats.length == 1) schema['format'] = formats.first;
    return schema;
  }

  if (normalized.every(_isTypeOnly)) {
    final types = <String>[];
    for (final schema in normalized) {
      final type = _typeKey(schema);
      if (type.isNotEmpty && !types.contains(type)) types.add(type);
    }
    if (types.length == 1) return <String, dynamic>{'type': types.first};
    return <String, dynamic>{'type': types};
  }

  final unique = <String, Map<String, dynamic>>{};
  for (final schema in normalized) {
    unique[jsonEncode(schema)] = schema;
  }
  if (unique.length == 1) return unique.values.first;
  return <String, dynamic>{'anyOf': unique.values.toList()};
}

/// Infers a draft-07 JSON Schema from a decoded JSON sample value.
Map<String, dynamic> generateJsonSchema(
  dynamic sample, {
  String? title,
  bool allPropertiesRequired = true,
  bool detectFormats = true,
}) {
  final schema = <String, dynamic>{'\$schema': _draft07Schema};
  final cleanTitle = title?.trim() ?? '';
  if (cleanTitle.isNotEmpty) schema['title'] = cleanTitle;
  schema.addAll(
    _inferSchema(
      sample,
      allPropertiesRequired: allPropertiesRequired,
      detectFormats: detectFormats,
    ),
  );
  return schema;
}

/// Parses JSON text and returns a pretty-printed inferred JSON Schema.
String generateJsonSchemaText(
  String jsonText, {
  String? title,
  bool allPropertiesRequired = true,
  bool detectFormats = true,
}) {
  dynamic decoded;
  try {
    decoded = jsonDecode(jsonText);
  } on FormatException catch (error) {
    throw FormatException('Invalid JSON: ${error.message}');
  }
  final schema = generateJsonSchema(
    decoded,
    title: title,
    allPropertiesRequired: allPropertiesRequired,
    detectFormats: detectFormats,
  );
  return const JsonEncoder.withIndent('  ').convert(schema);
}

class JsonSchemaGeneratorScreen extends StatefulWidget {
  const JsonSchemaGeneratorScreen({super.key});

  @override
  State<JsonSchemaGeneratorScreen> createState() =>
      _JsonSchemaGeneratorScreenState();
}

class _JsonSchemaGeneratorScreenState extends State<JsonSchemaGeneratorScreen> {
  final _titleController = TextEditingController();
  String _input = '';
  String _output = '';
  String _error = '';
  bool _allPropertiesRequired = true;
  bool _detectFormats = true;

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  void _generate() {
    if (_input.trim().isEmpty) {
      setState(() {
        _output = '';
        _error = '';
      });
      return;
    }
    try {
      final schema = generateJsonSchemaText(
        _input,
        title: _titleController.text,
        allPropertiesRequired: _allPropertiesRequired,
        detectFormats: _detectFormats,
      );
      setState(() {
        _output = schema;
        _error = '';
      });
    } catch (error) {
      setState(() {
        _output = '';
        _error = error is FormatException ? error.message : 'Error: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('JSON Schema Generator'),
        actions: [
          if (_output.isNotEmpty)
            CopyButton(text: _output, label: 'Copy schema'),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _titleController,
                  onChanged: (_) => _generate(),
                  decoration: const InputDecoration(
                    labelText: 'Schema title (optional)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    FilterChip(
                      label: const Text('All properties required'),
                      selected: _allPropertiesRequired,
                      onSelected: (value) {
                        setState(() => _allPropertiesRequired = value);
                        _generate();
                      },
                    ),
                    FilterChip(
                      label: const Text('Detect string formats'),
                      selected: _detectFormats,
                      onSelected: (value) {
                        setState(() => _detectFormats = value);
                        _generate();
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: SplitPane(
              left: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'JSON sample',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: ThemedCodeEditor(
                        initialValue: _input,
                        onChanged: (value) {
                          _input = value;
                          _generate();
                        },
                        hint:
                            '{\n  "name": "Ada Lovelace",\n  "email": "ada@example.com",\n  "age": 36\n}',
                        minLines: 6,
                      ),
                    ),
                  ),
                ],
              ),
              right: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Generated JSON Schema',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  if (_error.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _error,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.red,
                          ),
                        ),
                      ),
                    ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: ThemedCodeEditor(
                        initialValue: _output,
                        onChanged: (_) {},
                        readOnly: true,
                        hint: 'Inferred JSON Schema will appear here',
                        minLines: 6,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          ToolStatusBar(
            info: [
              if (_error.isNotEmpty) 'Error',
              if (_output.isNotEmpty) 'Schema ready',
              '${_input.length} chars',
            ],
          ),
        ],
      ),
    );
  }
}
