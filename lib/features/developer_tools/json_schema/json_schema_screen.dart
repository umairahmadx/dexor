import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class SchemaValidationError {
  const SchemaValidationError({required this.path, required this.message});

  final String path;
  final String message;

  @override
  String toString() => '$path: $message';
}

String _childSchemaPath(String parent, String key) {
  if (RegExp(r'^[A-Za-z_$][A-Za-z0-9_$]*$').hasMatch(key)) {
    return '$parent.$key';
  }
  final escaped = key.replaceAll(r'\', r'\\').replaceAll("'", r"\'");
  return "$parent['$escaped']";
}

bool _deepEqual(dynamic a, dynamic b) {
  if (a is num && b is num) return a == b;
  if (a is List && b is List) {
    if (a.length != b.length) return false;
    for (var index = 0; index < a.length; index++) {
      if (!_deepEqual(a[index], b[index])) return false;
    }
    return true;
  }
  if (a is Map && b is Map) {
    if (a.length != b.length) return false;
    for (final key in a.keys) {
      if (!b.containsKey(key) || !_deepEqual(a[key], b[key])) return false;
    }
    return true;
  }
  return a == b;
}

String _jsonTypeName(dynamic value) {
  if (value == null) return 'null';
  if (value is bool) return 'boolean';
  if (value is int) return 'integer';
  if (value is num) return 'number';
  if (value is String) return 'string';
  if (value is List) return 'array';
  if (value is Map) return 'object';
  return value.runtimeType.toString();
}

bool _matchesType(dynamic value, String type) {
  return switch (type) {
    'null' => value == null,
    'boolean' => value is bool,
    'object' => value is Map,
    'array' => value is List,
    'string' => value is String,
    'number' => value is num,
    'integer' =>
      value is int ||
          (value is double &&
              value.isFinite &&
              value == value.truncateToDouble()),
    _ => throw FormatException('Unknown schema type "$type".'),
  };
}

dynamic _resolveRef(dynamic rootSchema, String ref) {
  if (ref == '#' || ref.isEmpty) return rootSchema;
  if (!ref.startsWith('#/')) {
    throw FormatException('Unsupported schema reference "$ref".');
  }
  dynamic current = rootSchema;
  for (final rawPart in ref.substring(2).split('/')) {
    final part = rawPart.replaceAll('~1', '/').replaceAll('~0', '~');
    if (current is Map && current.containsKey(part)) {
      current = current[part];
    } else if (current is List) {
      final index = int.tryParse(part);
      if (index == null || index < 0 || index >= current.length) {
        throw FormatException('Unresolved schema reference "$ref".');
      }
      current = current[index];
    } else {
      throw FormatException('Unresolved schema reference "$ref".');
    }
  }
  return current;
}

void _validateSchema(
  dynamic instance,
  dynamic schema,
  String path,
  dynamic rootSchema,
  List<SchemaValidationError> errors,
  int depth,
) {
  if (depth > 200) {
    throw const FormatException('Schema recursion is too deep.');
  }
  if (schema is bool) {
    if (!schema) {
      errors.add(
        SchemaValidationError(
          path: path,
          message: 'schema does not allow any value.',
        ),
      );
    }
    return;
  }
  if (schema is! Map) {
    throw const FormatException('Schema must be an object or boolean.');
  }
  if (schema.containsKey(r'$ref')) {
    final ref = schema[r'$ref'];
    if (ref is! String) {
      throw const FormatException('Schema "\$ref" must be a string.');
    }
    final target = _resolveRef(rootSchema, ref);
    _validateSchema(instance, target, path, rootSchema, errors, depth + 1);
    return;
  }

  if (schema.containsKey('type')) {
    final typeKeyword = schema['type'];
    final types = <String>[];
    if (typeKeyword is String) {
      types.add(typeKeyword);
    } else if (typeKeyword is List) {
      for (final entry in typeKeyword) {
        if (entry is! String) {
          throw const FormatException('Schema "type" entries must be strings.');
        }
        types.add(entry);
      }
    } else {
      throw const FormatException('Schema "type" must be a string or array.');
    }
    if (!types.any((type) => _matchesType(instance, type))) {
      errors.add(
        SchemaValidationError(
          path: path,
          message:
              'expected type ${types.join(' or ')} but got ${_jsonTypeName(instance)}.',
        ),
      );
    }
  }

  if (schema.containsKey('enum')) {
    final allowed = schema['enum'];
    if (allowed is! List) {
      throw const FormatException('Schema "enum" must be an array.');
    }
    if (!allowed.any((candidate) => _deepEqual(instance, candidate))) {
      errors.add(
        SchemaValidationError(
          path: path,
          message: 'value is not one of the allowed enum values.',
        ),
      );
    }
  }

  if (schema.containsKey('const')) {
    if (!_deepEqual(instance, schema['const'])) {
      errors.add(
        SchemaValidationError(
          path: path,
          message: 'value must equal the schema const value.',
        ),
      );
    }
  }

  if (instance is num) {
    final minimum = schema['minimum'];
    if (minimum is num && instance < minimum) {
      errors.add(
        SchemaValidationError(path: path, message: 'must be >= $minimum.'),
      );
    }
    final maximum = schema['maximum'];
    if (maximum is num && instance > maximum) {
      errors.add(
        SchemaValidationError(path: path, message: 'must be <= $maximum.'),
      );
    }
    final exclusiveMinimum = schema['exclusiveMinimum'];
    if (exclusiveMinimum is num && instance <= exclusiveMinimum) {
      errors.add(
        SchemaValidationError(
          path: path,
          message: 'must be > $exclusiveMinimum.',
        ),
      );
    }
    final exclusiveMaximum = schema['exclusiveMaximum'];
    if (exclusiveMaximum is num && instance >= exclusiveMaximum) {
      errors.add(
        SchemaValidationError(
          path: path,
          message: 'must be < $exclusiveMaximum.',
        ),
      );
    }
    final multipleOf = schema['multipleOf'];
    if (multipleOf is num) {
      if (multipleOf <= 0) {
        throw const FormatException('Schema "multipleOf" must be > 0.');
      }
      final quotient = instance / multipleOf;
      final rounded = quotient.roundToDouble();
      if ((quotient - rounded).abs() > 1e-9) {
        errors.add(
          SchemaValidationError(
            path: path,
            message: 'must be a multiple of $multipleOf.',
          ),
        );
      }
    }
  }

  if (instance is String) {
    final length = instance.runes.length;
    final minLength = schema['minLength'];
    if (minLength is num && length < minLength) {
      errors.add(
        SchemaValidationError(
          path: path,
          message: 'must be at least ${minLength.toInt()} characters long.',
        ),
      );
    }
    final maxLength = schema['maxLength'];
    if (maxLength is num && length > maxLength) {
      errors.add(
        SchemaValidationError(
          path: path,
          message: 'must be at most ${maxLength.toInt()} characters long.',
        ),
      );
    }
    final pattern = schema['pattern'];
    if (pattern != null) {
      if (pattern is! String) {
        throw const FormatException('Schema "pattern" must be a string.');
      }
      final RegExp regex;
      try {
        regex = RegExp(pattern);
      } catch (error) {
        throw FormatException('Invalid schema pattern "$pattern": $error');
      }
      if (!regex.hasMatch(instance)) {
        errors.add(
          SchemaValidationError(
            path: path,
            message: 'must match pattern "$pattern".',
          ),
        );
      }
    }
  }

  if (instance is List) {
    final minItems = schema['minItems'];
    if (minItems is num && instance.length < minItems) {
      errors.add(
        SchemaValidationError(
          path: path,
          message: 'must contain at least ${minItems.toInt()} items.',
        ),
      );
    }
    final maxItems = schema['maxItems'];
    if (maxItems is num && instance.length > maxItems) {
      errors.add(
        SchemaValidationError(
          path: path,
          message: 'must contain at most ${maxItems.toInt()} items.',
        ),
      );
    }
    if (schema['uniqueItems'] == true) {
      for (var i = 0; i < instance.length; i++) {
        for (var j = i + 1; j < instance.length; j++) {
          if (_deepEqual(instance[i], instance[j])) {
            errors.add(
              SchemaValidationError(
                path: path,
                message: 'array items must be unique.',
              ),
            );
            i = instance.length;
            break;
          }
        }
      }
    }
    final items = schema['items'];
    if (items is List) {
      for (var index = 0; index < instance.length; index++) {
        if (index < items.length) {
          _validateSchema(
            instance[index],
            items[index],
            '$path[$index]',
            rootSchema,
            errors,
            depth + 1,
          );
        } else if (schema['additionalItems'] == false) {
          errors.add(
            SchemaValidationError(
              path: '$path[$index]',
              message: 'additional items are not allowed.',
            ),
          );
        } else if (schema.containsKey('additionalItems') &&
            schema['additionalItems'] is! bool) {
          _validateSchema(
            instance[index],
            schema['additionalItems'],
            '$path[$index]',
            rootSchema,
            errors,
            depth + 1,
          );
        }
      }
    } else if (items != null) {
      if (items is! Map && items is! bool) {
        throw const FormatException(
          'Schema "items" must be a schema or array of schemas.',
        );
      }
      for (var index = 0; index < instance.length; index++) {
        _validateSchema(
          instance[index],
          items,
          '$path[$index]',
          rootSchema,
          errors,
          depth + 1,
        );
      }
    }
    final contains = schema['contains'];
    if (contains != null) {
      var matched = false;
      for (final item in instance) {
        final itemErrors = <SchemaValidationError>[];
        _validateSchema(
          item,
          contains,
          path,
          rootSchema,
          itemErrors,
          depth + 1,
        );
        if (itemErrors.isEmpty) {
          matched = true;
          break;
        }
      }
      if (!matched) {
        errors.add(
          SchemaValidationError(
            path: path,
            message: 'must contain at least one item matching "contains".',
          ),
        );
      }
    }
  }

  if (instance is Map) {
    final minProperties = schema['minProperties'];
    if (minProperties is num && instance.length < minProperties) {
      errors.add(
        SchemaValidationError(
          path: path,
          message: 'must have at least ${minProperties.toInt()} properties.',
        ),
      );
    }
    final maxProperties = schema['maxProperties'];
    if (maxProperties is num && instance.length > maxProperties) {
      errors.add(
        SchemaValidationError(
          path: path,
          message: 'must have at most ${maxProperties.toInt()} properties.',
        ),
      );
    }
    final required = schema['required'];
    if (required != null) {
      if (required is! List) {
        throw const FormatException('Schema "required" must be an array.');
      }
      for (final entry in required) {
        if (entry is! String) {
          throw const FormatException(
            'Schema "required" entries must be strings.',
          );
        }
        if (!instance.containsKey(entry)) {
          errors.add(
            SchemaValidationError(
              path: path,
              message: 'missing required property "$entry".',
            ),
          );
        }
      }
    }
    final properties = schema['properties'];
    final coveredKeys = <String>{};
    if (properties != null) {
      if (properties is! Map) {
        throw const FormatException('Schema "properties" must be an object.');
      }
      for (final entry in properties.entries) {
        final key = entry.key.toString();
        coveredKeys.add(key);
        if (instance.containsKey(key)) {
          _validateSchema(
            instance[key],
            entry.value,
            _childSchemaPath(path, key),
            rootSchema,
            errors,
            depth + 1,
          );
        }
      }
    }
    final patternProperties = schema['patternProperties'];
    if (patternProperties != null) {
      if (patternProperties is! Map) {
        throw const FormatException(
          'Schema "patternProperties" must be an object.',
        );
      }
      for (final entry in patternProperties.entries) {
        final pattern = entry.key.toString();
        final RegExp regex;
        try {
          regex = RegExp(pattern);
        } catch (error) {
          throw FormatException(
            'Invalid schema patternProperties pattern "$pattern": $error',
          );
        }
        for (final instanceEntry in instance.entries) {
          final key = instanceEntry.key.toString();
          if (regex.hasMatch(key)) {
            coveredKeys.add(key);
            _validateSchema(
              instanceEntry.value,
              entry.value,
              _childSchemaPath(path, key),
              rootSchema,
              errors,
              depth + 1,
            );
          }
        }
      }
    }
    if (schema.containsKey('additionalProperties')) {
      final additional = schema['additionalProperties'];
      for (final instanceEntry in instance.entries) {
        final key = instanceEntry.key.toString();
        if (coveredKeys.contains(key)) continue;
        final childPath = _childSchemaPath(path, key);
        if (additional == false) {
          errors.add(
            SchemaValidationError(
              path: childPath,
              message: 'additional property is not allowed.',
            ),
          );
        } else if (additional is Map || additional is bool) {
          if (additional is bool && additional) continue;
          _validateSchema(
            instanceEntry.value,
            additional,
            childPath,
            rootSchema,
            errors,
            depth + 1,
          );
        } else {
          throw const FormatException(
            'Schema "additionalProperties" must be a schema or boolean.',
          );
        }
      }
    }
  }

  final allOf = schema['allOf'];
  if (allOf != null) {
    if (allOf is! List) {
      throw const FormatException('Schema "allOf" must be an array.');
    }
    for (final subSchema in allOf) {
      _validateSchema(instance, subSchema, path, rootSchema, errors, depth + 1);
    }
  }

  final anyOf = schema['anyOf'];
  if (anyOf != null) {
    if (anyOf is! List) {
      throw const FormatException('Schema "anyOf" must be an array.');
    }
    var matched = false;
    for (final subSchema in anyOf) {
      final subErrors = <SchemaValidationError>[];
      _validateSchema(
        instance,
        subSchema,
        path,
        rootSchema,
        subErrors,
        depth + 1,
      );
      if (subErrors.isEmpty) {
        matched = true;
        break;
      }
    }
    if (!matched) {
      errors.add(
        SchemaValidationError(
          path: path,
          message: 'value does not match any schema in "anyOf".',
        ),
      );
    }
  }

  final oneOf = schema['oneOf'];
  if (oneOf != null) {
    if (oneOf is! List) {
      throw const FormatException('Schema "oneOf" must be an array.');
    }
    var matches = 0;
    for (final subSchema in oneOf) {
      final subErrors = <SchemaValidationError>[];
      _validateSchema(
        instance,
        subSchema,
        path,
        rootSchema,
        subErrors,
        depth + 1,
      );
      if (subErrors.isEmpty) matches++;
    }
    if (matches != 1) {
      errors.add(
        SchemaValidationError(
          path: path,
          message:
              'value must match exactly one schema in "oneOf" (matched $matches).',
        ),
      );
    }
  }

  final notSchema = schema['not'];
  if (notSchema != null) {
    final subErrors = <SchemaValidationError>[];
    _validateSchema(
      instance,
      notSchema,
      path,
      rootSchema,
      subErrors,
      depth + 1,
    );
    if (subErrors.isEmpty) {
      errors.add(
        SchemaValidationError(
          path: path,
          message: 'value must not match the "not" schema.',
        ),
      );
    }
  }

  if (schema.containsKey('if')) {
    final conditionErrors = <SchemaValidationError>[];
    _validateSchema(
      instance,
      schema['if'],
      path,
      rootSchema,
      conditionErrors,
      depth + 1,
    );
    final branch = conditionErrors.isEmpty ? schema['then'] : schema['else'];
    if (branch != null) {
      _validateSchema(instance, branch, path, rootSchema, errors, depth + 1);
    }
  }
}

/// Validates [instance] against a JSON Schema (draft-07 style subset) and
/// returns all validation errors. An empty list means the instance is valid.
List<SchemaValidationError> validateJsonSchema(
  dynamic instance,
  dynamic schema,
) {
  if (schema is! Map && schema is! bool) {
    throw const FormatException('Schema must be a JSON object or boolean.');
  }
  final errors = <SchemaValidationError>[];
  _validateSchema(instance, schema, r'$', schema, errors, 0);
  return errors;
}

class JsonSchemaScreen extends StatefulWidget {
  const JsonSchemaScreen({super.key});

  @override
  State<JsonSchemaScreen> createState() => _JsonSchemaScreenState();
}

class _JsonSchemaScreenState extends State<JsonSchemaScreen> {
  String _schemaInput = '';
  String _instanceInput = '';
  String _output = '';
  String _error = '';
  int _errorCount = 0;
  bool _valid = false;
  bool _hasResult = false;

  void _validate() {
    if (_schemaInput.trim().isEmpty || _instanceInput.trim().isEmpty) {
      setState(() {
        _output = '';
        _error = '';
        _errorCount = 0;
        _valid = false;
        _hasResult = false;
      });
      return;
    }
    try {
      final schema = jsonDecode(_schemaInput);
      final instance = jsonDecode(_instanceInput);
      final errors = validateJsonSchema(instance, schema);
      final buffer = StringBuffer();
      if (errors.isEmpty) {
        buffer.writeln('VALID');
        buffer.writeln('Instance matches the schema.');
      } else {
        buffer.writeln('INVALID');
        buffer.writeln('${errors.length} validation error(s):');
        buffer.writeln();
        for (final error in errors) {
          buffer.writeln('• ${error.path}: ${error.message}');
        }
      }
      setState(() {
        _output = buffer.toString().trimRight();
        _error = '';
        _errorCount = errors.length;
        _valid = errors.isEmpty;
        _hasResult = true;
      });
    } catch (error) {
      setState(() {
        _output = '';
        _errorCount = 0;
        _valid = false;
        _hasResult = false;
        _error = error is FormatException
            ? 'Error: ${error.message}'
            : 'Invalid JSON: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('JSON Schema Validator'),
        actions: [
          if (_output.isNotEmpty) CopyButton(text: _output, label: 'Copy'),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SplitPane(
              left: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Schema (JSON)',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                      child: ThemedCodeEditor(
                        initialValue: _schemaInput,
                        onChanged: (value) {
                          _schemaInput = value;
                          _validate();
                        },
                        hint:
                            '{"type":"object","required":["name"],'
                            '"properties":{"name":{"type":"string"}}}',
                        minLines: 3,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Instance (JSON)',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                      child: ThemedCodeEditor(
                        initialValue: _instanceInput,
                        onChanged: (value) {
                          _instanceInput = value;
                          _validate();
                        },
                        hint: '{"name":"Ada"}',
                        minLines: 3,
                      ),
                    ),
                  ),
                ],
              ),
              right: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Validation result',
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
                        hint: 'Validation result will appear here',
                        minLines: 4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          ToolStatusBar(
            info: [
              if (!_hasResult && _error.isEmpty)
                'Waiting for schema and instance'
              else if (_error.isNotEmpty)
                'Invalid input'
              else if (_valid)
                'Valid'
              else
                '$_errorCount error${_errorCount == 1 ? '' : 's'}',
              '${_schemaInput.length + _instanceInput.length} chars',
            ],
          ),
        ],
      ),
    );
  }
}
