import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:dexor/features/developer_tools/csv_json/csv_json_screen.dart';
import 'package:dexor/features/developer_tools/json_to_models/model_generator.dart';
import 'package:dexor/features/image/core/tools/favicon_generator.dart';
import 'package:dexor/features/image/core/tools/image_effects.dart';
import 'package:dexor/features/text_data/line_sorter/line_sorter_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  group('CSV ↔ JSON', () {
    test('parses quoted CSV cells, custom delimiters, and types', () {
      const csv =
          'name;role;score;active;note\n'
          '"Ada";"Engineer";42;true;"likes, code"\n'
          'Grace;Admiral;99.5;false;"line ""quoted"""\n';
      final jsonText = csvToJsonText(csv, delimiter: ';');
      final decoded = jsonDecode(jsonText) as List;
      expect(decoded.length, 2);
      expect(decoded[0]['name'], 'Ada');
      expect(decoded[0]['score'], 42);
      expect(decoded[0]['active'], true);
      expect(decoded[0]['note'], 'likes, code');
      expect(decoded[1]['score'], 99.5);
      expect(decoded[1]['note'], 'line "quoted"');

      final stringsOnly = csvToJsonText(
        csv,
        delimiter: ';',
        detectTypes: false,
      );
      final stringRows = jsonDecode(stringsOnly) as List;
      expect(stringRows[0]['score'], '42');
      expect(stringRows[0]['active'], 'true');

      final noHeader = csvToJsonText('a,1\nb,2', hasHeader: false);
      final noHeaderRows = jsonDecode(noHeader) as List;
      expect(noHeaderRows.first.keys, ['column_1', 'column_2']);
      expect(noHeaderRows.first['column_2'], 1);
    });

    test('handles multiline quoted fields and duplicate headers', () {
      const csv = 'id,text,text\n1,"hello\nworld",extra\n';
      final rows = parseCsvRows(csv);
      expect(rows[1][1], 'hello\nworld');
      final decoded = jsonDecode(csvToJsonText(csv)) as List;
      expect(decoded.single['text'], 'hello\nworld');
      expect(decoded.single['text_2'], 'extra');
    });

    test('converts JSON arrays and objects to CSV', () {
      const json = '''
[
  {"name": "Ada", "role": "Engineer", "tags": ["a", "b"]},
  {"name": "Grace", "role": "Admiral, Retired", "note": "line\\nbreak"}
]
''';
      final csv = jsonToCsvText(json);
      expect(csv, contains('name,role,tags,note'));
      expect(csv, contains('Ada,Engineer,"[""a"",""b""]",'));
      expect(csv, contains('"Admiral, Retired"'));
      expect(csv, contains('"line\nbreak"'));

      final noHeader = jsonToCsvText(
        json,
        includeHeader: false,
        delimiter: ';',
      );
      expect(noHeader, isNot(startsWith('name;')));
      expect(noHeader, contains('Ada;Engineer'));

      final single = jsonToCsvText('{"a": 1, "b": true}');
      expect(single, 'a,b\n1,true');

      final primitives = jsonToCsvText('[1,2,3]');
      expect(primitives, 'value\n1\n2\n3');

      expect(() => jsonToCsvText('"scalar"'), throwsFormatException);
      expect(() => jsonToCsvText('bad json'), throwsFormatException);
    });
  });

  group('Line sorter', () {
    test('sorts, deduplicates, trims, filters, and handles numbers', () {
      const input = '  b  \nA\na\n10\n2\n\napple\n';
      final result = transformLines(
        input,
        mode: LineSortMode.ascending,
        dedupe: true,
        removeEmpty: true,
        trim: true,
        numericAware: true,
      );
      expect(result, '2\n10\nA\napple\nb');
    });

    test(
      'supports case sensitivity, descending, lengths, reverse, numbering',
      () {
        expect(
          transformLines(
            'a\nA\nb',
            mode: LineSortMode.ascending,
            caseSensitive: true,
            dedupe: true,
          ),
          'A\na\nb',
        );
        expect(
          transformLines(
            'b\na\nc',
            mode: LineSortMode.ascending,
            reverse: true,
          ),
          'c\nb\na',
        );
        expect(
          transformLines('bbb\na\ncc', mode: LineSortMode.lengthAscending),
          'a\ncc\nbbb',
        );
        expect(
          transformLines('bbb\na\ncc', mode: LineSortMode.lengthDescending),
          'bbb\ncc\na',
        );
        expect(
          transformLines('a\nb', reverse: true, numberLines: true),
          '1. b\n2. a',
        );
        expect(transformLines(''), '');
      },
    );
  });

  group('JSON to Models', () {
    const sample = '''
{
  "id": 1,
  "name": "Ada",
  "active": true,
  "rating": 4.5,
  "tags": ["a", "b"],
  "address": {"city": "London", "zip": "E1"},
  "orders": [
    {"orderId": 10, "total": 9.5},
    {"orderId": 11, "total": 3.0, "coupon": null}
  ],
  "metadata": {}
}
''';

    test('generates nested TypeScript interfaces', () {
      final ts = generateModelsFromJson(
        sample,
        target: ModelTarget.typescript,
        rootName: 'user profile',
      );
      expect(ts, contains('export interface UserProfile {'));
      expect(ts, contains('  id: number;'));
      expect(ts, contains('  name: string;'));
      expect(ts, contains('  active: boolean;'));
      expect(ts, contains('  tags: string[];'));
      expect(ts, contains('  address: UserProfileAddress;'));
      expect(ts, contains('  orders: UserProfileOrder[];'));
      expect(ts, contains('export interface UserProfileAddress {'));
      expect(ts, contains('  city: string;'));
      expect(ts, contains('export interface UserProfileOrder {'));
      expect(ts, contains('  orderId: number;'));
      expect(ts, contains('  coupon: unknown | null;'));
      expect(ts, contains('export interface UserProfileMetadata {'));
    });

    test('generates Dart classes with fromJson and toJson', () {
      final dart = generateModelsFromJson(
        sample,
        target: ModelTarget.dart,
        rootName: 'User',
      );
      expect(dart, contains('class User {'));
      expect(dart, contains('final int id;'));
      expect(dart, contains('final double rating;'));
      expect(dart, contains('final List<String> tags;'));
      expect(dart, contains('final UserAddress address;'));
      expect(dart, contains('final List<UserOrder> orders;'));
      expect(dart, contains('final dynamic coupon;'));
      expect(dart, contains('id: (json["id"] as num).toInt(),'));
      expect(
        dart,
        contains(
          'address: UserAddress.fromJson(json["address"] as Map<String, dynamic>),',
        ),
      );
      expect(
        dart,
        contains(
          'orders: (json["orders"] as List<dynamic>).map((e) => UserOrder.fromJson(e as Map<String, dynamic>)).toList(),',
        ),
      );
      expect(
        dart,
        contains('"orders": orders.map((e) => e.toJson()).toList(),'),
      );
      expect(dart, contains('class UserOrder {'));
      expect(dart, contains('class UserMetadata {'));
    });

    test('supports root arrays and rejects invalid roots', () {
      final ts = generateModelsFromJson(
        '[{"id": 1}, {"id": 2, "name": "x"}]',
        target: ModelTarget.typescript,
        rootName: 'Item',
      );
      expect(ts, contains('export interface Item {'));
      expect(ts, contains('  id: number;'));
      expect(ts, contains('  name: string;'));

      expect(() => generateModelsFromJson('42'), throwsFormatException);
      expect(() => generateModelsFromJson('[]'), throwsFormatException);
      expect(() => generateModelsFromJson('{"a": }'), throwsFormatException);
      expect(generateModelsFromJson('   '), '');
    });

    test('sanitizes invalid identifiers and Dart keywords', () {
      final dart = generateModelsFromJson(
        '{"class": "x", "first-name": "Ada", "2nd": 5}',
        target: ModelTarget.dart,
        rootName: '123 root',
      );
      expect(dart, contains('class Model123Root {'));
      expect(dart, contains('final String classValue;'));
      expect(dart, contains('final String firstName;'));
      expect(dart, contains('final int field2nd;'));
      final ts = generateModelsFromJson(
        '{"first-name": "Ada"}',
        target: ModelTarget.typescript,
      );
      expect(ts, contains('  "first-name": string;'));
    });
  });

  group('Image effects', () {
    img.Image sourceImage() {
      final image = img.Image(width: 2, height: 1);
      image.setPixelRgb(0, 0, 200, 100, 50);
      image.setPixelRgb(1, 0, 0, 0, 0);
      return image;
    }

    test('applies grayscale, invert, brightness, and saturation', () {
      final gray = ImageEffects.apply(
        sourceImage(),
        const ImageEffectConfig(preset: ImageEffectPreset.grayscale),
      );
      final pixel = gray.getPixel(0, 0);
      expect(pixel.r, pixel.g);
      expect(pixel.g, pixel.b);
      expect(pixel.r, closeTo(124, 1));

      final inverted = ImageEffects.apply(
        sourceImage(),
        const ImageEffectConfig(preset: ImageEffectPreset.invert),
      );
      final inv = inverted.getPixel(0, 0);
      expect(inv.r, 55);
      expect(inv.g, 155);
      expect(inv.b, 205);

      final bright = ImageEffects.apply(
        sourceImage(),
        const ImageEffectConfig(brightness: 100),
      );
      expect(bright.getPixel(0, 0).r, 255);

      final desaturated = ImageEffects.apply(
        sourceImage(),
        const ImageEffectConfig(
          saturation: -100,
          preset: ImageEffectPreset.invert,
        ),
      );
      final des = desaturated.getPixel(0, 0);
      expect(des.r, des.g);
      expect(des.g, des.b);
    });

    test('warm and cool presets shift color channels', () {
      final source = img.Image(width: 1, height: 1);
      source.setPixelRgb(0, 0, 120, 120, 120);
      final warm = ImageEffects.apply(
        source,
        const ImageEffectConfig(preset: ImageEffectPreset.warm),
      ).getPixel(0, 0);
      final cool = ImageEffects.apply(
        source,
        const ImageEffectConfig(preset: ImageEffectPreset.cool),
      ).getPixel(0, 0);
      expect(warm.r, greaterThan(warm.b));
      expect(cool.b, greaterThan(cool.r));
    });

    test('processes image bytes and rejects invalid bytes', () {
      final bytes = Uint8List.fromList(img.encodePng(sourceImage()));
      final png = ImageEffects.applyBytes(
        bytes,
        config: const ImageEffectConfig(preset: ImageEffectPreset.sepia),
      );
      final decoded = img.decodePng(png);
      expect(decoded, isNotNull);
      expect(decoded!.width, 2);
      final jpg = ImageEffects.applyBytes(bytes, outputFormat: 'jpg');
      expect(img.decodeJpg(jpg), isNotNull);
      expect(
        () => ImageEffects.applyBytes(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
    });
  });

  group('Favicon generator', () {
    test('creates standard icon sizes, ICO, and web manifest in a ZIP', () {
      final source = img.Image(width: 64, height: 32);
      img.fill(source, color: img.ColorRgb8(20, 120, 220));
      final zipBytes = FaviconGenerator.generateZip(
        Uint8List.fromList(img.encodePng(source)),
        sizes: const [16, 32, 48, 180, 192, 512],
      );
      final archive = ZipDecoder().decodeBytes(zipBytes);
      final names = archive.files.map((file) => file.name).toList();
      expect(
        names,
        containsAll([
          'favicon-16x16.png',
          'favicon-32x32.png',
          'favicon-48x48.png',
          'apple-touch-icon.png',
          'android-chrome-192x192.png',
          'android-chrome-512x512.png',
          'favicon.ico',
          'site.webmanifest',
        ]),
      );
      for (final size in [16, 32, 48, 180, 192, 512]) {
        final name = size == 180
            ? 'apple-touch-icon.png'
            : size == 192
            ? 'android-chrome-192x192.png'
            : size == 512
            ? 'android-chrome-512x512.png'
            : 'favicon-${size}x$size.png';
        final bytes = Uint8List.fromList(
          archive.files.firstWhere((file) => file.name == name).content
              as List<int>,
        );
        final decoded = img.decodePng(bytes);
        expect(decoded, isNotNull);
        expect(decoded!.width, size);
        expect(decoded.height, size);
      }
      final icoBytes = Uint8List.fromList(
        archive.files.firstWhere((file) => file.name == 'favicon.ico').content
            as List<int>,
      );
      expect(icoBytes.sublist(0, 4), [0, 0, 1, 0]);
      final manifest =
          jsonDecode(
                utf8.decode(
                  archive.files
                          .firstWhere((file) => file.name == 'site.webmanifest')
                          .content
                      as List<int>,
                ),
              )
              as Map<String, dynamic>;
      expect((manifest['icons'] as List).length, 6);
    });

    test('can omit ICO and rejects invalid image bytes', () {
      final source = img.Image(width: 16, height: 16);
      img.fill(source, color: img.ColorRgb8(0, 0, 0));
      final archive = ZipDecoder().decodeBytes(
        FaviconGenerator.generateZip(
          Uint8List.fromList(img.encodePng(source)),
          sizes: const [16],
          includeIco: false,
        ),
      );
      final names = archive.files.map((file) => file.name).toList();
      expect(names, contains('favicon-16x16.png'));
      expect(names, isNot(contains('favicon.ico')));
      expect(
        () => FaviconGenerator.generateZip(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
    });
  });
}
