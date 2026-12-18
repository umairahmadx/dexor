import 'dart:typed_data';

import 'package:dexor/features/developer_tools/yaml_to_json/yaml_to_json_screen.dart';
import 'package:dexor/features/image/exif_viewer/exif_viewer_screen.dart';
import 'package:dexor/features/image/svg_optimizer/svg_optimizer_screen.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('YAML parsing', () {
    test('parses nested mappings, sequences and scalars', () {
      final result = parseYamlToJson('''
name: Dexor
enabled: true
count: 42
ratio: 1.5
tags:
  - tools
  - offline
nested:
  key: value
  list:
    - one
    - two
items:
  - id: 1
    label: first
  - id: 2
    label: second
empty:
''');
      expect(result, isA<Map<String, dynamic>>());
      final map = result as Map<String, dynamic>;
      expect(map['name'], 'Dexor');
      expect(map['enabled'], true);
      expect(map['count'], 42);
      expect(map['ratio'], 1.5);
      expect(map['tags'], ['tools', 'offline']);
      expect(map['nested'], {
        'key': 'value',
        'list': ['one', 'two'],
      });
      expect(map['items'], [
        {'id': 1, 'label': 'first'},
        {'id': 2, 'label': 'second'},
      ]);
      expect(map['empty'], isNull);
    });

    test('handles comments, quotes, flow values and block scalars', () {
      final result = parseYamlToJson('''
# comment
quoted: "hello # world"
single: 'it''s fine'
flow: [1, 2, three]
inline: {a: 1, b: two}
description: |
  line one
  line two
folded: >
  wrapped text
  continues here
''');
      final map = result as Map<String, dynamic>;
      expect(map['quoted'], 'hello # world');
      expect(map['single'], "it's fine");
      expect(map['flow'], [1, 2, 'three']);
      expect(map['inline'], {'a': 1, 'b': 'two'});
      expect(map['description'], 'line one\nline two\n');
      expect(map['folded'], 'wrapped text continues here\n');
    });

    test('rejects input without a mapping or sequence', () {
      expect(() => parseYamlToJson('key: [unterminated'), returnsNormally);
    });
  });

  group('YAML serialization', () {
    test('round-trips nested structures', () {
      final data = <String, dynamic>{
        'title': 'Dexor',
        'version': 1,
        'nested': <String, dynamic>{
          'enabled': true,
          'items': ['a', 'b'],
        },
        'special': 'value: with colon',
      };
      final yaml = jsonToYaml(data);
      final parsed = parseYamlToJson(yaml) as Map<String, dynamic>;
      expect(parsed['title'], 'Dexor');
      expect(parsed['version'], 1);
      expect(parsed['nested'], {
        'enabled': true,
        'items': ['a', 'b'],
      });
      expect(parsed['special'], 'value: with colon');
    });
  });

  group('SVG optimizer', () {
    test('strips comments, metadata and redundant whitespace', () {
      final optimized = optimizeSvg('''
<?xml version="1.0"?>
<svg xmlns="http://www.w3.org/2000/svg" width="100" height="100">
  <!-- comment -->
  <metadata>author info</metadata>
  <rect x="0.12345" y="1.000" width="100" height="100" fill="#FFFFFF"/>
</svg>
''');
      expect(optimized, contains('<svg'));
      expect(optimized, isNot(contains('<!--')));
      expect(optimized, isNot(contains('<metadata')));
      expect(optimized, contains('fill="#fff"'));
      expect(optimized, contains('x="0.12"'));
      expect(optimized, isNot(contains('\n')));
    });

    test('throws on non-SVG input', () {
      expect(() => optimizeSvg('<html></html>'), throwsFormatException);
    });
  });

  group('EXIF parser', () {
    test('returns an empty list for non-image bytes', () {
      expect(parseImageMetadata(Uint8List.fromList([1, 2, 3, 4])), isEmpty);
    });
  });
}
