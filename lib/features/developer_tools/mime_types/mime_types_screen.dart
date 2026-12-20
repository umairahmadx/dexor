import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class MimeTypeInfo {
  const MimeTypeInfo(this.type, this.description, this.extensions);

  final String type;
  final String description;
  final List<String> extensions;

  String get extensionLabel => extensions.isEmpty
      ? 'No standard extension'
      : extensions.map((extension) => '.$extension').join(', ');
}

const mimeTypes = <MimeTypeInfo>[
  MimeTypeInfo('application/json', 'JSON data', ['json']),
  MimeTypeInfo('application/ld+json', 'JSON-LD linked data', ['jsonld']),
  MimeTypeInfo('application/x-ndjson', 'Newline-delimited JSON', [
    'ndjson',
    'jsonl',
  ]),
  MimeTypeInfo('application/xml', 'XML document', ['xml']),
  MimeTypeInfo('application/atom+xml', 'Atom syndication feed', ['atom']),
  MimeTypeInfo('application/rss+xml', 'RSS syndication feed', ['rss']),
  MimeTypeInfo('text/html', 'HTML document', ['html', 'htm']),
  MimeTypeInfo('text/css', 'CSS stylesheet', ['css']),
  MimeTypeInfo('text/plain', 'Plain text', [
    'txt',
    'text',
    'conf',
    'log',
    'ini',
  ]),
  MimeTypeInfo('text/csv', 'Comma-separated values', ['csv']),
  MimeTypeInfo('text/markdown', 'Markdown document', ['md', 'markdown']),
  MimeTypeInfo('text/javascript', 'JavaScript source', ['js', 'mjs', 'cjs']),
  MimeTypeInfo('application/typescript', 'TypeScript source', ['ts']),
  MimeTypeInfo('application/yaml', 'YAML document', ['yaml', 'yml']),
  MimeTypeInfo('application/toml', 'TOML configuration', ['toml']),
  MimeTypeInfo('application/sql', 'SQL script', ['sql']),
  MimeTypeInfo('application/graphql', 'GraphQL document', ['graphql', 'gql']),
  MimeTypeInfo('application/x-sh', 'Shell script', ['sh', 'bash']),
  MimeTypeInfo('text/x-python', 'Python source', ['py', 'pyw']),
  MimeTypeInfo('text/x-c', 'C source', ['c', 'h']),
  MimeTypeInfo('text/x-c++', 'C++ source', ['cpp', 'cc', 'cxx', 'hpp', 'hxx']),
  MimeTypeInfo('text/x-java-source', 'Java source', ['java']),
  MimeTypeInfo('text/x-go', 'Go source', ['go']),
  MimeTypeInfo('text/x-rust', 'Rust source', ['rs']),
  MimeTypeInfo('application/x-httpd-php', 'PHP script', ['php']),
  MimeTypeInfo('application/x-ipynb+json', 'Jupyter notebook', ['ipynb']),
  MimeTypeInfo('application/pdf', 'PDF document', ['pdf']),
  MimeTypeInfo('application/rtf', 'Rich Text Format', ['rtf']),
  MimeTypeInfo('application/epub+zip', 'EPUB e-book', ['epub']),
  MimeTypeInfo('application/msword', 'Microsoft Word document', ['doc']),
  MimeTypeInfo(
    'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'Microsoft Word Open XML document',
    ['docx'],
  ),
  MimeTypeInfo('application/vnd.ms-excel', 'Microsoft Excel spreadsheet', [
    'xls',
  ]),
  MimeTypeInfo(
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    'Microsoft Excel Open XML spreadsheet',
    ['xlsx'],
  ),
  MimeTypeInfo(
    'application/vnd.ms-powerpoint',
    'Microsoft PowerPoint presentation',
    ['ppt'],
  ),
  MimeTypeInfo(
    'application/vnd.openxmlformats-officedocument.presentationml.presentation',
    'Microsoft PowerPoint Open XML presentation',
    ['pptx'],
  ),
  MimeTypeInfo('application/vnd.oasis.opendocument.text', 'OpenDocument text', [
    'odt',
  ]),
  MimeTypeInfo(
    'application/vnd.oasis.opendocument.spreadsheet',
    'OpenDocument spreadsheet',
    ['ods'],
  ),
  MimeTypeInfo(
    'application/vnd.oasis.opendocument.presentation',
    'OpenDocument presentation',
    ['odp'],
  ),
  MimeTypeInfo('application/zip', 'ZIP archive', ['zip']),
  MimeTypeInfo('application/gzip', 'Gzip compressed archive', ['gz', 'gzip']),
  MimeTypeInfo('application/x-tar', 'TAR archive', ['tar']),
  MimeTypeInfo('application/x-7z-compressed', '7-Zip archive', ['7z']),
  MimeTypeInfo('application/x-rar-compressed', 'RAR archive', ['rar']),
  MimeTypeInfo('application/x-bzip2', 'Bzip2 compressed archive', ['bz2']),
  MimeTypeInfo('application/x-xz', 'XZ compressed archive', ['xz']),
  MimeTypeInfo('application/java-archive', 'Java archive', ['jar']),
  MimeTypeInfo('application/vnd.android.package-archive', 'Android package', [
    'apk',
  ]),
  MimeTypeInfo('application/x-iso9660-image', 'ISO disc image', ['iso']),
  MimeTypeInfo('application/x-apple-diskimage', 'Apple disk image', ['dmg']),
  MimeTypeInfo('application/vnd.debian.binary-package', 'Debian package', [
    'deb',
  ]),
  MimeTypeInfo('application/x-rpm', 'RPM package', ['rpm']),
  MimeTypeInfo('application/x-msi', 'Windows Installer package', ['msi']),
  MimeTypeInfo('application/wasm', 'WebAssembly binary', ['wasm']),
  MimeTypeInfo('application/octet-stream', 'Generic binary data', [
    'bin',
    'exe',
    'dll',
    'dat',
    'class',
  ]),
  MimeTypeInfo(
    'application/x-www-form-urlencoded',
    'URL-encoded form data',
    [],
  ),
  MimeTypeInfo('multipart/form-data', 'Multipart form data', []),
  MimeTypeInfo('application/x-pem-file', 'PEM encoded key or certificate', [
    'pem',
  ]),
  MimeTypeInfo('application/x-x509-ca-cert', 'X.509 certificate', [
    'crt',
    'cer',
    'der',
  ]),
  MimeTypeInfo('application/pkcs12', 'PKCS#12 keystore', ['p12', 'pfx']),
  MimeTypeInfo('image/png', 'PNG image', ['png']),
  MimeTypeInfo('image/jpeg', 'JPEG image', ['jpg', 'jpeg', 'jpe']),
  MimeTypeInfo('image/gif', 'GIF image', ['gif']),
  MimeTypeInfo('image/webp', 'WebP image', ['webp']),
  MimeTypeInfo('image/svg+xml', 'SVG vector image', ['svg', 'svgz']),
  MimeTypeInfo('image/bmp', 'Bitmap image', ['bmp']),
  MimeTypeInfo('image/tiff', 'TIFF image', ['tif', 'tiff']),
  MimeTypeInfo('image/x-icon', 'ICO icon image', ['ico']),
  MimeTypeInfo('image/avif', 'AVIF image', ['avif']),
  MimeTypeInfo('image/heic', 'HEIC image', ['heic']),
  MimeTypeInfo('image/heif', 'HEIF image', ['heif']),
  MimeTypeInfo('audio/mpeg', 'MP3 audio', ['mp3']),
  MimeTypeInfo('audio/wav', 'WAV audio', ['wav']),
  MimeTypeInfo('audio/ogg', 'Ogg audio', ['ogg', 'oga', 'opus']),
  MimeTypeInfo('audio/flac', 'FLAC audio', ['flac']),
  MimeTypeInfo('audio/aac', 'AAC audio', ['aac']),
  MimeTypeInfo('audio/mp4', 'MP4 audio', ['m4a', 'm4b']),
  MimeTypeInfo('audio/webm', 'WebM audio', ['weba']),
  MimeTypeInfo('video/mp4', 'MP4 video', ['mp4', 'm4v']),
  MimeTypeInfo('video/mpeg', 'MPEG video', ['mpeg', 'mpg']),
  MimeTypeInfo('video/webm', 'WebM video', ['webm']),
  MimeTypeInfo('video/quicktime', 'QuickTime video', ['mov']),
  MimeTypeInfo('video/x-msvideo', 'AVI video', ['avi']),
  MimeTypeInfo('video/x-matroska', 'Matroska video', ['mkv']),
  MimeTypeInfo('video/ogg', 'Ogg video', ['ogv']),
  MimeTypeInfo('font/woff', 'WOFF font', ['woff']),
  MimeTypeInfo('font/woff2', 'WOFF2 font', ['woff2']),
  MimeTypeInfo('font/ttf', 'TrueType font', ['ttf']),
  MimeTypeInfo('font/otf', 'OpenType font', ['otf']),
  MimeTypeInfo('model/gltf+json', 'glTF 3D model', ['gltf']),
  MimeTypeInfo('model/gltf-binary', 'Binary glTF 3D model', ['glb']),
];

