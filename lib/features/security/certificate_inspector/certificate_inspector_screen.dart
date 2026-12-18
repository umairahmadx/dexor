import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class CertificateInspectorScreen extends StatefulWidget {
  const CertificateInspectorScreen({super.key});

  @override
  State<CertificateInspectorScreen> createState() =>
      _CertificateInspectorScreenState();
}

class _Field {
  const _Field(this.label, this.value);
  final String label;
  final String value;
}

class _CertResult {
  _CertResult({
    required this.length,
    required this.fields,
    required this.oids,
    this.error,
  });
  final int length;
  final List<_Field> fields;
  final List<String> oids;
  final String? error;

  String toSummary() {
    final buf = StringBuffer();
    buf.writeln('Certificate length: $length bytes');
    buf.writeln('Fields: ${fields.length}, OIDs: ${oids.length}');
    if (error != null) buf.writeln('Note: $error');
    buf.writeln('---');
    for (final f in fields) {
      buf.writeln('${f.label}: ${f.value}');
    }
    if (oids.isNotEmpty) {
      buf.writeln('---');
      for (final o in oids) {
        buf.writeln('OID: $o');
      }
    }
    return buf.toString();
  }
}

String _oidName(String oid) {
  const map = <String, String>{
    '2.5.4.3': 'CN',
    '2.5.4.6': 'C',
    '2.5.4.7': 'L',
    '2.5.4.8': 'ST',
    '2.5.4.10': 'O',
    '2.5.4.11': 'OU',
    '2.5.4.5': 'serialNumber',
    '2.5.4.97': 'organizationIdentifier',
    '1.2.840.113549.1.9.1': 'email',
    '1.2.840.113549.1.1.1': 'RSA',
    '1.2.840.113549.1.1.5': 'SHA-1+RSA',
    '1.2.840.113549.1.1.11': 'SHA-256+RSA',
    '1.2.840.113549.1.1.12': 'SHA-384+RSA',
    '1.2.840.113549.1.1.13': 'SHA-512+RSA',
    '1.2.840.10045.4.3.2': 'SHA-256+ECDSA',
    '1.2.840.10045.4.3.3': 'SHA-384+ECDSA',
    '1.2.840.10045.4.3.4': 'SHA-512+ECDSA',
    '1.2.840.10040.4.3': 'SHA-1+ECDSA',
    '1.3.14.3.2.26': 'SHA-1',
    '2.16.840.1.101.3.4.2.1': 'SHA-256',
    '2.16.840.1.101.3.4.2.2': 'SHA-384',
    '2.16.840.1.101.3.4.2.3': 'SHA-512',
    '2.5.29.14': 'SubjectKeyIdentifier',
    '2.5.29.15': 'KeyUsage',
    '2.5.29.17': 'SAN',
    '2.5.29.19': 'BasicConstraints',
    '2.5.29.35': 'AuthorityKeyIdentifier',
  };
  return map[oid] ?? oid;
}

bool _isStringTag(int tag) {
  final t = tag & 0x1f;
  return t == 0x0c || // UTF8String
      t == 0x12 || // NumericString
      t == 0x13 || // PrintableString
      t == 0x14 || // T61String
      t == 0x16 || // IA5String
      t == 0x1a || // VisibleString
      t == 0x1e || // BMPString
      t == 0x17 || // UTCTime
      t == 0x18; // GeneralizedTime
}

String _stringTagLabel(int tagNumber) {
  switch (tagNumber) {
    case 0x0c:
      return 'UTF8String';
    case 0x12:
      return 'NumericString';
    case 0x13:
      return 'PrintableString';
    case 0x14:
      return 'T61String';
    case 0x16:
      return 'IA5String';
    case 0x1a:
      return 'VisibleString';
    case 0x1e:
      return 'BMPString';
    case 0x17:
      return 'UTCTime';
    case 0x18:
      return 'GeneralizedTime';
    default:
      return 'String';
  }
}

String _decodeString(int tagNumber, Uint8List b) {
  switch (tagNumber) {
    case 0x0c: // UTF8String
      return utf8.decode(b, allowMalformed: true);
    case 0x1e: // BMPString (UTF-16BE)
      final units = <int>[];
      for (var i = 0; i + 1 < b.length; i += 2) {
        units.add((b[i] << 8) | b[i + 1]);
      }
      return String.fromCharCodes(units);
    default:
      return String.fromCharCodes(b);
  }
}

String _decodeOid(Uint8List b) {
  if (b.isEmpty) return '';
  final parts = <int>[];
  final first = b[0];
  parts.add(first ~/ 40);
  parts.add(first % 40);
  var value = 0;
  for (var i = 1; i < b.length; i++) {
    final byte = b[i];
    value = (value << 7) | (byte & 0x7f);
    if ((byte & 0x80) == 0) {
      parts.add(value);
      value = 0;
    }
  }
  return parts.join('.');
}

class _Tlv {
  _Tlv(this.tag, this.constructed, this.content, this.totalLen);
  final int tag;
  final bool constructed;
  final Uint8List content;
  final int totalLen;
}

