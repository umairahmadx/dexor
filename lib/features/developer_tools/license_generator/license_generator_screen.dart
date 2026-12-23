import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

const licenseTypes = <String>['MIT', 'BSD-3-Clause', 'ISC'];

class LicenseOptions {
  const LicenseOptions({
    this.licenseType = 'MIT',
    this.holder = 'Ada Lovelace',
    this.year,
  });

  final String licenseType;
  final String holder;
  final int? year;
}

const _mitLicenseText =
    'MIT License\n\n'
    'Copyright (c) {year} {holder}\n\n'
    'Permission is hereby granted, free of charge, to any person obtaining a copy\n'
    'of this software and associated documentation files (the "Software"), to deal\n'
    'in the Software without restriction, including without limitation the rights\n'
    'to use, copy, modify, merge, publish, distribute, sublicense, and/or sell\n'
    'copies of the Software, and to permit persons to whom the Software is\n'
    'furnished to do so, subject to the following conditions:\n\n'
    'The above copyright notice and this permission notice shall be included in all\n'
    'copies or substantial portions of the Software.\n\n'
    'THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR\n'
    'IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,\n'
    'FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE\n'
    'AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER\n'
    'LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,\n'
    'OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE\n'
    'SOFTWARE.\n';

const _bsdLicenseText =
    'BSD 3-Clause License\n\n'
    'Copyright (c) {year}, {holder}\n'
    'All rights reserved.\n\n'
    'Redistribution and use in source and binary forms, with or without\n'
    'modification, are permitted provided that the following conditions are met:\n\n'
    '1. Redistributions of source code must retain the above copyright notice, this\n'
    '   list of conditions and the following disclaimer.\n\n'
    '2. Redistributions in binary form must reproduce the above copyright notice,\n'
    '   this list of conditions and the following disclaimer in the documentation\n'
    '   and/or other materials provided with the distribution.\n\n'
    '3. Neither the name of the copyright holder nor the names of its\n'
    '   contributors may be used to endorse or promote products derived from\n'
    '   this software without specific prior written permission.\n\n'
    'THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"\n'
    'AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE\n'
    'IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE\n'
    'DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE LIABLE\n'
    'FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL\n'
    'DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR\n'
    'SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER\n'
    'CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY,\n'
    'OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE\n'
    'OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.\n';

const _iscLicenseText =
    'ISC License\n\n'
    'Copyright (c) {year}, {holder}\n\n'
    'Permission to use, copy, modify, and/or distribute this software for any\n'
    'purpose with or without fee is hereby granted, provided that the above\n'
    'copyright notice and this permission notice appear in all copies.\n\n'
    'THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES WITH\n'
    'REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF MERCHANTABILITY\n'
    'AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR ANY SPECIAL, DIRECT,\n'
    'INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES WHATSOEVER RESULTING FROM\n'
    'LOSS OF USE, DATA OR PROFITS, WHETHER IN AN ACTION OF CONTRACT, NEGLIGENCE OR\n'
    'OTHER TORTIOUS ACTION, ARISING OUT OF OR IN CONNECTION WITH THE USE OR\n'
    'PERFORMANCE OF THIS SOFTWARE.\n';

/// Generates a standard open-source license text.
String buildLicense(LicenseOptions options) {
  final type = options.licenseType.trim();
  if (!licenseTypes.contains(type)) {
    throw ArgumentError(
      'License type must be one of: ${licenseTypes.join(', ')}.',
    );
  }
  final holder = options.holder.trim();
  if (holder.isEmpty) {
    throw ArgumentError('Copyright holder is required.');
  }
  if (holder.contains('\n') || holder.contains('\r')) {
    throw ArgumentError('Copyright holder must be a single line.');
  }
  final year = options.year ?? DateTime.now().year;
  if (year < 1900 || year > 2200) {
    throw ArgumentError('Year must be between 1900 and 2200.');
  }
  final template = type == 'MIT'
      ? _mitLicenseText
      : type == 'BSD-3-Clause'
      ? _bsdLicenseText
      : _iscLicenseText;
  return template.replaceAll('{year}', '$year').replaceAll('{holder}', holder);
}

class LicenseGeneratorScreen extends StatefulWidget {
  const LicenseGeneratorScreen({super.key});

  @override
  State<LicenseGeneratorScreen> createState() => _LicenseGeneratorScreenState();
}

class _LicenseGeneratorScreenState extends State<LicenseGeneratorScreen> {
  final _holderController = TextEditingController(text: 'Ada Lovelace');
  final _yearController = TextEditingController(
    text: DateTime.now().year.toString(),
  );
  String _licenseType = 'MIT';

  @override
  void dispose() {
    _holderController.dispose();
    _yearController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var content = '';
    var error = '';
    try {
      final yearText = _yearController.text.trim();
      final year = int.tryParse(yearText);
      if (year == null) {
        throw const FormatException('Year must be a whole number.');
      }
      content = buildLicense(
        LicenseOptions(
          licenseType: _licenseType,
          holder: _holderController.text,
          year: year,
        ),
      );
    } on FormatException catch (exception) {
      error = exception.message;
    } on ArgumentError catch (exception) {
      error = '${exception.message}';
    }
    final lineCount = content.isEmpty ? 0 : content.trim().split('\n').length;
    return Scaffold(
      appBar: AppBar(title: const Text('License Generator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Generate standard MIT, BSD 3-Clause, or ISC license text with '
            'your copyright holder and year for a README or LICENSE file.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _licenseType,
            decoration: const InputDecoration(
              labelText: 'License',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final type in licenseTypes)
                DropdownMenuItem(value: type, child: Text(type)),
            ],
            onChanged: (value) => setState(() => _licenseType = value ?? 'MIT'),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _holderController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Copyright holder',
                    hintText: 'Ada Lovelace',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _yearController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Year',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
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
                          'License text',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text('LICENSE', style: theme.textTheme.bodySmall),
                      const SizedBox(width: 8),
                      CopyButton(text: content),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: content,
                    onChanged: (_) {},
                    readOnly: true,
                    minLines: 14,
                    maxLines: 30,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              _licenseType,
              '$lineCount line(s)',
              '${content.length} char(s)',
            ],
          ),
        ],
      ),
    );
  }
}
