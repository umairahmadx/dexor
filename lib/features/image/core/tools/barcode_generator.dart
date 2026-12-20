import 'dart:typed_data';

import 'package:image/image.dart' as img;

enum BarcodeFormat { code39, ean13 }

extension BarcodeFormatX on BarcodeFormat {
  String get label => switch (this) {
    BarcodeFormat.code39 => 'Code 39',
    BarcodeFormat.ean13 => 'EAN-13',
  };
}

class BarcodeGenerator {
  const BarcodeGenerator._();

  static const _code39Alphabet =
      '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ-. \$/+%*';

  // 9-element wide/narrow flags for each Code 39 character (bar, space, ...).
  static const List<int> _code39Encodings = [
    0x034,
    0x121,
    0x061,
    0x160,
    0x031,
    0x130,
    0x070,
    0x025,
    0x124,
    0x064,
    0x109,
    0x049,
    0x148,
    0x019,
    0x118,
    0x058,
    0x00D,
    0x10C,
    0x04C,
    0x01C,
    0x103,
    0x043,
    0x142,
    0x013,
    0x112,
    0x052,
    0x007,
    0x106,
    0x046,
    0x016,
    0x181,
    0x0C1,
    0x1C0,
    0x091,
    0x190,
    0x0D0,
    0x085,
    0x184,
    0x0C4,
    0x0A8,
    0x0A2,
    0x08A,
    0x02A,
    0x094,
  ];

  static const _ean13L = [
    '0001101',
    '0011001',
    '0010011',
    '0111101',
    '0100011',
    '0110001',
    '0101111',
    '0111011',
    '0110111',
    '0001011',
  ];

  static const _ean13G = [
    '0100111',
    '0110011',
    '0011011',
    '0100001',
    '0011101',
    '0111001',
    '0000101',
    '0010001',
    '0001001',
    '0010111',
  ];

  static const _ean13R = [
    '1110010',
    '1100110',
    '1101100',
    '1000010',
    '1011100',
    '1001110',
    '1010000',
    '1000100',
    '1001000',
    '1110100',
  ];

  static const _ean13Parity = [
    'LLLLLL',
    'LLGLGG',
    'LLGGLG',
    'LLGGGL',
    'LGLLGG',
    'LGGLLG',
    'LGGGLL',
    'LGLGLG',
    'LGLGGL',
    'LGGLGL',
  ];

  /// Returns the Code 39 module pattern (`1` = black bar, `0` = white space)
  /// including the start/stop `*` characters.
  static String code39Pattern(String data) {
    final normalized = data.trim().toUpperCase();
    if (normalized.isEmpty) {
      throw const FormatException('Enter data to encode as Code 39.');
    }
    if (normalized.contains('*')) {
      throw const FormatException('Code 39 input cannot contain "*".');
    }
    for (final char in normalized.split('')) {
      if (!_code39Alphabet.contains(char)) {
        throw FormatException(
          'Code 39 does not support the character "$char".',
        );
      }
    }
    final buffer = StringBuffer();
    final encoded = '*$normalized*';
    for (var charIndex = 0; charIndex < encoded.length; charIndex++) {
      final char = encoded[charIndex];
      final alphabetIndex = _code39Alphabet.indexOf(char);
      final encoding = _code39Encodings[alphabetIndex];
      for (var element = 0; element < 9; element++) {
        final wide = (encoding & (1 << (8 - element))) != 0;
        final module = wide ? '111' : '1';
        buffer.write(element.isEven ? module : module.replaceAll('1', '0'));
      }
      if (charIndex < encoded.length - 1) {
        buffer.write('0');
      }
    }
    return buffer.toString();
  }

  /// Returns a normalized 13-digit EAN-13 value, computing or validating the
  /// check digit.
  static String ean13Digits(String data) {
    final digits = data.trim();
    if (!RegExp(r'^\d{12,13}$').hasMatch(digits)) {
      throw const FormatException('EAN-13 requires 12 or 13 digits.');
    }
    final body = digits.substring(0, 12);
    var sum = 0;
    for (var index = 0; index < body.length; index++) {
      final digit = int.parse(body[index]);
      sum += index.isEven ? digit : digit * 3;
    }
    final check = (10 - (sum % 10)) % 10;
    if (digits.length == 13) {
      final provided = int.parse(digits[12]);
      if (provided != check) {
        throw FormatException('Invalid EAN-13 check digit (expected $check).');
      }
      return digits;
    }
    return '$body$check';
  }

  /// Returns the 95-module EAN-13 bit pattern where `1` is a black bar.
  static String ean13Pattern(String data) {
    final digits = ean13Digits(data);
    final firstDigit = int.parse(digits[0]);
    final parity = _ean13Parity[firstDigit];
    final buffer = StringBuffer('101');
    for (var index = 0; index < 6; index++) {
      final digit = int.parse(digits[index + 1]);
      buffer.write(parity[index] == 'L' ? _ean13L[digit] : _ean13G[digit]);
    }
    buffer.write('01010');
    for (var index = 0; index < 6; index++) {
      final digit = int.parse(digits[index + 7]);
      buffer.write(_ean13R[digit]);
    }
    buffer.write('101');
    return buffer.toString();
  }

  static img.Image _renderModules(
    String modules, {
    required int moduleWidth,
    required int height,
    required int quietModules,
  }) {
    if (moduleWidth <= 0) {
      throw ArgumentError.value(
        moduleWidth,
        'moduleWidth',
        'Must be positive.',
      );
    }
    if (height <= 20) {
      throw ArgumentError.value(height, 'height', 'Must be greater than 20.');
    }
    final width = (modules.length + quietModules * 2) * moduleWidth;
    final image = img.Image(width: width, height: height);
    img.fill(image, color: img.ColorRgb8(255, 255, 255));
    final top = 10;
    final bottom = height - 10;
    for (var module = 0; module < modules.length; module++) {
      if (modules[module] != '1') continue;
      final startX = (quietModules + module) * moduleWidth;
      for (var x = startX; x < startX + moduleWidth; x++) {
        for (var y = top; y < bottom; y++) {
          image.setPixelRgb(x, y, 0, 0, 0);
        }
      }
    }
    return image;
  }

  static img.Image renderCode39(
    String data, {
    int moduleWidth = 2,
    int height = 120,
  }) {
    return _renderModules(
      code39Pattern(data),
      moduleWidth: moduleWidth,
      height: height,
      quietModules: 10,
    );
  }

  static img.Image renderEan13(
    String data, {
    int moduleWidth = 3,
    int height = 140,
  }) {
    return _renderModules(
      ean13Pattern(data),
      moduleWidth: moduleWidth,
      height: height,
      quietModules: 10,
    );
  }

  static img.Image render(
    String data,
    BarcodeFormat format, {
    int moduleWidth = 2,
    int height = 120,
  }) {
    return switch (format) {
      BarcodeFormat.code39 => renderCode39(
        data,
        moduleWidth: moduleWidth,
        height: height,
      ),
      BarcodeFormat.ean13 => renderEan13(
        data,
        moduleWidth: moduleWidth < 3 ? 3 : moduleWidth,
        height: height,
      ),
    };
  }

  static Uint8List encodePng(img.Image image) =>
      Uint8List.fromList(img.encodePng(image));
}
