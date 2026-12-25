import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int asn1DerMaxInputBytes = 1000000;
const int asn1DerMaxDepth = 64;

class Asn1Node {
  const Asn1Node({
    required this.tagClass,
    required this.constructed,
    required this.tagNumber,
    required this.tagLabel,
    required this.offset,
    required this.headerLength,
    required this.contentLength,
    required this.detail,
    required this.children,
  });

  final int tagClass;
  final bool constructed;
  final int tagNumber;
  final String tagLabel;
  final int offset;
  final int headerLength;
  final int contentLength;
  final String detail;
  final List<Asn1Node> children;

  int get totalLength => headerLength + contentLength;

  String get summary => detail.isEmpty ? tagLabel : '$tagLabel: $detail';
}

const Map<int, String> _asn1UniversalNames = {
  0: 'EOC',
  1: 'BOOLEAN',
  2: 'INTEGER',
  3: 'BIT STRING',
  4: 'OCTET STRING',
  5: 'NULL',
  6: 'OBJECT IDENTIFIER',
  7: 'ObjectDescriptor',
  8: 'EXTERNAL',
  9: 'REAL',
  10: 'ENUMERATED',
  11: 'EMBEDDED PDV',
  12: 'UTF8String',
  13: 'RELATIVE-OID',
  16: 'SEQUENCE',
  17: 'SET',
  18: 'NumericString',
  19: 'PrintableString',
  20: 'TeletexString',
  21: 'VideotexString',
  22: 'IA5String',
  23: 'UTCTime',
  24: 'GeneralizedTime',
  25: 'GraphicString',
  26: 'VisibleString',
  27: 'GeneralString',
  28: 'UniversalString',
  29: 'CHARACTER STRING',
  30: 'BMPString',
};

const Map<String, String> _asn1OidNames = {
  '1.2.840.113549.1.1.1': 'rsaEncryption',
  '1.2.840.113549.1.1.5': 'sha1WithRSAEncryption',
  '1.2.840.113549.1.1.11': 'sha256WithRSAEncryption',
  '1.2.840.113549.1.1.12': 'sha384WithRSAEncryption',
  '1.2.840.113549.1.1.13': 'sha512WithRSAEncryption',
  '1.2.840.10045.2.1': 'id-ecPublicKey',
  '1.2.840.10045.4.3.2': 'ecdsa-with-SHA256',
  '1.2.840.10045.4.3.3': 'ecdsa-with-SHA384',
  '1.2.840.10045.4.3.4': 'ecdsa-with-SHA512',
  '1.2.840.113549.1.9.1': 'emailAddress',
  '2.5.4.3': 'commonName',
  '2.5.4.5': 'serialNumber',
  '2.5.4.6': 'countryName',
  '2.5.4.7': 'localityName',
  '2.5.4.8': 'stateOrProvinceName',
  '2.5.4.10': 'organizationName',
  '2.5.4.11': 'organizationalUnitName',
  '1.3.6.1.5.5.7.3.1': 'serverAuth',
  '1.3.6.1.5.5.7.3.2': 'clientAuth',
  '1.3.6.1.5.5.7.3.3': 'codeSigning',
  '1.3.6.1.5.5.7.3.4': 'emailProtection',
  '1.3.6.1.5.5.7.3.8': 'timeStamping',
};

String _asn1Hex(List<int> bytes) =>
    bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();

String _asn1HexPreview(List<int> bytes) {
  if (bytes.isEmpty) return '(empty)';
  if (bytes.length <= 32) return _asn1Hex(bytes);
  return '${_asn1Hex(bytes.sublist(0, 32))}… (${bytes.length} bytes)';
}

String _asn1TagLabel(int tagClass, int tagNumber) {
  if (tagClass == 0) {
    return _asn1UniversalNames[tagNumber] ?? 'UNIVERSAL[$tagNumber]';
  }
  if (tagClass == 1) return 'APPLICATION[$tagNumber]';
  if (tagClass == 2) return '[$tagNumber]';
  return 'PRIVATE[$tagNumber]';
}

String _decodeAsn1Integer(List<int> content) {
  if (content.isEmpty) {
    throw const FormatException('ASN.1 INTEGER value is empty.');
  }
  var value = BigInt.zero;
  for (final byte in content) {
    value = (value << 8) | BigInt.from(byte);
  }
  if ((content[0] & 0x80) != 0) {
    value -= BigInt.one << (content.length * 8);
  }
  return value.toString();
}

