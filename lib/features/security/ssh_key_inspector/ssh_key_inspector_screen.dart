import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const _supportedKeyTypes = <String>[
  'ssh-rsa',
  'rsa-sha2-256',
  'rsa-sha2-512',
  'ssh-dss',
  'ssh-ed25519',
  'ecdsa-sha2-nistp256',
  'ecdsa-sha2-nistp384',
  'ecdsa-sha2-nistp521',
];

final _keyTypePattern = RegExp(
  r'(?:^|\s)(ssh-rsa|rsa-sha2-256|rsa-sha2-512|ssh-dss|ssh-ed25519|ecdsa-sha2-nistp(?:256|384|521))(?=\s|$)',
);

class SshPublicKeyInfo {
  const SshPublicKeyInfo({
    required this.keyType,
    required this.blob,
    required this.comment,
    required this.bitLength,
    required this.sha256Fingerprint,
    required this.md5Fingerprint,
    this.curve,
  });

  final String keyType;
  final Uint8List blob;
  final String comment;
  final int bitLength;
  final String sha256Fingerprint;
  final String md5Fingerprint;
  final String? curve;

  String get displayType {
    if (keyType.startsWith('ecdsa-')) return 'ECDSA ($curve)';
    return switch (keyType) {
      'ssh-ed25519' => 'Ed25519',
      'ssh-rsa' || 'rsa-sha2-256' || 'rsa-sha2-512' => 'RSA',
      'ssh-dss' => 'DSA',
      _ => keyType,
    };
  }

  String get report {
    final buffer = StringBuffer()
      ..writeln('Algorithm: $keyType')
      ..writeln('Type: $displayType')
      ..writeln('Bits: $bitLength');
    if (curve != null) buffer.writeln('Curve: $curve');
    if (comment.isNotEmpty) buffer.writeln('Comment: $comment');
    buffer
      ..writeln('SHA256: $sha256Fingerprint')
      ..writeln('MD5: $md5Fingerprint');
    return buffer.toString().trimRight();
  }
}

class _SshReader {
  _SshReader(this.bytes);

  final Uint8List bytes;
  int offset = 0;

  Uint8List readBytes() {
    if (offset + 4 > bytes.length) {
      throw const FormatException('Truncated SSH key data.');
    }
    final length =
        (bytes[offset] << 24) |
        (bytes[offset + 1] << 16) |
        (bytes[offset + 2] << 8) |
        bytes[offset + 3];
    offset += 4;
    if (length < 0 || offset + length > bytes.length) {
      throw const FormatException('Truncated SSH key field.');
    }
    final value = bytes.sublist(offset, offset + length);
    offset += length;
    return value;
  }

  String readString() => String.fromCharCodes(readBytes());

  void ensureEnd() {
    if (offset != bytes.length) {
      throw const FormatException('Unexpected trailing data in SSH key blob.');
    }
  }
}

int _mpintBitLength(Uint8List bytes) {
  var start = 0;
  while (start < bytes.length && bytes[start] == 0) {
    start++;
  }
  if (start == bytes.length) return 0;
  return (bytes.length - start - 1) * 8 + bytes[start].bitLength;
}

String sshSha256Fingerprint(Uint8List blob) {
  final digest = sha256.convert(blob).bytes;
  final encoded = base64.encode(digest).replaceAll('=', '');
  return 'SHA256:$encoded';
}

String sshMd5Fingerprint(Uint8List blob) {
  final digest = md5.convert(blob).bytes;
  return digest.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join(':');
}