String _normalizeExtension(String input) =>
    input.trim().toLowerCase().replaceFirst(RegExp(r'^\.+'), '');

/// Finds the MIME type registered for a file extension (with or without `.`).
MimeTypeInfo? lookupMimeTypeForExtension(String extension) {
  final clean = _normalizeExtension(extension);
  if (clean.isEmpty) return null;
  for (final info in mimeTypes) {
    if (info.extensions.contains(clean)) return info;
  }
  return null;
}

/// Finds a MIME type entry by its exact media type, case-insensitively.
MimeTypeInfo? lookupMimeTypeForType(String type) {
  final clean = type.trim().toLowerCase();
  if (clean.isEmpty) return null;
  for (final info in mimeTypes) {
    if (info.type.toLowerCase() == clean) return info;
  }
  return null;
}

/// Filters MIME types by media type, description, or extension.
List<MimeTypeInfo> searchMimeTypes(String query) {
  final clean = query.trim().toLowerCase();
  if (clean.isEmpty) return List<MimeTypeInfo>.of(mimeTypes);
  return mimeTypes
      .where(
        (info) =>
            info.type.toLowerCase().contains(clean) ||
            info.description.toLowerCase().contains(clean) ||
            info.extensions.any(
              (extension) =>
                  extension.contains(clean) || '.$extension'.contains(clean),
            ),
      )
      .toList();
}