String _decodeAsn1BitString(List<int> content) {
  if (content.isEmpty) {
    throw const FormatException('ASN.1 BIT STRING is missing unused bits.');
  }
  final unused = content[0];
  if (unused > 7) {
    throw const FormatException('ASN.1 BIT STRING unused bits are invalid.');
  }
  if (content.length == 1 && unused != 0) {
    throw const FormatException('ASN.1 BIT STRING is malformed.');
  }
  final bitLength = (content.length - 1) * 8 - unused;
  return '$bitLength bit(s), $unused unused';
}

String _decodeAsn1OidIdentifiers(List<int> content, {required bool relative}) {
  if (content.isEmpty) {
    throw const FormatException('ASN.1 OID value is empty.');
  }
  final values = <BigInt>[];
  var current = BigInt.zero;
  var inProgress = false;
  for (final byte in content) {
    current = (current << 7) | BigInt.from(byte & 0x7F);
    inProgress = true;
    if ((byte & 0x80) == 0) {
      values.add(current);
      current = BigInt.zero;
      inProgress = false;
    }
  }
  if (inProgress) {
    throw const FormatException('ASN.1 OID subidentifier is truncated.');
  }
  final arcs = <BigInt>[];
  if (relative) {
    arcs.addAll(values);
  } else {
    final first = values.first;
    if (first < BigInt.from(40)) {
      arcs.add(BigInt.zero);
      arcs.add(first);
    } else if (first < BigInt.from(80)) {
      arcs.add(BigInt.one);
      arcs.add(first - BigInt.from(40));
    } else {
      arcs.add(BigInt.two);
      arcs.add(first - BigInt.from(80));
    }
    arcs.addAll(values.skip(1));
  }
  final text = arcs.map((arc) => arc.toString()).join('.');
  final name = relative ? null : _asn1OidNames[text];
  return name == null ? text : '$text ($name)';
}

String _decodeAsn1BmpString(List<int> content) {
  if (content.length.isOdd) {
    throw const FormatException('ASN.1 BMPString length must be even.');
  }
  final units = <int>[];
  for (var i = 0; i < content.length; i += 2) {
    units.add((content[i] << 8) | content[i + 1]);
  }
  return String.fromCharCodes(units);
}

String _decodeAsn1UniversalString(List<int> content) {
  if (content.length % 4 != 0) {
    throw const FormatException(
      'ASN.1 UniversalString length must be a multiple of 4.',
    );
  }
  final codePoints = <int>[];
  for (var i = 0; i < content.length; i += 4) {
    final codePoint =
        (content[i] << 24) |
        (content[i + 1] << 16) |
        (content[i + 2] << 8) |
        content[i + 3];
    if (codePoint < 0 || codePoint > 0x10FFFF) {
      throw const FormatException('ASN.1 UniversalString code point invalid.');
    }
    codePoints.add(codePoint);
  }
  return String.fromCharCodes(codePoints);
}

String _decodeAsn1Primitive(int tagClass, int tagNumber, List<int> content) {
  if (tagClass != 0) {
    return _asn1HexPreview(content);
  }
  switch (tagNumber) {
    case 1:
      if (content.length != 1) {
        throw const FormatException('ASN.1 BOOLEAN must be 1 byte.');
      }
      return content[0] == 0 ? 'FALSE' : 'TRUE';
    case 2:
    case 10:
      return _decodeAsn1Integer(content);
    case 3:
      return _decodeAsn1BitString(content);
    case 4:
      return content.isEmpty
          ? '(empty)'
          : '${content.length} byte(s): ${_asn1HexPreview(content)}';
    case 5:
      if (content.isNotEmpty) {
        throw const FormatException('ASN.1 NULL must be empty.');
      }
      return 'NULL';
    case 6:
      return _decodeAsn1OidIdentifiers(content, relative: false);
    case 12:
      return utf8.decode(content, allowMalformed: true);
    case 13:
      return _decodeAsn1OidIdentifiers(content, relative: true);
    case 18:
    case 19:
    case 20:
    case 21:
    case 22:
    case 23:
    case 24:
    case 25:
    case 26:
    case 27:
      return latin1.decode(content);
    case 28:
      return _decodeAsn1UniversalString(content);
    case 30:
      return _decodeAsn1BmpString(content);
    default:
      return _asn1HexPreview(content);
  }
}

