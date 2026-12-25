import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const int psdMaxInputBytes = 1000000;
const int psdMaxBase64Characters = 2000000;

const Map<int, String> _psdColorModeNames = {
  0: 'Bitmap',
  1: 'Grayscale',
  2: 'Indexed',
  3: 'RGB',
  4: 'CMYK',
  7: 'Multichannel',
  8: 'Duotone',
  9: 'Lab',
};

const Map<int, String> _psdResourceNames = {
  1005: 'Resolution Info',
  1006: 'Alpha Channel Names',
  1007: 'Display Info',
  1024: 'IPTC-NAA',
  1028: 'Print Flags',
  1032: 'Print Flags Info',
  1036: 'Thumbnail Resource',
  1039: 'ICC Profile',
  1045: 'Alpha Identifiers',
  1050: 'Slices',
  1053: 'Version Info',
  1057: 'Color Samplers',
  1060: 'XMP Metadata',
  1061: 'Caption Digest',
  1080: 'Print Information',
  1082: 'Print Style',
  1083: 'Mac NSPrintInfo',
  1084: 'Windows DEVMODE',
  1086: 'Auto Save File Path',
  1087: 'Auto Save Format',
};

const Map<int, String> _psdCompressionNames = {
  0: 'Raw',
  1: 'RLE',
  2: 'ZIP without prediction',
  3: 'ZIP with prediction',
};

int _psdU16(List<int> bytes, int offset, String context) {
  if (offset < 0 || offset + 2 > bytes.length) {
    throw FormatException('PSD $context is truncated.');
  }
  return (bytes[offset] << 8) | bytes[offset + 1];
}

int _psdU32(List<int> bytes, int offset, String context) {
  if (offset < 0 || offset + 4 > bytes.length) {
    throw FormatException('PSD $context is truncated.');
  }
  return (bytes[offset] << 24) |
      (bytes[offset + 1] << 16) |
      (bytes[offset + 2] << 8) |
      bytes[offset + 3];
}

int _psdU64(List<int> bytes, int offset, String context) {
  final high = _psdU32(bytes, offset, context);
  final low = _psdU32(bytes, offset + 4, context);
  if (high > 0x7FFFFFFF) {
    throw FormatException('PSD $context exceeds supported length range.');
  }
  return (high << 32) | low;
}

class PsdResource {
  const PsdResource({
    required this.index,
    required this.id,
    required this.name,
    required this.dataLength,
    required this.dataOffset,
    required this.detail,
  });

  final int index;
  final int id;
  final String name;
  final int dataLength;
  final int dataOffset;
  final String detail;
}

class PsdInfo {
  const PsdInfo({
    required this.fileSize,
    required this.version,
    required this.channels,
    required this.width,
    required this.height,
    required this.depth,
    required this.colorMode,
    required this.colorModeName,
    required this.reservedZero,
    required this.colorModeDataLength,
    required this.imageResourcesLength,
    required this.resources,
    required this.layerMaskLength,
    required this.compression,
    required this.compressionName,
    required this.expectedImageBytes,
    required this.imageDataBytes,
    required this.warnings,
  });

  final int fileSize;
  final int version;
  final int channels;
  final int width;
  final int height;
  final int depth;
  final int colorMode;
  final String colorModeName;
  final bool reservedZero;
  final int colorModeDataLength;
  final int imageResourcesLength;
  final List<PsdResource> resources;
  final int layerMaskLength;
  final int compression;
  final String compressionName;
  final int? expectedImageBytes;
  final int imageDataBytes;
  final List<String> warnings;

  String get versionName =>
      version == 1 ? 'PSD (version 1)' : 'PSB (version 2)';
  String get dimensionsText => '${width}x$height';
  String get channelDepthText => '$channels channel(s) · $depth-bit';
}

void _validatePsdBytes(List<int> bytes) {
  if (bytes.isEmpty) {
    throw const FormatException('PSD input is empty.');
  }
  if (bytes.length < 26) {
    throw const FormatException('PSD input is too short for its header.');
  }
  if (bytes.length > psdMaxInputBytes) {
    throw ArgumentError('PSD input must be at most $psdMaxInputBytes bytes.');
  }
  for (final byte in bytes) {
    if (byte < 0 || byte > 255) {
      throw ArgumentError('PSD bytes must be between 0 and 255.');
    }
  }
}

