import 'package:flutter/material.dart';

class HashCandidate {
  const HashCandidate({
    required this.algorithm,
    required this.bits,
    required this.description,
  });

  final String algorithm;
  final int bits;
  final String description;
}

const _hexCandidates = <int, List<HashCandidate>>{
  8: [
    HashCandidate(
      algorithm: 'CRC-32',
      bits: 32,
      description: '32-bit cyclic redundancy check checksum.',
    ),
    HashCandidate(
      algorithm: 'Adler-32',
      bits: 32,
      description: '32-bit Adler checksum.',
    ),
    HashCandidate(
      algorithm: 'FNV-1a (32-bit)',
      bits: 32,
      description: '32-bit Fowler–Noll–Vo non-cryptographic hash.',
    ),
  ],
  16: [
    HashCandidate(
      algorithm: 'CRC-64',
      bits: 64,
      description: '64-bit cyclic redundancy check checksum.',
    ),
    HashCandidate(
      algorithm: 'FNV-1a (64-bit)',
      bits: 64,
      description: '64-bit Fowler–Noll–Vo non-cryptographic hash.',
    ),
  ],
  32: [
    HashCandidate(
      algorithm: 'MD5',
      bits: 128,
      description: '128-bit MD5 hash.',
    ),
    HashCandidate(
      algorithm: 'MD4',
      bits: 128,
      description: '128-bit MD4 hash.',
    ),
    HashCandidate(
      algorithm: 'NTLM',
      bits: 128,
      description: 'Windows NTLM password hash (MD4-based).',
    ),
    HashCandidate(
      algorithm: 'RIPEMD-128',
      bits: 128,
      description: '128-bit RIPEMD hash.',
    ),
  ],
  40: [
    HashCandidate(
      algorithm: 'SHA-1',
      bits: 160,
      description: '160-bit SHA-1 hash.',
    ),
    HashCandidate(
      algorithm: 'RIPEMD-160',
      bits: 160,
      description: '160-bit RIPEMD hash.',
    ),
  ],
  48: [
    HashCandidate(
      algorithm: 'Tiger-192',
      bits: 192,
      description: '192-bit Tiger hash.',
    ),
  ],
  56: [
    HashCandidate(
      algorithm: 'SHA-224',
      bits: 224,
      description: '224-bit truncated SHA-2 hash.',
    ),
    HashCandidate(
      algorithm: 'SHA3-224',
      bits: 224,
      description: '224-bit SHA-3 hash.',
    ),
  ],
  64: [
    HashCandidate(
      algorithm: 'SHA-256',
      bits: 256,
      description: '256-bit SHA-2 hash.',
    ),
    HashCandidate(
      algorithm: 'SHA3-256',
      bits: 256,
      description: '256-bit SHA-3 hash.',
    ),
    HashCandidate(
      algorithm: 'Keccak-256',
      bits: 256,
      description: 'Original Keccak-256 hash (Ethereum-style).',
    ),
    HashCandidate(
      algorithm: 'BLAKE2s-256',
      bits: 256,
      description: '256-bit BLAKE2s hash.',
    ),
    HashCandidate(
      algorithm: 'SM3',
      bits: 256,
      description: 'Chinese SM3 cryptographic hash.',
    ),
  ],
  80: [
    HashCandidate(
      algorithm: 'RIPEMD-320',
      bits: 320,
      description: '320-bit RIPEMD hash.',
    ),
  ],
  96: [
    HashCandidate(
      algorithm: 'SHA-384',
      bits: 384,
      description: '384-bit truncated SHA-2 hash.',
    ),
    HashCandidate(
      algorithm: 'SHA3-384',
      bits: 384,
      description: '384-bit SHA-3 hash.',
    ),
  ],
  128: [
    HashCandidate(
      algorithm: 'SHA-512',
      bits: 512,
      description: '512-bit SHA-2 hash.',
    ),
    HashCandidate(
      algorithm: 'SHA3-512',
      bits: 512,
      description: '512-bit SHA-3 hash.',
    ),
    HashCandidate(
      algorithm: 'BLAKE2b-512',
      bits: 512,
      description: '512-bit BLAKE2b hash.',
    ),
    HashCandidate(
      algorithm: 'Whirlpool',
      bits: 512,
      description: '512-bit Whirlpool hash.',
    ),
  ],
};

