import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

enum _GqlTokenKind { name, string, number, punct, other, eof }

class _GqlToken {
  const _GqlToken(this.kind, this.value);

  final _GqlTokenKind kind;
  final String value;
}

List<_GqlToken> _tokenizeGraphql(String source) {
  final tokens = <_GqlToken>[];
  var index = 0;
  final length = source.length;
  while (index < length) {
    final char = source[index];
    if (char == '\uFEFF' ||
        char == ' ' ||
        char == '\t' ||
        char == '\r' ||
        char == '\n' ||
        char == ',') {
      index++;
      continue;
    }
    if (char == '#') {
      while (index < length && source[index] != '\n') {
        index++;
      }
      continue;
    }
    if (char == '"') {
      if (source.startsWith('"""', index)) {
        index += 3;
        final start = index;
        var closed = false;
        while (index < length) {
          if (source.startsWith('"""', index)) {
            tokens.add(
              _GqlToken(_GqlTokenKind.string, source.substring(start, index)),
            );
            index += 3;
            closed = true;
            break;
          }
          index++;
        }
        if (!closed) {
          throw const FormatException('Unterminated GraphQL block string.');
        }
        continue;
      }
      index++;
      final start = index;
      var closed = false;
      while (index < length) {
        final current = source[index];
        if (current == '\\') {
          if (index + 1 >= length) {
            throw const FormatException('Unterminated GraphQL string.');
          }
          index += 2;
          continue;
        }
        if (current == '"') {
          tokens.add(
            _GqlToken(_GqlTokenKind.string, source.substring(start, index)),
          );
          index++;
          closed = true;
          break;
        }
        if (current == '\n' || current == '\r') {
          throw const FormatException('Unterminated GraphQL string.');
        }
        index++;
      }
      if (!closed) {
        throw const FormatException('Unterminated GraphQL string.');
      }
      continue;
    }
    if (RegExp(r'[A-Za-z_]').hasMatch(char)) {
      final start = index;
      index++;
      while (index < length &&
          RegExp(r'[A-Za-z0-9_]').hasMatch(source[index])) {
        index++;
      }
      tokens.add(_GqlToken(_GqlTokenKind.name, source.substring(start, index)));
      continue;
    }
    if (char == '-' || RegExp(r'[0-9]').hasMatch(char)) {
      final start = index;
      index++;
      while (index < length && RegExp(r'[0-9.eE+-]').hasMatch(source[index])) {
        index++;
      }
      tokens.add(
        _GqlToken(_GqlTokenKind.number, source.substring(start, index)),
      );
      continue;
    }
    if (source.startsWith('...', index)) {
      tokens.add(const _GqlToken(_GqlTokenKind.punct, '...'));
      index += 3;
      continue;
    }
    if ('{}()[]:=!@|&'.contains(char)) {
      tokens.add(_GqlToken(_GqlTokenKind.punct, char));
      index++;
      continue;
    }
    tokens.add(_GqlToken(_GqlTokenKind.other, char));
    index++;
  }
  tokens.add(const _GqlToken(_GqlTokenKind.eof, ''));
  return tokens;
}

class _GqlTypeRef {
  const _GqlTypeRef({
    this.name,
    this.list = false,
    this.item,
    this.nonNull = false,
  });

  final String? name;
  final bool list;
  final _GqlTypeRef? item;
  final bool nonNull;

  _GqlTypeRef withNonNull() =>
      _GqlTypeRef(name: name, list: list, item: item, nonNull: true);
}

class _GqlField {
  const _GqlField(this.name, this.type);

  final String name;
  final _GqlTypeRef type;
}

enum _GqlKind { object, interfaceType, input, enumType, unionType, scalar }

class _GqlDefinition {
  _GqlDefinition(this.kind, this.name);

  final _GqlKind kind;
  final String name;
  final List<_GqlField> fields = [];
  final List<String> values = [];
  final List<String> members = [];
}

class _GraphqlParser {
  _GraphqlParser(this.tokens);

  final List<_GqlToken> tokens;
  int position = 0;
  final Map<String, _GqlDefinition> definitions = {};
  final List<String> order = [];

  _GqlToken get current => tokens[position];
  bool get isEof => current.kind == _GqlTokenKind.eof;

  _GqlToken advance() => tokens[position++];

  bool checkPunct(String value) =>
      current.kind == _GqlTokenKind.punct && current.value == value;

  bool matchPunct(String value) {
    if (checkPunct(value)) {
      position++;
      return true;
    }
    return false;
  }

  void expectPunct(String value) {
    if (!checkPunct(value)) {
      throw FormatException('Expected "$value" in GraphQL schema.');
    }
    position++;
  }

  String expectName() {
    if (current.kind != _GqlTokenKind.name) {
      throw const FormatException('Expected a name in GraphQL schema.');
    }
    return advance().value;
  }

  void skipDescription() {
    while (current.kind == _GqlTokenKind.string) {
      advance();
    }
  }