Asn1Node _parseAsn1Node(List<int> bytes, int offset, int limit, int depth) {
  if (depth > asn1DerMaxDepth) {
    throw const FormatException('ASN.1 nesting is too deep.');
  }
  if (offset >= limit) {
    throw const FormatException('ASN.1 value is truncated.');
  }
  final first = bytes[offset];
  final tagClass = (first >>> 6) & 0x03;
  final constructed = (first & 0x20) != 0;
  var tagNumber = first & 0x1F;
  var cursor = offset + 1;
  if (tagNumber == 0x1F) {
    tagNumber = 0;
    var count = 0;
    while (true) {
      if (cursor >= limit) {
        throw const FormatException('ASN.1 high-tag-number is truncated.');
      }
      final byte = bytes[cursor++];
      count++;
      if (count == 1 && byte == 0x80) {
        throw const FormatException(
          'ASN.1 high-tag-number has a leading zero octet.',
        );
      }
      tagNumber = (tagNumber << 7) | (byte & 0x7F);
      if ((byte & 0x80) == 0) break;
      if (count > 4) {
        throw const FormatException('ASN.1 tag number is too large.');
      }
    }
    if (tagNumber < 31) {
      throw const FormatException('ASN.1 high-tag-number form is non-minimal.');
    }
  }
  if (cursor >= limit) {
    throw const FormatException('ASN.1 length is truncated.');
  }
  final lengthFirst = bytes[cursor++];
  int contentLength;
  if ((lengthFirst & 0x80) == 0) {
    contentLength = lengthFirst;
  } else {
    final lengthOctets = lengthFirst & 0x7F;
    if (lengthOctets == 0) {
      throw const FormatException(
        'Indefinite ASN.1 lengths are not valid DER.',
      );
    }
    if (lengthOctets > 4) {
      throw const FormatException('ASN.1 length is too large.');
    }
    if (cursor + lengthOctets > limit) {
      throw const FormatException('ASN.1 length is truncated.');
    }
    if (bytes[cursor] == 0) {
      throw const FormatException(
        'ASN.1 length has a non-minimal leading zero octet.',
      );
    }
    var value = 0;
    for (var i = 0; i < lengthOctets; i++) {
      value = (value << 8) | bytes[cursor++];
    }
    if (value < 128) {
      throw const FormatException('ASN.1 length uses a non-minimal long form.');
    }
    if (value > asn1DerMaxInputBytes) {
      throw const FormatException('ASN.1 length exceeds input limit.');
    }
    contentLength = value;
  }
  final contentStart = cursor;
  final contentEnd = contentStart + contentLength;
  if (contentEnd > limit) {
    throw const FormatException(
      'ASN.1 value extends past the end of its parent.',
    );
  }
  final tagLabel = _asn1TagLabel(tagClass, tagNumber);
  if (constructed) {
    final children = <Asn1Node>[];
    var childOffset = contentStart;
    while (childOffset < contentEnd) {
      final child = _parseAsn1Node(bytes, childOffset, contentEnd, depth + 1);
      children.add(child);
      childOffset += child.totalLength;
    }
    return Asn1Node(
      tagClass: tagClass,
      constructed: true,
      tagNumber: tagNumber,
      tagLabel: tagLabel,
      offset: offset,
      headerLength: contentStart - offset,
      contentLength: contentLength,
      detail: '',
      children: children,
    );
  }
  final content = bytes.sublist(contentStart, contentEnd);
  return Asn1Node(
    tagClass: tagClass,
    constructed: false,
    tagNumber: tagNumber,
    tagLabel: tagLabel,
    offset: offset,
    headerLength: contentStart - offset,
    contentLength: contentLength,
    detail: _decodeAsn1Primitive(tagClass, tagNumber, content),
    children: const [],
  );
}

void _validateAsn1Bytes(List<int> bytes) {
  if (bytes.length > asn1DerMaxInputBytes) {
    throw ArgumentError(
      'DER input must be at most $asn1DerMaxInputBytes bytes.',
    );
  }
  for (final byte in bytes) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('DER input bytes must be between 0 and 255.');
    }
  }
}

Asn1Node inspectDer(List<int> bytes) {
  _validateAsn1Bytes(bytes);
  if (bytes.isEmpty) {
    throw const FormatException('ASN.1 DER input is empty.');
  }
  final root = _parseAsn1Node(bytes, 0, bytes.length, 0);
  if (root.totalLength != bytes.length) {
    throw const FormatException('Trailing data after ASN.1 value.');
  }
  return root;
}

Uint8List parseDerHex(String input) {
  var cleaned = input.trim();
  if (cleaned.toLowerCase().startsWith('0x')) {
    cleaned = cleaned.substring(2);
  }
  cleaned = cleaned.replaceAll(RegExp(r'[\s:]'), '');
  if (cleaned.isEmpty) {
    throw const FormatException('DER hex input is required.');
  }
  if (cleaned.length.isOdd) {
    throw const FormatException('DER hex input must have an even length.');
  }
  if (cleaned.length > asn1DerMaxInputBytes * 2) {
    throw ArgumentError(
      'DER hex input must be at most ${asn1DerMaxInputBytes * 2} digits.',
    );
  }
  final bytes = Uint8List(cleaned.length ~/ 2);
  for (var i = 0; i < bytes.length; i++) {
    final value = int.tryParse(cleaned.substring(i * 2, i * 2 + 2), radix: 16);
    if (value == null) {
      throw const FormatException('DER hex input contains invalid characters.');
    }
    bytes[i] = value;
  }
  return bytes;
}