const _cryptFormats = <String, HashCandidate>{
  r'$2a$': HashCandidate(
    algorithm: 'bcrypt',
    bits: 0,
    description: 'bcrypt password hash (2a variant).',
  ),
  r'$2b$': HashCandidate(
    algorithm: 'bcrypt',
    bits: 0,
    description: 'bcrypt password hash (2b variant).',
  ),
  r'$2y$': HashCandidate(
    algorithm: 'bcrypt',
    bits: 0,
    description: 'bcrypt password hash (2y variant).',
  ),
  r'$2$': HashCandidate(
    algorithm: 'bcrypt',
    bits: 0,
    description: 'bcrypt password hash (legacy variant).',
  ),
  r'$argon2id$': HashCandidate(
    algorithm: 'Argon2id',
    bits: 0,
    description: 'Argon2id password hash string.',
  ),
  r'$argon2i$': HashCandidate(
    algorithm: 'Argon2i',
    bits: 0,
    description: 'Argon2i password hash string.',
  ),
  r'$argon2d$': HashCandidate(
    algorithm: 'Argon2d',
    bits: 0,
    description: 'Argon2d password hash string.',
  ),
  r'$6$': HashCandidate(
    algorithm: 'SHA-512 crypt',
    bits: 512,
    description: 'Unix SHA-512 crypt password hash (\$6\$).',
  ),
  r'$5$': HashCandidate(
    algorithm: 'SHA-256 crypt',
    bits: 256,
    description: 'Unix SHA-256 crypt password hash (\$5\$).',
  ),
  r'$1$': HashCandidate(
    algorithm: 'MD5 crypt',
    bits: 128,
    description: 'Unix MD5 crypt password hash (\$1\$).',
  ),
  r'$apr1$': HashCandidate(
    algorithm: 'Apache APR1 MD5',
    bits: 128,
    description: 'Apache APR1 MD5 password hash.',
  ),
  'pbkdf2_sha256\$': HashCandidate(
    algorithm: 'Django PBKDF2-SHA256',
    bits: 256,
    description: 'Django PBKDF2-SHA256 password hash string.',
  ),
};

/// Identifies common hash algorithms from length, hex format, or crypt prefix.
List<HashCandidate> identifyHash(String input) {
  if (input.length > 1000) {
    throw ArgumentError('Hash input must be at most 1000 characters.');
  }
  final trimmed = input.trim();
  if (trimmed.isEmpty) {
    throw const FormatException('Hash input is required.');
  }
  final lower = trimmed.toLowerCase();
  for (final entry in _cryptFormats.entries) {
    if (lower.startsWith(entry.key.toLowerCase())) {
      return List<HashCandidate>.unmodifiable([entry.value]);
    }
  }
  var hex = trimmed;
  if (hex.startsWith('0x') || hex.startsWith('0X')) {
    hex = hex.substring(2);
  }
  if (hex.isEmpty) {
    throw const FormatException('Hex hash is required.');
  }
  if (!RegExp(r'^[0-9A-Fa-f]+$').hasMatch(hex)) {
    throw const FormatException(
      'Input is not a hex hash or recognized crypt format.',
    );
  }
  if (hex.length.isOdd) {
    throw const FormatException('Hex hash must have an even number of digits.');
  }
  final candidates = _hexCandidates[hex.length];
  return List<HashCandidate>.unmodifiable(candidates ?? const []);
}

class HashIdentifierScreen extends StatefulWidget {
  const HashIdentifierScreen({super.key});

  @override
  State<HashIdentifierScreen> createState() => _HashIdentifierScreenState();
}

class _HashIdentifierScreenState extends State<HashIdentifierScreen> {
  final _controller = TextEditingController(
    text: '5d41402abc4b2a76b9719d911017c592',
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var candidates = const <HashCandidate>[];
    var error = '';
    try {
      candidates = identifyHash(_controller.text);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Hash Identifier')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Identify possible hash algorithms from hex length or recognized '
            'password-hash formats such as bcrypt, Argon2, and Unix crypt.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 2,
            maxLines: 5,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: const InputDecoration(
              labelText: 'Hash or hash string',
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
                  Text(
                    'Possible hash types',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (candidates.isEmpty)
                    Text(
                      'No common hash format matched.',
                      style: theme.textTheme.bodySmall,
                    )
                  else
                    for (final candidate in candidates)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              candidate.bits > 0
                                  ? '${candidate.algorithm} (${candidate.bits}-bit)'
                                  : candidate.algorithm,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              candidate.description,
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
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