/// Parses an OpenSSH public key line and computes its fingerprints.
SshPublicKeyInfo parseSshPublicKey(String input) {
  final lines = input.split(RegExp(r'\r?\n'));
  String? line;
  for (final candidate in lines) {
    final trimmed = candidate.trim();
    if (trimmed.isEmpty || trimmed.startsWith('#')) continue;
    line = trimmed;
    break;
  }
  if (line == null) {
    throw const FormatException('Enter an OpenSSH public key.');
  }
  if (line.contains('BEGIN SSH2 PUBLIC KEY') ||
      line.contains('BEGIN OPENSSH PRIVATE KEY')) {
    throw const FormatException(
      'Paste a single-line OpenSSH public key (ssh-rsa, ssh-ed25519, or ecdsa).',
    );
  }
  final match = _keyTypePattern.firstMatch(line);
  if (match == null) {
    throw FormatException(
      'Unsupported SSH key type. Supported: ${_supportedKeyTypes.join(', ')}.',
    );
  }
  final declaredType = match.group(1)!;
  final remainder = line.substring(match.end).trim();
  if (remainder.isEmpty) {
    throw const FormatException('Missing Base64 key data.');
  }
  final fields = remainder.split(RegExp(r'\s+'));
  final base64Data = fields.first;
  final comment = fields.length > 1 ? fields.sublist(1).join(' ') : '';
  Uint8List blob;
  try {
    blob = base64.decode(base64Data);
  } on FormatException {
    throw const FormatException('Key data is not valid Base64.');
  }
  if (blob.isEmpty) {
    throw const FormatException('Key data is empty.');
  }
  final reader = _SshReader(blob);
  final algorithm = reader.readString();
  final expectedBlobType = declaredType.startsWith('rsa-sha2-')
      ? 'ssh-rsa'
      : declaredType;
  if (algorithm != expectedBlobType) {
    throw FormatException(
      'Key type "$declaredType" does not match key blob algorithm "$algorithm".',
    );
  }

  String? curve;
  late int bitLength;
  switch (expectedBlobType) {
    case 'ssh-rsa':
      final exponent = reader.readBytes();
      final modulus = reader.readBytes();
      if (exponent.isEmpty || modulus.isEmpty) {
        throw const FormatException('SSH RSA key data is incomplete.');
      }
      bitLength = _mpintBitLength(modulus);
      if (bitLength < 512) {
        throw const FormatException('SSH RSA key is unexpectedly small.');
      }
    case 'ssh-dss':
      final p = reader.readBytes();
      reader.readBytes(); // q
      reader.readBytes(); // g
      reader.readBytes(); // y
      if (p.isEmpty) {
        throw const FormatException('SSH DSA key data is incomplete.');
      }
      bitLength = _mpintBitLength(p);
    case 'ssh-ed25519':
      final key = reader.readBytes();
      if (key.length != 32) {
        throw const FormatException('Ed25519 public keys must be 32 bytes.');
      }
      bitLength = 256;
    case 'ecdsa-sha2-nistp256':
    case 'ecdsa-sha2-nistp384':
    case 'ecdsa-sha2-nistp521':
      curve = reader.readString();
      final expectedCurve = expectedBlobType.substring('ecdsa-sha2-'.length);
      if (curve != expectedCurve) {
        throw FormatException(
          'ECDSA key type expects curve "$expectedCurve" but blob declares "$curve".',
        );
      }
      bitLength = switch (curve) {
        'nistp256' => 256,
        'nistp384' => 384,
        'nistp521' => 521,
        _ => throw FormatException('Unsupported ECDSA curve "$curve".'),
      };
      final point = reader.readBytes();
      final expectedPointLength = bitLength == 521
          ? 133
          : (bitLength ~/ 8) * 2 + 1;
      if (point.length != expectedPointLength || point.first != 0x04) {
        throw const FormatException('ECDSA public key point is invalid.');
      }
    default:
      throw FormatException('Unsupported SSH key type "$expectedBlobType".');
  }
  reader.ensureEnd();

  return SshPublicKeyInfo(
    keyType: declaredType,
    blob: blob,
    comment: comment,
    bitLength: bitLength,
    curve: curve,
    sha256Fingerprint: sshSha256Fingerprint(blob),
    md5Fingerprint: sshMd5Fingerprint(blob),
  );
}

class SshKeyInspectorScreen extends StatefulWidget {
  const SshKeyInspectorScreen({super.key});

  @override
  State<SshKeyInspectorScreen> createState() => _SshKeyInspectorScreenState();
}

class _SshKeyInspectorScreenState extends State<SshKeyInspectorScreen> {
  String _input = '';
  SshPublicKeyInfo? _info;
  String _error = '';

  void _inspect() {
    if (_input.trim().isEmpty) {
      setState(() {
        _info = null;
        _error = '';
      });
      return;
    }
    try {
      final info = parseSshPublicKey(_input);
      setState(() {
        _info = info;
        _error = '';
      });
    } catch (error) {
      setState(() {
        _info = null;
        _error = error is FormatException ? error.message : 'Error: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final report = _info?.report ?? '';
    return Scaffold(
      appBar: AppBar(
        title: const Text('SSH Public Key Inspector'),
        actions: [
          if (report.isNotEmpty) CopyButton(text: report, label: 'Copy report'),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SplitPane(
              left: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'OpenSSH public key',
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
                          _inspect();
                        },
                        hint:
                            'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAI... user@example.com',
                        minLines: 5,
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
                        'Key details',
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
                        initialValue: report,
                        onChanged: (_) {},
                        readOnly: true,
                        hint: 'Algorithm, bit size, comment, and fingerprints',
                        minLines: 5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          ToolStatusBar(
            info: [
              if (_error.isNotEmpty) 'Invalid key',
              if (_info != null) 'Valid key',
              if (_info != null) '${_info!.bitLength} bits',
              if (_info != null) _info!.keyType,
              '${_input.trim().length} chars',
            ],
          ),
        ],
      ),
    );
  }
}
