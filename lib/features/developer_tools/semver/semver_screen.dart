import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

final _semverPattern = RegExp(
  r'^(0|[1-9]\d*)\.(0|[1-9]\d*)\.(0|[1-9]\d*)(?:-([0-9A-Za-z-]+(?:\.[0-9A-Za-z-]+)*))?(?:\+([0-9A-Za-z-]+(?:\.[0-9A-Za-z-]+)*))?$',
);
final _numericIdentifier = RegExp(r'^\d+$');

class SemanticVersion implements Comparable<SemanticVersion> {
  const SemanticVersion({
    required this.major,
    required this.minor,
    required this.patch,
    this.prerelease = '',
    this.build = '',
  });

  factory SemanticVersion.parse(String input) {
    final trimmed = input.trim();
    final match = _semverPattern.firstMatch(trimmed);
    if (match == null) {
      throw FormatException('Invalid semantic version "$trimmed".');
    }
    final prerelease = match.group(4) ?? '';
    if (prerelease.isNotEmpty) {
      for (final identifier in prerelease.split('.')) {
        if (_numericIdentifier.hasMatch(identifier) &&
            identifier.length > 1 &&
            identifier.startsWith('0')) {
          throw const FormatException(
            'Numeric prerelease identifiers cannot have leading zeros.',
          );
        }
      }
    }
    final major = int.tryParse(match.group(1)!);
    final minor = int.tryParse(match.group(2)!);
    final patch = int.tryParse(match.group(3)!);
    if (major == null || minor == null || patch == null) {
      throw const FormatException('Semantic version component is too large.');
    }
    return SemanticVersion(
      major: major,
      minor: minor,
      patch: patch,
      prerelease: prerelease,
      build: match.group(5) ?? '',
    );
  }

  final int major;
  final int minor;
  final int patch;
  final String prerelease;
  final String build;

  SemanticVersion nextMajor() =>
      SemanticVersion(major: major + 1, minor: 0, patch: 0);

  SemanticVersion nextMinor() =>
      SemanticVersion(major: major, minor: minor + 1, patch: 0);

  SemanticVersion nextPatch() =>
      SemanticVersion(major: major, minor: minor, patch: patch + 1);

  @override
  int compareTo(SemanticVersion other) {
    for (final (first, second) in [
      (major, other.major),
      (minor, other.minor),
      (patch, other.patch),
    ]) {
      if (first != second) return first.compareTo(second);
    }
    if (prerelease == other.prerelease) return 0;
    if (prerelease.isEmpty) return 1;
    if (other.prerelease.isEmpty) return -1;
    final firstParts = prerelease.split('.');
    final secondParts = other.prerelease.split('.');
    final length = firstParts.length < secondParts.length
        ? firstParts.length
        : secondParts.length;
    for (var index = 0; index < length; index++) {
      final first = firstParts[index];
      final second = secondParts[index];
      final firstNumeric = _numericIdentifier.hasMatch(first);
      final secondNumeric = _numericIdentifier.hasMatch(second);
      if (firstNumeric && secondNumeric) {
        if (first.length != second.length) {
          return first.length.compareTo(second.length);
        }
        final compared = first.compareTo(second);
        if (compared != 0) return compared;
      } else if (firstNumeric != secondNumeric) {
        return firstNumeric ? -1 : 1;
      } else {
        final compared = first.compareTo(second);
        if (compared != 0) return compared;
      }
    }
    return firstParts.length.compareTo(secondParts.length);
  }

  @override
  String toString() {
    final buffer = StringBuffer('$major.$minor.$patch');
    if (prerelease.isNotEmpty) buffer.write('-$prerelease');
    if (build.isNotEmpty) buffer.write('+$build');
    return buffer.toString();
  }
}

String _formatComparison(int result) {
  if (result < 0) return 'A < B';
  if (result > 0) return 'A > B';
  return 'A == B';
}

class SemverScreen extends StatefulWidget {
  const SemverScreen({super.key});

  @override
  State<SemverScreen> createState() => _SemverScreenState();
}

class _SemverScreenState extends State<SemverScreen> {
  final _versionAController = TextEditingController(
    text: '1.2.3-beta.1+build.5',
  );
  final _versionBController = TextEditingController(text: '1.2.3');

  @override
  void dispose() {
    _versionAController.dispose();
    _versionBController.dispose();
    super.dispose();
  }

  String _report(SemanticVersion? a, SemanticVersion? b, String comparison) {
    final buffer = StringBuffer();
    if (a != null) {
      buffer
        ..writeln('Version A: ${a.toString()}')
        ..writeln('Next major: ${a.nextMajor()}')
        ..writeln('Next minor: ${a.nextMinor()}')
        ..writeln('Next patch: ${a.nextPatch()}');
    }
    if (b != null) buffer.writeln('Version B: ${b.toString()}');
    if (a != null && b != null) buffer.writeln('Comparison: $comparison');
    return buffer.toString().trimRight();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    SemanticVersion? a;
    SemanticVersion? b;
    var error = '';
    final textA = _versionAController.text.trim();
    final textB = _versionBController.text.trim();
    try {
      if (textA.isNotEmpty) a = SemanticVersion.parse(textA);
      if (textB.isNotEmpty) b = SemanticVersion.parse(textB);
    } on FormatException catch (exception) {
      error = exception.message;
    }
    final comparison = a != null && b != null
        ? _formatComparison(a.compareTo(b))
        : '';
    final report = error.isEmpty ? _report(a, b, comparison) : '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Semantic Version Tool'),
        actions: [
          if (report.isNotEmpty) CopyButton(text: report, label: 'Copy report'),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                TextField(
                  controller: _versionAController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Version A',
                    hintText: '1.2.3-beta.1+build.5',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _versionBController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Version B',
                    hintText: '1.2.3',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                if (error.isNotEmpty)
                  Text(
                    error,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: Colors.red,
                    ),
                  ),
                if (error.isEmpty && comparison.isNotEmpty) ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Comparison',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          SelectableText(
                            comparison,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text('$a  vs  $b', style: theme.textTheme.bodyMedium),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                if (error.isEmpty && a != null)
                  _versionCard(
                    theme,
                    'Version A details',
                    a,
                    includeBumps: true,
                  ),
                if (error.isEmpty && b != null) ...[
                  const SizedBox(height: 12),
                  _versionCard(theme, 'Version B details', b),
                ],
              ],
            ),
          ),
          ToolStatusBar(
            info: [
              if (error.isNotEmpty) 'Invalid version',
              if (comparison.isNotEmpty) comparison,
              if (a != null) 'A: ${a.toString()}',
              if (b != null) 'B: ${b.toString()}',
            ],
          ),
        ],
      ),
    );
  }

  Widget _versionCard(
    ThemeData theme,
    String title,
    SemanticVersion version, {
    bool includeBumps = false,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            _row(theme, 'Major', '${version.major}'),
            _row(theme, 'Minor', '${version.minor}'),
            _row(theme, 'Patch', '${version.patch}'),
            _row(
              theme,
              'Pre-release',
              version.prerelease.isEmpty ? '—' : version.prerelease,
            ),
            _row(theme, 'Build', version.build.isEmpty ? '—' : version.build),
            _row(theme, 'Canonical', version.toString()),
            if (includeBumps) ...[
              _row(theme, 'Next major', '${version.nextMajor()}'),
              _row(theme, 'Next minor', '${version.nextMinor()}'),
              _row(theme, 'Next patch', '${version.nextPatch()}'),
            ],
          ],
        ),
      ),
    );
  }

  Widget _row(ThemeData theme, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(child: Text(value, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );
  }
}