class MimeTypesScreen extends StatefulWidget {
  const MimeTypesScreen({super.key});

  @override
  State<MimeTypesScreen> createState() => _MimeTypesScreenState();
}

class _MimeTypesScreenState extends State<MimeTypesScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final results = searchMimeTypes(_query);
    return Scaffold(
      appBar: AppBar(title: const Text('MIME Type Lookup')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              onChanged: (value) => setState(() => _query = value),
              decoration: const InputDecoration(
                labelText: 'Search MIME type, extension, or description',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
            ),
          ),
          Expanded(
            child: results.isEmpty
                ? Center(
                    child: Text(
                      'No MIME types match "${_query.trim()}".',
                      style: theme.textTheme.bodyMedium,
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                    itemCount: results.length,
                    itemBuilder: (context, index) {
                      final info = results[index];
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: SelectableText(
                                      info.type,
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                            fontFamily: 'monospace',
                                          ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  CopyButton(text: info.type, label: 'Copy'),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                info.description,
                                style: theme.textTheme.bodyMedium,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                info.extensionLabel,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          ToolStatusBar(
            info: [
              '${results.length} MIME type(s)',
              if (_query.trim().isNotEmpty) 'Filtered',
              '${mimeTypes.length} total',
            ],
          ),
        ],
      ),
    );
  }
}