/// Parses a Photoshop PSD/PSB header, image resources, and image data section.
PsdInfo parsePsdBytes(List<int> input) {
  _validatePsdBytes(input);
  final bytes = Uint8List.fromList(input);
  if (bytes[0] != 0x38 ||
      bytes[1] != 0x42 ||
      bytes[2] != 0x50 ||
      bytes[3] != 0x53) {
    throw const FormatException('Invalid PSD signature; expected 8BPS.');
  }
  final version = _psdU16(bytes, 4, 'version');
  if (version != 1 && version != 2) {
    throw FormatException('Unsupported PSD version $version.');
  }
  var reservedZero = true;
  for (var index = 6; index < 12; index++) {
    if (bytes[index] != 0) reservedZero = false;
  }
  final channels = _psdU16(bytes, 12, 'channels');
  final height = _psdU32(bytes, 14, 'height');
  final width = _psdU32(bytes, 18, 'width');
  final depth = _psdU16(bytes, 22, 'depth');
  final colorMode = _psdU16(bytes, 24, 'color mode');
  if (channels < 1 || channels > 56) {
    throw FormatException('PSD channel count $channels is out of range.');
  }
  if (width == 0 || height == 0) {
    throw const FormatException('PSD dimensions must be non-zero.');
  }
  if (depth != 1 && depth != 8 && depth != 16 && depth != 32) {
    throw FormatException('Unsupported PSD bit depth $depth.');
  }
  if (!_psdColorModeNames.containsKey(colorMode)) {
    throw FormatException('Unsupported PSD color mode $colorMode.');
  }
  final warnings = <String>[];
  if (!reservedZero) {
    warnings.add('PSD reserved header bytes are not all zero.');
  }
  final dimensionLimit = version == 2 ? 300000 : 30000;
  if (width > dimensionLimit || height > dimensionLimit) {
    warnings.add(
      'PSD dimensions exceed the ${dimensionLimit}px '
      '${version == 2 ? 'PSB' : 'PSD'} limit.',
    );
  }
  final colorModeDataLength = _psdU32(bytes, 26, 'color mode data length');
  final colorModeStart = 30;
  if (colorModeStart + colorModeDataLength > bytes.length) {
    throw const FormatException('PSD color mode data exceeds file length.');
  }
  var offset = colorModeStart + colorModeDataLength;
  final imageResourcesLength = _psdU32(bytes, offset, 'image resources length');
  offset += 4;
  final resourcesEnd = offset + imageResourcesLength;
  if (resourcesEnd > bytes.length) {
    throw const FormatException('PSD image resources exceed file length.');
  }
  final resources = <PsdResource>[];
  while (offset < resourcesEnd) {
    if (offset + 12 > resourcesEnd) {
      throw const FormatException('PSD resource block is truncated.');
    }
    if (bytes[offset] != 0x38 ||
        bytes[offset + 1] != 0x42 ||
        bytes[offset + 2] != 0x49 ||
        bytes[offset + 3] != 0x4D) {
      throw const FormatException(
        'Invalid PSD resource signature; expected 8BIM.',
      );
    }
    final id = _psdU16(bytes, offset + 4, 'resource id');
    final nameLength = bytes[offset + 6];
    final nameStart = offset + 7;
    if (nameStart + nameLength + 1 > resourcesEnd) {
      throw const FormatException('PSD resource name exceeds section.');
    }
    final name = nameLength == 0
        ? ''
        : utf8.decode(
            bytes.sublist(nameStart, nameStart + nameLength),
            allowMalformed: true,
          );
    final nameFieldBytes = 1 + nameLength;
    final namePadding = nameFieldBytes.isOdd ? 1 : 0;
    final sizeOffset = nameStart + nameLength + namePadding;
    if (sizeOffset + 4 > resourcesEnd) {
      throw const FormatException('PSD resource size field is truncated.');
    }
    final dataLength = _psdU32(bytes, sizeOffset, 'resource data length');
    final dataOffset = sizeOffset + 4;
    final dataEnd = dataOffset + dataLength;
    if (dataEnd > resourcesEnd) {
      throw const FormatException('PSD resource data exceeds section.');
    }
    var detail = '$dataLength bytes';
    if (id == 1005 && dataLength >= 16) {
      final horizontal = _psdU32(bytes, dataOffset, 'resolution');
      final vertical = _psdU32(bytes, dataOffset + 8, 'resolution');
      final hUnit = _psdU16(bytes, dataOffset + 4, 'resolution unit');
      final vUnit = _psdU16(bytes, dataOffset + 12, 'resolution unit');
      detail =
          '${(horizontal / 65536).toStringAsFixed(2)} px/in (unit $hUnit) · '
          '${(vertical / 65536).toStringAsFixed(2)} px/in (unit $vUnit)';
    } else if (id == 1039) {
      detail = 'ICC profile · $dataLength bytes';
    } else if (id == 1060) {
      detail = 'XMP metadata · $dataLength bytes';
    }
    resources.add(
      PsdResource(
        index: resources.length + 1,
        id: id,
        name: _psdResourceNames[id] ?? (name.isEmpty ? 'Resource $id' : name),
        dataLength: dataLength,
        dataOffset: dataOffset,
        detail: detail,
      ),
    );
    offset = dataEnd + (dataLength.isOdd ? 1 : 0);
    if (offset > resourcesEnd) {
      throw const FormatException('PSD resource padding exceeds section.');
    }
  }
  final layerLengthSize = version == 2 ? 8 : 4;
  if (offset + layerLengthSize > bytes.length) {
    throw const FormatException('PSD layer and mask length is truncated.');
  }
  final layerMaskLength = version == 2
      ? _psdU64(bytes, offset, 'layer and mask length')
      : _psdU32(bytes, offset, 'layer and mask length');
  offset += layerLengthSize;
  if (layerMaskLength > bytes.length - offset) {
    throw const FormatException(
      'PSD layer and mask section exceeds file length.',
    );
  }
  offset += layerMaskLength;
  if (offset + 2 > bytes.length) {
    throw const FormatException('PSD image data compression is missing.');
  }
  final compression = _psdU16(bytes, offset, 'image compression');
  offset += 2;
  if (!_psdCompressionNames.containsKey(compression)) {
    throw FormatException('Unsupported PSD image compression $compression.');
  }
  final availableImageBytes = bytes.length - offset;
  final expectedImageBytes = depth == 1
      ? ((width + 7) ~/ 8) * channels * height
      : width * height * channels * (depth ~/ 8);
  if (compression == 0 && availableImageBytes < expectedImageBytes) {
    warnings.add(
      'PSD raw image data needs $expectedImageBytes byte(s), but only '
      '$availableImageBytes are available.',
    );
  }
  return PsdInfo(
    fileSize: bytes.length,
    version: version,
    channels: channels,
    width: width,
    height: height,
    depth: depth,
    colorMode: colorMode,
    colorModeName: _psdColorModeNames[colorMode]!,
    reservedZero: reservedZero,
    colorModeDataLength: colorModeDataLength,
    imageResourcesLength: imageResourcesLength,
    resources: List<PsdResource>.unmodifiable(resources),
    layerMaskLength: layerMaskLength,
    compression: compression,
    compressionName: _psdCompressionNames[compression]!,
    expectedImageBytes: expectedImageBytes,
    imageDataBytes: availableImageBytes,
    warnings: List<String>.unmodifiable(warnings),
  );
}