_Tlv? _readTlv(Uint8List data, int offset) {
  if (offset >= data.length) return null;
  final tag = data[offset];
  final constructed = (tag & 0x20) != 0;
  var pos = offset + 1;
  var len = data[pos++];
  if (len & 0x80 != 0) {
    final numBytes = len & 0x7f;
    len = 0;
    for (var k = 0; k < numBytes; k++) {
      len = (len << 8) | data[pos++];
    }
  }
  if (pos + len > data.length) return null;
  final content = data.sublist(pos, pos + len);
  return _Tlv(tag, constructed, content, pos - offset + len);
}

void _visit(_Tlv tlv, List<_Field> fields, List<String> oids) {
  if (tlv.constructed) {
    var off = 0;
    _Tlv? prevOid;
    while (off < tlv.content.length) {
      final child = _readTlv(tlv.content, off);
      if (child == null) break;
      off += child.totalLen;
      if (child.tag == 0x06) {
        // OBJECT IDENTIFIER
        final oid = _decodeOid(child.content);
        oids.add(oid);
        prevOid = child;
      } else if (prevOid != null && _isStringTag(child.tag)) {
        fields.add(
          _Field(
            _oidName(_decodeOid(prevOid.content)),
            _decodeString(child.tag & 0x1f, child.content),
          ),
        );
        prevOid = null;
      } else {
        prevOid = null;
        _visit(child, fields, oids);
      }
    }
  } else {
    final t = tlv.tag & 0x1f;
    if (tlv.tag == 0x06) {
      oids.add(_decodeOid(tlv.content));
    } else if (_isStringTag(tlv.tag)) {
      fields.add(_Field(_stringTagLabel(t), _decodeString(t, tlv.content)));
    } else if (tlv.tag == 0x04) {
      // OCTET STRING: often wraps nested DER (e.g. extensions).
      var off = 0;
      while (off < tlv.content.length) {
        final child = _readTlv(tlv.content, off);
        if (child == null) break;
        off += child.totalLen;
        _visit(child, fields, oids);
      }
    }
  }
}

_CertResult _parse(Uint8List bytes) {
  final fields = <_Field>[];
  final oids = <String>[];
  String? error;
  try {
    final top = _readTlv(bytes, 0);
    if (top == null) {
      error = 'Could not read top-level TLV.';
    } else {
      _visit(top, fields, oids);
    }
  } catch (e) {
    error = 'Parsed partially: $e';
  }
  return _CertResult(
    length: bytes.length,
    fields: fields,
    oids: oids,
    error: error,
  );
}

Uint8List _decodeInput(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return Uint8List(0);

  // PEM certificate.
  if (trimmed.toUpperCase().contains('-----BEGIN')) {
    final body = trimmed
        .split('\n')
        .where((l) => !l.startsWith('-----'))
        .join()
        .replaceAll(RegExp(r'\s+'), '');
    return Uint8List.fromList(base64Decode(body));
  }

  // Hex.
  final hexCandidate = trimmed.replaceAll(RegExp(r'\s+'), '');
  if (RegExp(r'^[0-9a-fA-F]+$').hasMatch(hexCandidate) &&
      hexCandidate.length.isEven) {
    final bytes = <int>[];
    for (var i = 0; i < hexCandidate.length; i += 2) {
      bytes.add(int.parse(hexCandidate.substring(i, i + 2), radix: 16));
    }
    return Uint8List.fromList(bytes);
  }

  // Fallback to base64.
  final b64 = hexCandidate;
  return Uint8List.fromList(base64Decode(b64));
}

class _CertificateInspectorScreenState
    extends State<CertificateInspectorScreen> {
  String _input = '';
  _CertResult _result = _CertResult(
    length: 0,
    fields: const [],
    oids: const [],
  );

  void _inspect() {
    try {
      final bytes = _decodeInput(_input);
      if (bytes.isEmpty) {
        setState(
          () => _result = _CertResult(
            length: 0,
            fields: const [],
            oids: const [],
          ),
        );
        return;
      }
      setState(() => _result = _parse(bytes));
    } catch (e) {
      setState(
        () => _result = _CertResult(
          length: 0,
          fields: const [],
          oids: const [],
          error: 'Could not parse certificate: $e',
        ),
      );
    }
  }

  Widget _resultRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: SelectableText.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$label: ',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            TextSpan(text: value),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Certificate Inspector'),
        actions: [
          if (_result.length > 0)
            CopyButton(text: _result.toSummary(), label: 'Copy'),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SplitPane(
              left: Padding(
                padding: const EdgeInsets.all(12),
                child: ThemedCodeEditor(
                  initialValue: _input,
                  onChanged: (value) {
                    _input = value;
                    _inspect();
                  },
                  hint: 'Paste PEM certificate or DER hex...',
                  minLines: 5,
                ),
              ),
              right: SingleChildScrollView(
                padding: const EdgeInsets.all(12),
                child: _result.length == 0
                    ? const Center(
                        child: Text('Paste a certificate to inspect.'),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_result.error != null)
                            _resultRow('Note', _result.error!),
                          _resultRow('Cert length', '${_result.length} bytes'),
                          const Divider(),
                          for (final f in _result.fields)
                            _resultRow(f.label, f.value),
                          if (_result.oids.isNotEmpty) const Divider(),
                          for (final o in _result.oids)
                            _resultRow('OID', _oidName(o)),
                        ],
                      ),
              ),
            ),
          ),
          ToolStatusBar(
            info: [
              '${_result.length} bytes',
              '${_result.fields.length} fields',
            ],
          ),
        ],
      ),
    );
  }
}