Uint8List parseDerBase64(String input) {
  if (input.length > asn1DerMaxInputBytes * 2 + 1000) {
    throw ArgumentError(
      'Base64 DER input is too long '
      '(maximum $asn1DerMaxInputBytes bytes).',
    );
  }
  var cleaned = input.trim();
  if (cleaned.isEmpty) {
    throw const FormatException('DER Base64 input is required.');
  }
  if (cleaned.contains('-----BEGIN') || cleaned.contains('-----END')) {
    cleaned = cleaned
        .split(RegExp(r'\r?\n'))
        .where((line) => !line.trimLeft().startsWith('-----'))
        .join('\n');
  }
  cleaned = cleaned.replaceAll(RegExp(r'\s+'), '');
  if (cleaned.isEmpty) {
    throw const FormatException('DER Base64 input is required.');
  }
  List<int> bytes;
  try {
    bytes = base64Decode(cleaned);
  } on FormatException {
    throw const FormatException('DER input is not valid Base64.');
  }
  if (bytes.length > asn1DerMaxInputBytes) {
    throw ArgumentError(
      'DER input must be at most $asn1DerMaxInputBytes bytes.',
    );
  }
  return Uint8List.fromList(bytes);
}

int countAsn1Nodes(Asn1Node node) {
  var count = 1;
  for (final child in node.children) {
    count += countAsn1Nodes(child);
  }
  return count;
}

int asn1TreeDepth(Asn1Node node) {
  var deepest = 0;
  for (final child in node.children) {
    final childDepth = 1 + asn1TreeDepth(child);
    if (childDepth > deepest) deepest = childDepth;
  }
  return deepest;
}

String formatAsn1Tree(Asn1Node node, {int depth = 0}) {
  final pad = '  ' * depth;
  final detail = node.detail.isEmpty ? '' : ' = ${node.detail}';
  final buffer = StringBuffer(
    '$pad${node.tagLabel} [${node.contentLength}]$detail @${node.offset}',
  );
  for (final child in node.children) {
    buffer.write('\n${formatAsn1Tree(child, depth: depth + 1)}');
  }
  return buffer.toString();
}

const String _sampleDerHex =
    '30490204075bcd150101ff050006092a864886f70d0101010c094465786f7220444552'
    '0404deadbeef0303006b3f170d3234303130313030303030305a300c06035504031305'
    '4465786f72';

class Asn1DerScreen extends StatefulWidget {
  const Asn1DerScreen({super.key});

  @override
  State<Asn1DerScreen> createState() => _Asn1DerScreenState();
}

class _Asn1DerScreenState extends State<Asn1DerScreen> {
  final _controller = TextEditingController(text: _sampleDerHex);
  bool _base64 = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Asn1Node? root;
    var error = '';
    try {
      final bytes = _base64
          ? parseDerBase64(_controller.text)
          : parseDerHex(_controller.text);
      root = inspectDer(bytes);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    final tree = root == null ? '' : formatAsn1Tree(root);
    final details = root == null
        ? ''
        : 'ASN.1 DER · ${root.totalLength} byte(s) · '
              '${countAsn1Nodes(root)} node(s) · '
              'depth ${asn1TreeDepth(root)}';
    final report = '$details\n$tree';
    return Scaffold(
      appBar: AppBar(title: const Text('ASN.1 DER Inspector')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Decode ASN.1 DER values from hex or Base64/PEM into a readable '
            'tag-length-value tree with integer, OID, string, bit string, and '
            'time decoding.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Hex')),
              ButtonSegment(value: true, label: Text('Base64')),
            ],
            selected: {_base64},
            onSelectionChanged: (selection) {
              setState(() => _base64 = selection.first);
            },
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 4,
            maxLines: 10,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: InputDecoration(
              labelText: _base64 ? 'DER input (Base64)' : 'DER input (Hex)',
              helperText: _base64
                  ? 'Base64 or PEM body containing a DER value.'
                  : 'Hex bytes; whitespace, colons, and 0x prefix are ignored.',
              alignLabelWithHint: true,
              border: const OutlineInputBorder(),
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
                          'ASN.1 tree',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: report),
                    ],
                  ),
                  if (details.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(details, style: theme.textTheme.bodySmall),
                  ],
                  const SizedBox(height: 8),
                  SelectableText(
                    tree,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 13,
                    ),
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
