import 'package:flutter/material.dart';

class TlsCipherSuite {
  const TlsCipherSuite({
    required this.id,
    required this.name,
    required this.protocol,
    required this.keyExchange,
    required this.encryption,
    required this.bits,
    required this.aead,
    this.deprecated = false,
  });

  final int id;
  final String name;
  final String protocol;
  final String keyExchange;
  final String encryption;
  final int bits;
  final bool aead;
  final bool deprecated;

  String get hexId => '0x${id.toRadixString(16).padLeft(4, '0').toUpperCase()}';

  String get searchText =>
      '$hexId $id $name $protocol $keyExchange $encryption $bits '
              '${aead ? 'aead' : 'cbc'} ${deprecated ? 'deprecated legacy' : 'current'}'
          .toLowerCase();
}

const tlsCipherSuites = <TlsCipherSuite>[
  TlsCipherSuite(
    id: 0x1301,
    name: 'TLS_AES_128_GCM_SHA256',
    protocol: 'TLS 1.3',
    keyExchange: 'TLS 1.3',
    encryption: 'AES-128-GCM',
    bits: 128,
    aead: true,
  ),
  TlsCipherSuite(
    id: 0x1302,
    name: 'TLS_AES_256_GCM_SHA384',
    protocol: 'TLS 1.3',
    keyExchange: 'TLS 1.3',
    encryption: 'AES-256-GCM',
    bits: 256,
    aead: true,
  ),
  TlsCipherSuite(
    id: 0x1303,
    name: 'TLS_CHACHA20_POLY1305_SHA256',
    protocol: 'TLS 1.3',
    keyExchange: 'TLS 1.3',
    encryption: 'ChaCha20-Poly1305',
    bits: 256,
    aead: true,
  ),
  TlsCipherSuite(
    id: 0x1304,
    name: 'TLS_AES_128_CCM_SHA256',
    protocol: 'TLS 1.3',
    keyExchange: 'TLS 1.3',
    encryption: 'AES-128-CCM',
    bits: 128,
    aead: true,
  ),
  TlsCipherSuite(
    id: 0x1305,
    name: 'TLS_AES_128_CCM_8_SHA256',
    protocol: 'TLS 1.3',
    keyExchange: 'TLS 1.3',
    encryption: 'AES-128-CCM-8',
    bits: 128,
    aead: true,
  ),
  TlsCipherSuite(
    id: 0xC02B,
    name: 'TLS_ECDHE_ECDSA_WITH_AES_128_GCM_SHA256',
    protocol: 'TLS 1.2',
    keyExchange: 'ECDHE-ECDSA',
    encryption: 'AES-128-GCM',
    bits: 128,
    aead: true,
  ),
  TlsCipherSuite(
    id: 0xC02C,
    name: 'TLS_ECDHE_ECDSA_WITH_AES_256_GCM_SHA384',
    protocol: 'TLS 1.2',
    keyExchange: 'ECDHE-ECDSA',
    encryption: 'AES-256-GCM',
    bits: 256,
    aead: true,
  ),
  TlsCipherSuite(
    id: 0xC02F,
    name: 'TLS_ECDHE_RSA_WITH_AES_128_GCM_SHA256',
    protocol: 'TLS 1.2',
    keyExchange: 'ECDHE-RSA',
    encryption: 'AES-128-GCM',
    bits: 128,
    aead: true,
  ),
  TlsCipherSuite(
    id: 0xC030,
    name: 'TLS_ECDHE_RSA_WITH_AES_256_GCM_SHA384',
    protocol: 'TLS 1.2',
    keyExchange: 'ECDHE-RSA',
    encryption: 'AES-256-GCM',
    bits: 256,
    aead: true,
  ),
  TlsCipherSuite(
    id: 0xCCA8,
    name: 'TLS_ECDHE_RSA_WITH_CHACHA20_POLY1305_SHA256',
    protocol: 'TLS 1.2',
    keyExchange: 'ECDHE-RSA',
    encryption: 'ChaCha20-Poly1305',
    bits: 256,
    aead: true,
  ),
  TlsCipherSuite(
    id: 0xCCA9,
    name: 'TLS_ECDHE_ECDSA_WITH_CHACHA20_POLY1305_SHA256',
    protocol: 'TLS 1.2',
    keyExchange: 'ECDHE-ECDSA',
    encryption: 'ChaCha20-Poly1305',
    bits: 256,
    aead: true,
  ),
  TlsCipherSuite(
    id: 0xC023,
    name: 'TLS_ECDHE_ECDSA_WITH_AES_128_CBC_SHA256',
    protocol: 'TLS 1.2',
    keyExchange: 'ECDHE-ECDSA',
    encryption: 'AES-128-CBC',
    bits: 128,
    aead: false,
  ),
  TlsCipherSuite(
    id: 0xC027,
    name: 'TLS_ECDHE_RSA_WITH_AES_128_CBC_SHA256',
    protocol: 'TLS 1.2',
    keyExchange: 'ECDHE-RSA',
    encryption: 'AES-128-CBC',
    bits: 128,
    aead: false,
  ),
  TlsCipherSuite(
    id: 0xC013,
    name: 'TLS_ECDHE_RSA_WITH_AES_128_CBC_SHA',
    protocol: 'TLS 1.2',
    keyExchange: 'ECDHE-RSA',
    encryption: 'AES-128-CBC',
    bits: 128,
    aead: false,
  ),
  TlsCipherSuite(
    id: 0xC014,
    name: 'TLS_ECDHE_RSA_WITH_AES_256_CBC_SHA',
    protocol: 'TLS 1.2',
    keyExchange: 'ECDHE-RSA',
    encryption: 'AES-256-CBC',
    bits: 256,
    aead: false,
  ),
  TlsCipherSuite(
    id: 0xC009,
    name: 'TLS_ECDHE_ECDSA_WITH_AES_128_CBC_SHA',
    protocol: 'TLS 1.2',
    keyExchange: 'ECDHE-ECDSA',
    encryption: 'AES-128-CBC',
    bits: 128,
    aead: false,
  ),
  TlsCipherSuite(
    id: 0xC00A,
    name: 'TLS_ECDHE_ECDSA_WITH_AES_256_CBC_SHA',
    protocol: 'TLS 1.2',
    keyExchange: 'ECDHE-ECDSA',
    encryption: 'AES-256-CBC',
    bits: 256,
    aead: false,
  ),
  TlsCipherSuite(
    id: 0x009E,
    name: 'TLS_DHE_RSA_WITH_AES_128_GCM_SHA256',
    protocol: 'TLS 1.2',
    keyExchange: 'DHE-RSA',
    encryption: 'AES-128-GCM',
    bits: 128,
    aead: true,
  ),
  TlsCipherSuite(
    id: 0x009F,
    name: 'TLS_DHE_RSA_WITH_AES_256_GCM_SHA384',
    protocol: 'TLS 1.2',
    keyExchange: 'DHE-RSA',
    encryption: 'AES-256-GCM',
    bits: 256,
    aead: true,
  ),
  TlsCipherSuite(
    id: 0xCCAA,
    name: 'TLS_DHE_RSA_WITH_CHACHA20_POLY1305_SHA256',
    protocol: 'TLS 1.2',
    keyExchange: 'DHE-RSA',
    encryption: 'ChaCha20-Poly1305',
    bits: 256,
    aead: true,
  ),
  TlsCipherSuite(
    id: 0x003C,
    name: 'TLS_RSA_WITH_AES_128_CBC_SHA256',
    protocol: 'TLS 1.2',
    keyExchange: 'RSA',
    encryption: 'AES-128-CBC',
    bits: 128,
    aead: false,
    deprecated: true,
  ),
  TlsCipherSuite(
    id: 0x003D,
    name: 'TLS_RSA_WITH_AES_256_CBC_SHA256',
    protocol: 'TLS 1.2',
    keyExchange: 'RSA',
    encryption: 'AES-256-CBC',
    bits: 256,
    aead: false,
    deprecated: true,
  ),
  TlsCipherSuite(
    id: 0x002F,
    name: 'TLS_RSA_WITH_AES_128_CBC_SHA',
    protocol: 'TLS 1.0-1.2',
    keyExchange: 'RSA',
    encryption: 'AES-128-CBC',
    bits: 128,
    aead: false,
    deprecated: true,
  ),
  TlsCipherSuite(
    id: 0x0035,
    name: 'TLS_RSA_WITH_AES_256_CBC_SHA',
    protocol: 'TLS 1.0-1.2',
    keyExchange: 'RSA',
    encryption: 'AES-256-CBC',
    bits: 256,
    aead: false,
    deprecated: true,
  ),
  TlsCipherSuite(
    id: 0x000A,
    name: 'TLS_RSA_WITH_3DES_EDE_CBC_SHA',
    protocol: 'TLS 1.0-1.2',
    keyExchange: 'RSA',
    encryption: '3DES-EDE-CBC',
    bits: 112,
    aead: false,
    deprecated: true,
  ),
  TlsCipherSuite(
    id: 0x0005,
    name: 'TLS_RSA_WITH_RC4_128_SHA',
    protocol: 'SSL 3.0-TLS 1.2',
    keyExchange: 'RSA',
    encryption: 'RC4-128',
    bits: 128,
    aead: false,
    deprecated: true,
  ),
  TlsCipherSuite(
    id: 0x0004,
    name: 'TLS_RSA_WITH_RC4_128_MD5',
    protocol: 'SSL 3.0-TLS 1.2',
    keyExchange: 'RSA',
    encryption: 'RC4-128',
    bits: 128,
    aead: false,
    deprecated: true,
  ),
];