  void skipBalanced(String open, String close) {
    var depth = 1;
    while (!isEof && depth > 0) {
      final token = advance();
      if (token.kind == _GqlTokenKind.punct && token.value == open) {
        depth++;
      } else if (token.kind == _GqlTokenKind.punct && token.value == close) {
        depth--;
      }
    }
    if (depth != 0) {
      throw FormatException('Unterminated "$open...$close" in GraphQL schema.');
    }
  }

  void skipDirectives() {
    while (matchPunct('@')) {
      expectName();
      if (matchPunct('(')) skipBalanced('(', ')');
    }
  }

  void skipImplements() {
    if (current.kind == _GqlTokenKind.name && current.value == 'implements') {
      advance();
      while (!isEof) {
        if (matchPunct('&')) continue;
        if (current.kind == _GqlTokenKind.name) {
          advance();
          continue;
        }
        break;
      }
    }
  }

  void skipDefaultValue() {
    if (isEof) return;
    if (matchPunct('[')) {
      skipBalanced('[', ']');
    } else if (matchPunct('{')) {
      skipBalanced('{', '}');
    } else {
      advance();
    }
  }

  void skipSchemaDefinition() {
    skipDirectives();
    if (matchPunct('{')) skipBalanced('{', '}');
  }

  void skipDirectiveDefinition() {
    if (matchPunct('@')) expectName();
    if (matchPunct('(')) skipBalanced('(', ')');
    if (current.kind == _GqlTokenKind.name && current.value == 'repeatable') {
      advance();
    }
    if (current.kind == _GqlTokenKind.name && current.value == 'on') {
      advance();
    }
    const keywords = {
      'type',
      'interface',
      'input',
      'enum',
      'union',
      'scalar',
      'schema',
      'directive',
      'extend',
    };
    while (!isEof) {
      if (current.kind == _GqlTokenKind.name &&
          keywords.contains(current.value)) {
        break;
      }
      advance();
    }
  }

  _GqlTypeRef parseType() {
    _GqlTypeRef type;
    if (matchPunct('[')) {
      final item = parseType();
      expectPunct(']');
      type = _GqlTypeRef(list: true, item: item);
    } else {
      type = _GqlTypeRef(name: expectName());
    }
    if (matchPunct('!')) type = type.withNonNull();
    return type;
  }

  _GqlDefinition getDefinition(_GqlKind kind, String name, bool extended) {
    final existing = definitions[name];
    if (existing != null) {
      if (!extended) {
        throw FormatException('Duplicate GraphQL definition "$name".');
      }
      if (existing.kind != kind) {
        throw FormatException(
          'Cannot extend "$name" with a different definition kind.',
        );
      }
      return existing;
    }
    final definition = _GqlDefinition(kind, name);
    definitions[name] = definition;
    order.add(name);
    return definition;
  }

  void parseFieldBlock(_GqlDefinition definition) {
    while (true) {
      skipDescription();
      if (matchPunct('}')) break;
      if (isEof) {
        throw const FormatException('Unterminated GraphQL field block.');
      }
      final name = expectName();
      if (matchPunct('(')) skipBalanced('(', ')');
      expectPunct(':');
      final type = parseType();
      if (matchPunct('=')) skipDefaultValue();
      skipDirectives();
      if (!definition.fields.any((field) => field.name == name)) {
        definition.fields.add(_GqlField(name, type));
      }
    }
  }

  void parse() {
    while (!isEof) {
      skipDescription();
      if (isEof) break;
      if (current.kind != _GqlTokenKind.name) {
        throw FormatException(
          'Unexpected token "${current.value}" in GraphQL schema.',
        );
      }
      var keyword = advance().value;
      var extended = false;
      if (keyword == 'extend') {
        extended = true;
        if (isEof || current.kind != _GqlTokenKind.name) {
          throw const FormatException('Expected a definition after "extend".');
        }
        keyword = advance().value;
      }
      switch (keyword) {
        case 'schema':
          skipSchemaDefinition();
        case 'directive':
          skipDirectiveDefinition();
        case 'scalar':
          final scalarName = expectName();
          skipDirectives();
          getDefinition(_GqlKind.scalar, scalarName, extended);
        case 'type':
        case 'interface':
        case 'input':
          final typeKind = keyword == 'type'
              ? _GqlKind.object
              : keyword == 'interface'
              ? _GqlKind.interfaceType
              : _GqlKind.input;
          final typeName = expectName();
          skipImplements();
          skipDirectives();
          final typeDefinition = getDefinition(typeKind, typeName, extended);
          expectPunct('{');
          parseFieldBlock(typeDefinition);
        case 'enum':
          final enumName = expectName();
          skipDirectives();
          final enumDefinition = getDefinition(
            _GqlKind.enumType,
            enumName,
            extended,
          );
          expectPunct('{');
          while (true) {
            skipDescription();
            if (matchPunct('}')) break;
            if (isEof) {
              throw const FormatException(
                'Unterminated GraphQL enum definition.',
              );
            }
            final enumValue = expectName();
            skipDirectives();
            if (!enumDefinition.values.contains(enumValue)) {
              enumDefinition.values.add(enumValue);
            }
          }
        case 'union':
          final unionName = expectName();
          skipDirectives();
          final unionDefinition = getDefinition(
            _GqlKind.unionType,
            unionName,
            extended,
          );
          expectPunct('=');
          skipDirectives();
          final unionFirst = expectName();
          if (!unionDefinition.members.contains(unionFirst)) {
            unionDefinition.members.add(unionFirst);
          }
          while (matchPunct('|')) {
            skipDirectives();
            final unionMember = expectName();
            if (!unionDefinition.members.contains(unionMember)) {
              unionDefinition.members.add(unionMember);
            }
          }
          skipDirectives();
        default:
          throw FormatException('Unsupported GraphQL definition "$keyword".');
      }
    }
  }
}