String _cleanPsdBase64(String input) {
  var text = input.trim();
  if (text.toLowerCase().startsWith('data:')) {
    final comma = text.indexOf(',');
    if (comma > 0 &&
        text.substring(0, comma).toLowerCase().contains(';base64')) {
      text = text.substring(comma + 1);
    }
  }
  return text.replaceAll(RegExp(r'\s+'), '');
}

/// Decodes Base64 PSD bytes, accepting whitespace and data URLs.
Uint8List decodePsdBase64(String input) {
  if (input.length > psdMaxBase64Characters) {
    throw ArgumentError(
      'PSD Base64 input must be at most $psdMaxBase64Characters characters.',
    );
  }
  final cleaned = _cleanPsdBase64(input);
  if (cleaned.isEmpty) {
    throw const FormatException('PSD Base64 input is required.');
  }
  List<int> decoded;
  try {
    decoded = base64Decode(cleaned);
  } on FormatException {
    throw const FormatException('Input is not valid Base64.');
  }
  return Uint8List.fromList(decoded);
}

/// Decodes Base64 PSD data and inspects its header and resources.
PsdInfo inspectPsdBase64(String input) {
  return parsePsdBytes(decodePsdBase64(input));
}

class PsdInspectorScreen extends StatefulWidget {
  const PsdInspectorScreen({super.key});