TlsCipherSuite? tlsCipherSuiteById(int id) {
  for (final suite in tlsCipherSuites) {
    if (suite.id == id) return suite;
  }
  return null;
}

List<TlsCipherSuite> searchTlsCipherSuites(String query) {
  final normalized = query.trim().toLowerCase();
  if (normalized.isEmpty) {
    return List<TlsCipherSuite>.of(tlsCipherSuites);
  }
  final tokens = normalized
      .split(RegExp(r'\s+'))
      .where((token) => token.isNotEmpty)
      .toList();
  return tlsCipherSuites
      .where(
        (suite) => tokens.every((token) => suite.searchText.contains(token)),
      )
      .toList();
}

class TlsCipherScreen extends StatefulWidget {
  const TlsCipherScreen({super.key});

  @override
  State<TlsCipherScreen> createState() => _TlsCipherScreenState();
}

class _TlsCipherScreenState extends State<TlsCipherScreen> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final results = searchTlsCipherSuites(_searchController.text);
    return Scaffold(
      appBar: AppBar(title: const Text('TLS Cipher Suite Lookup')),
      body: ListView(
        controller: _scrollController,
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Search common TLS cipher suites by hex ID, name, protocol, key '
            'exchange, cipher, or legacy status.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Cipher suite search',
              hintText: '0x1301, ECDHE, AES, GCM, chacha, deprecated',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Cipher suites',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${results.length} of ${tlsCipherSuites.length} suite(s)',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          if (results.isEmpty)
            Text(
              'No cipher suites match your search.',
              style: theme.textTheme.bodyMedium,
            )
          else
            for (final suite in results) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              suite.name,
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            suite.hexId,
                            style: const TextStyle(fontFamily: 'monospace'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${suite.protocol} | ${suite.keyExchange} | '
                        '${suite.encryption} | ${suite.bits}-bit'
                        '${suite.aead ? ' | AEAD' : ''}',
                        style: theme.textTheme.bodySmall,
                      ),
                      if (suite.deprecated) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Deprecated / legacy',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.error,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
        ],
      ),
    );
  }
}