String _renderGraphqlType(
  _GqlTypeRef type,
  Map<String, _GqlDefinition> definitions,
) {
  final String rendered;
  if (type.list) {
    final inner = _renderGraphqlType(type.item!, definitions);
    rendered = inner.contains(' | ') ? '($inner)[]' : '$inner[]';
  } else {
    final name = type.name!;
    if (definitions[name]?.kind == _GqlKind.scalar) {
      rendered = name;
    } else {
      rendered = switch (name) {
        'ID' || 'String' => 'string',
        'Int' || 'Float' => 'number',
        'Boolean' => 'boolean',
        _ => definitions.containsKey(name) ? name : 'unknown',
      };
    }
  }
  return type.nonNull ? rendered : '$rendered | null';
}

/// Generates TypeScript interfaces and aliases from a GraphQL SDL schema.
String graphQlToTypeScript(String schema) {
  if (schema.length > 500000) {
    throw ArgumentError('GraphQL input must be at most 500000 characters.');
  }
  if (schema.trim().isEmpty) return '';
  final parser = _GraphqlParser(_tokenizeGraphql(schema))..parse();
  final blocks = <String>[];
  for (final name in parser.order) {
    final definition = parser.definitions[name]!;
    switch (definition.kind) {
      case _GqlKind.scalar:
        blocks.add('export type $name = unknown;');
      case _GqlKind.enumType:
        final values = definition.values.map(jsonEncode).join(' | ');
        blocks.add('export type $name = ${values.isEmpty ? 'never' : values};');
      case _GqlKind.unionType:
        blocks.add(
          'export type $name = '
          '${definition.members.isEmpty ? 'never' : definition.members.join(' | ')};',
        );
      case _GqlKind.object:
      case _GqlKind.interfaceType:
      case _GqlKind.input:
        final lines = <String>['export interface $name {'];
        for (final field in definition.fields) {
          final tsType = _renderGraphqlType(field.type, parser.definitions);
          lines.add('  ${field.name}: $tsType;');
        }
        lines.add('}');
        blocks.add(lines.join('\n'));
    }
  }
  return blocks.isEmpty ? '' : '${blocks.join('\n\n')}\n';
}

const String _defaultGraphqlSchema =
    'type User implements Node {\n'
    '  id: ID!\n'
    '  name: String!\n'
    '  email: String\n'
    '  age: Int\n'
    '  tags: [String!]!\n'
    '  roles: [Role!]\n'
    '  createdAt: DateTime\n'
    '}\n\n'
    'interface Node {\n'
    '  id: ID!\n'
    '}\n\n'
    'enum Role {\n'
    '  ADMIN\n'
    '  USER\n'
    '  GUEST\n'
    '}\n\n'
    'input UserInput {\n'
    '  name: String!\n'
    '  email: String\n'
    '}\n\n'
    'union SearchResult = User | Post\n\n'
    'scalar DateTime\n\n'
    'type Post {\n'
    '  id: ID!\n'
    '  title: String!\n'
    '}';

class GraphqlTypescriptScreen extends StatefulWidget {
  const GraphqlTypescriptScreen({super.key});

  @override
  State<GraphqlTypescriptScreen> createState() =>
      _GraphqlTypescriptScreenState();
}

class _GraphqlTypescriptScreenState extends State<GraphqlTypescriptScreen> {
  final _controller = TextEditingController(text: _defaultGraphqlSchema);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var output = '';
    var error = '';
    if (_controller.text.trim().isNotEmpty) {
      try {
        output = graphQlToTypeScript(_controller.text);
      } on FormatException catch (caught) {
        error = caught.message;
      } on ArgumentError catch (caught) {
        error = '${caught.message}';
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('GraphQL to TypeScript Types')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate TypeScript interfaces and type aliases from GraphQL SDL '
            'object, interface, input, enum, union, and scalar definitions.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 10,
            maxLines: 16,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: const InputDecoration(
              labelText: 'GraphQL SDL input',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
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
                          'TypeScript types',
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
                    minLines: 8,
                    maxLines: 20,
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