  @override
  State<PsdInspectorScreen> createState() => _PsdInspectorScreenState();
}

class _PsdInspectorScreenState extends State<PsdInspectorScreen> {
  static const String _sampleBase64 =
      'OEJQUwABAAAAAAAAAAMAAAADAAAABAAIAAMAAAAAAAAAHDhCSU0D7QAAAAAAEABIAAAAAQABAEgAAAABAAEAAAAAAAD///////////////8AAAAAAAAAAAAAAACAgICAgICAgICAgIA=';

  final _controller = TextEditingController(text: _sampleBase64);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    PsdInfo? info;
    var error = '';
    try {
      info = inspectPsdBase64(_controller.text);
    } on FormatException catch (caught) {
      error = caught.message;
    } on ArgumentError catch (caught) {
      error = '${caught.message}';
    }
    var summary = '';
    var detailLines = '';
    var resourceLines = '';
    if (info != null) {
      summary =
          '${info.versionName} · ${info.colorModeName} (${info.colorMode}) · '
          '${info.dimensionsText} · ${info.channelDepthText}\n'
          'Color mode data: ${info.colorModeDataLength} B · '
          'Image resources: ${info.resources.length} '
          '(${info.imageResourcesLength} B section) · '
          'Layer/mask info: ${info.layerMaskLength} B\n'
          'Compression: ${info.compressionName} (${info.compression}) · '
          'Expected image data: '
          '${info.expectedImageBytes == null ? 'n/a' : '${info.expectedImageBytes} B'} · '
          'Available: ${info.imageDataBytes} B · File: ${info.fileSize} bytes'
          '${info.warnings.isEmpty ? '' : '\nWarnings: ${info.warnings.join(' ')}'}';
      detailLines =
          'Signature: 8BPS · Version: ${info.version} (${info.versionName}) · '
          'Reserved bytes zero: ${info.reservedZero ? 'yes' : 'no'}\n'
          'Channels: ${info.channels} · Width: ${info.width} · '
          'Height: ${info.height} · Depth: ${info.depth}-bit · '
          'Color mode: ${info.colorModeName}\n'
          'Color mode data length: ${info.colorModeDataLength} B · '
          'Image resources length: ${info.imageResourcesLength} B · '
          'Layer/mask length: ${info.layerMaskLength} B\n'
          'Image compression: ${info.compressionName} (${info.compression}) · '
          'Expected bytes: ${info.expectedImageBytes ?? 'n/a'} · '
          'Actual bytes: ${info.imageDataBytes}';
      resourceLines = info.resources
          .map(
            (resource) =>
                '#${resource.index} ${resource.id} ${resource.name} · '
                '${resource.dataLength} B @${resource.dataOffset} · '
                '${resource.detail}',
          )
          .join('\n');
    }
    final report = [
      summary,
      detailLines,
      if (resourceLines.isNotEmpty) 'Image resources\n$resourceLines',
    ].join('\n\n');
    return Scaffold(
      appBar: AppBar(title: const Text('PSD Header Inspector')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Inspect Photoshop PSD/PSB headers from Base64: signature, '
            'version, dimensions, channels, depth, color mode, color mode '
            'data, image resources, layer/mask length, and image compression.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            minLines: 5,
            maxLines: 12,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            decoration: const InputDecoration(
              labelText: 'PSD Base64',
              helperText: 'Base64 of a .psd or .psb file (max 1 MB).',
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
          if (info != null) ...[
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
                            'PSD summary',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        CopyButton(text: report),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SelectableText(summary, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'PSD details',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      detailLines,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Image resources (${info.resources.length})',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      resourceLines.isEmpty
                          ? 'No image resources.'
                          : resourceLines,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                    ),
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
