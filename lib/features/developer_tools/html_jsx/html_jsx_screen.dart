import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

/// Converts HTML markup into JSX-compatible markup.
String convertHtmlToJsx(String input) {
  if (input.trim().isEmpty) return '';
  final output = StringBuffer();
  final length = input.length;
  var index = 0;
  while (index < length) {
    final tagStart = input.indexOf('<', index);
    if (tagStart == -1) {
      output.write(_escapeJsxText(input.substring(index)));
      break;
    }
    if (tagStart > index) {
      output.write(_escapeJsxText(input.substring(index, tagStart)));
    }
    if (input.startsWith('<!--', tagStart)) {
      final end = input.indexOf('-->', tagStart + 4);
      if (end == -1) {
        final comment = input
            .substring(tagStart + 4)
            .replaceAll('*/', '* /')
            .trim();
        output.write('{/* $comment */}');
        break;
      }
      final comment = input
          .substring(tagStart + 4, end)
          .replaceAll('*/', '* /')
          .trim();
      output.write('{/* $comment */}');
      index = end + 3;
      continue;
    }
    if (input.startsWith('<!', tagStart)) {
      final end = input.indexOf('>', tagStart + 2);
      if (end == -1) {
        output.write(_escapeJsxText(input.substring(tagStart)));
        break;
      }
      index = end + 1;
      continue;
    }
    if (input.startsWith('</', tagStart)) {
      final end = input.indexOf('>', tagStart + 2);
      if (end == -1) {
        output.write(_escapeJsxText(input.substring(tagStart)));
        break;
      }
      final name = input.substring(tagStart + 2, end).trim();
      output.write('</$name>');
      index = end + 1;
      continue;
    }

    var cursor = tagStart + 1;
    String? quote;
    while (cursor < length) {
      final char = input[cursor];
      if (quote != null) {
        if (char == quote) quote = null;
      } else if (char == '"' || char == "'") {
        quote = char;
      } else if (char == '>') {
        break;
      }
      cursor++;
    }
    if (cursor >= length) {
      output.write(_escapeJsxText(input.substring(tagStart)));
      break;
    }
    final rawTag = input.substring(tagStart + 1, cursor).trim();
    index = cursor + 1;

    var content = rawTag;
    var selfClosing = false;
    if (content.endsWith('/')) {
      selfClosing = true;
      content = content.substring(0, content.length - 1).trimRight();
    }
    var nameEnd = 0;
    while (nameEnd < content.length && !_isWhitespace(content[nameEnd])) {
      nameEnd++;
    }
    final tagName = content.substring(0, nameEnd);
    if (tagName.isEmpty) {
      continue;
    }
    final attributes = _parseHtmlAttributes(content.substring(nameEnd).trim());
    final convertedAttributes = <String>[];
    for (final attribute in attributes) {
      final converted = _convertAttribute(attribute);
      if (converted != null) convertedAttributes.add(converted);
    }
    final lowerTag = tagName.toLowerCase();
    final closingSlash = selfClosing || _voidTags.contains(lowerTag);
    output.write('<$tagName');
    for (final attribute in convertedAttributes) {
      output.write(' $attribute');
    }
    output.write(closingSlash ? ' />' : '>');

    if (!closingSlash && (lowerTag == 'script' || lowerTag == 'style')) {
      final closeMatch = RegExp(
        '</$lowerTag\\s*>',
        caseSensitive: false,
      ).firstMatch(input.substring(index));
      if (closeMatch != null) {
        final rawContent = input.substring(index, index + closeMatch.start);
        final escaped = _escapeTemplateLiteral(rawContent);
        output.write('{`');
        output.write(escaped);
        output.write('`}');
        output.write('</$lowerTag>');
        index += closeMatch.end;
      }
    }
  }
  return output.toString().trim();
}

class _HtmlAttribute {
  const _HtmlAttribute(this.name, this.value);

  final String name;
  final String? value;
}

List<_HtmlAttribute> _parseHtmlAttributes(String source) {
  final attributes = <_HtmlAttribute>[];
  var index = 0;
  while (index < source.length) {
    while (index < source.length && _isWhitespace(source[index])) {
      index++;
    }
    if (index >= source.length) break;
    final nameStart = index;
    while (index < source.length &&
        !_isWhitespace(source[index]) &&
        source[index] != '=') {
      index++;
    }
    final name = source.substring(nameStart, index);
    if (name.isEmpty) {
      index++;
      continue;
    }
    while (index < source.length && _isWhitespace(source[index])) {
      index++;
    }
    String? value;
    if (index < source.length && source[index] == '=') {
      index++;
      while (index < source.length && _isWhitespace(source[index])) {
        index++;
      }
      if (index < source.length &&
          (source[index] == '"' || source[index] == "'")) {
        final quote = source[index];
        index++;
        final valueStart = index;
        while (index < source.length && source[index] != quote) {
          index++;
        }
        value = source.substring(valueStart, index);
        if (index < source.length) index++;
      } else {
        final valueStart = index;
        while (index < source.length && !_isWhitespace(source[index])) {
          index++;
        }
        value = source.substring(valueStart, index);
      }
    }
    attributes.add(_HtmlAttribute(name, value));
  }
  return attributes;
}

String? _convertAttribute(_HtmlAttribute attribute) {
  final original = attribute.name;
  final lower = original.toLowerCase();
  final jsxName = _jsxAttributeName(original, lower);
  final value = attribute.value;

  if (lower == 'style') {
    if (value == null) return null;
    final convertedStyle = _convertInlineStyle(value);
    if (convertedStyle == null) return null;
    return '$jsxName=$convertedStyle';
  }

  if (_eventAttributes.contains(lower)) {
    final body = (value ?? '').trim();
    if (body.isEmpty) return '$jsxName={() => {}}';
    return '$jsxName={() => { $body }}';
  }

  if (value == null) return jsxName;
  if (_booleanAttributes.contains(lower)) {
    final trimmed = value.trim().toLowerCase();
    if (trimmed.isEmpty ||
        trimmed == 'true' ||
        trimmed == lower ||
        trimmed == jsxName.toLowerCase()) {
      return jsxName;
    }
    if (trimmed == 'false') return '$jsxName={false}';
  }
  if (_numericAttributes.contains(lower) &&
      RegExp(r'^-?\d+(?:\.\d+)?$').hasMatch(value.trim())) {
    return '$jsxName={${value.trim()}}';
  }
  return '$jsxName="${value.replaceAll('"', '&quot;')}"';
}

String _jsxAttributeName(String original, String lower) {
  final mapped = _attributeMap[lower];
  if (mapped != null) return mapped;
  if (lower.startsWith('data-') || lower.startsWith('aria-')) return original;
  final eventName = _eventAttributeMap[lower];
  if (eventName != null) return eventName;
  return original;
}

String? _convertInlineStyle(String rawStyle) {
  final entries = <String>[];
  for (final declaration in rawStyle.split(';')) {
    final trimmed = declaration.trim();
    if (trimmed.isEmpty) continue;
    final colon = trimmed.indexOf(':');
    if (colon <= 0) continue;
    final property = trimmed.substring(0, colon).trim();
    final value = trimmed.substring(colon + 1).trim();
    if (property.isEmpty || value.isEmpty) continue;
    final key = property.startsWith('--')
        ? "'${_escapeSingleQuoted(property)}'"
        : _cssPropertyToJs(property);
    entries.add('$key: ${_quoteJsString(value)}');
  }
  if (entries.isEmpty) return null;
  return '{{ ${entries.join(', ')} }}';
}

String _cssPropertyToJs(String property) {
  final lower = property.toLowerCase();
  final isVendor = lower.startsWith('-');
  final parts = lower.split('-').where((part) => part.isNotEmpty).toList();
  if (parts.isEmpty) return property;
  if (isVendor) {
    final vendor = parts.first;
    final rest = parts.skip(1).map(_capitalize).join();
    final prefix = vendor == 'ms' ? 'ms' : _capitalize(vendor);
    return '$prefix$rest';
  }
  final first = parts.first;
  final rest = parts.skip(1).map(_capitalize).join();
  return '$first$rest';
}

String _capitalize(String value) {
  if (value.isEmpty) return value;
  return '${value[0].toUpperCase()}${value.substring(1)}';
}

String _quoteJsString(String value) {
  final escaped = value
      .replaceAll('\\', '\\\\')
      .replaceAll("'", "\\'")
      .replaceAll('\r\n', '\\n')
      .replaceAll('\n', '\\n');
  return "'$escaped'";
}

String _escapeSingleQuoted(String value) {
  return value.replaceAll('\\', '\\\\').replaceAll("'", "\\'");
}

String _escapeJsxText(String text) {
  return text.replaceAll('{', '&#123;').replaceAll('}', '&#125;');
}

String _escapeTemplateLiteral(String text) {
  return text
      .replaceAll('\\', '\\\\')
      .replaceAll('`', '\\`')
      .replaceAll(r'${', r'\${');
}

bool _isWhitespace(String char) {
  return char == ' ' ||
      char == '\n' ||
      char == '\r' ||
      char == '\t' ||
      char == '\f';
}

const _voidTags = <String>{
  'area',
  'base',
  'br',
  'col',
  'embed',
  'hr',
  'img',
  'input',
  'link',
  'meta',
  'param',
  'source',
  'track',
  'wbr',
};

const _booleanAttributes = <String>{
  'allowfullscreen',
  'async',
  'autofocus',
  'autoplay',
  'checked',
  'controls',
  'default',
  'defer',
  'disabled',
  'formnovalidate',
  'hidden',
  'ismap',
  'itemscope',
  'loop',
  'multiple',
  'muted',
  'nomodule',
  'novalidate',
  'open',
  'playsinline',
  'readonly',
  'required',
  'reversed',
  'selected',
  'truespeed',
  'typemustmatch',
};

const _numericAttributes = <String>{
  'colspan',
  'cols',
  'high',
  'low',
  'maxlength',
  'minlength',
  'optimum',
  'rowspan',
  'rows',
  'size',
  'span',
  'start',
  'tabindex',
};

const _attributeMap = <String, String>{
  'accesskey': 'accessKey',
  'allowfullscreen': 'allowFullScreen',
  'autocomplete': 'autoComplete',
  'autofocus': 'autoFocus',
  'autoplay': 'autoPlay',
  'cellpadding': 'cellPadding',
  'cellspacing': 'cellSpacing',
  'class': 'className',
  'clip-path': 'clipPath',
  'clip-rule': 'clipRule',
  'colspan': 'colSpan',
  'contenteditable': 'contentEditable',
  'contextmenu': 'contextMenu',
  'crossorigin': 'crossOrigin',
  'datetime': 'dateTime',
  'dominant-baseline': 'dominantBaseline',
  'dropzone': 'dropZone',
  'enctype': 'encType',
  'fill-opacity': 'fillOpacity',
  'fill-rule': 'fillRule',
  'font-family': 'fontFamily',
  'font-size': 'fontSize',
  'font-style': 'fontStyle',
  'font-weight': 'fontWeight',
  'for': 'htmlFor',
  'formaction': 'formAction',
  'formenctype': 'formEncType',
  'formmethod': 'formMethod',
  'formnovalidate': 'formNoValidate',
  'formtarget': 'formTarget',
  'frameborder': 'frameBorder',
  'inputmode': 'inputMode',
  'ismap': 'isMap',
  'itemid': 'itemId',
  'itemprop': 'itemProp',
  'itemref': 'itemRef',
  'itemscope': 'itemScope',
  'itemtype': 'itemType',
  'keyparams': 'keyParams',
  'keytype': 'keyType',
  'letter-spacing': 'letterSpacing',
  'marginheight': 'marginHeight',
  'marginwidth': 'marginWidth',
  'marker-end': 'markerEnd',
  'marker-mid': 'markerMid',
  'marker-start': 'markerStart',
  'maxlength': 'maxLength',
  'mediagroup': 'mediaGroup',
  'minlength': 'minLength',
  'nomodule': 'noModule',
  'novalidate': 'noValidate',
  'playsinline': 'playsInline',
  'radiogroup': 'radioGroup',
  'readonly': 'readOnly',
  'rowspan': 'rowSpan',
  'spellcheck': 'spellCheck',
  'srcdoc': 'srcDoc',
  'srclang': 'srcLang',
  'srcset': 'srcSet',
  'stop-color': 'stopColor',
  'stop-opacity': 'stopOpacity',
  'stroke-dasharray': 'strokeDasharray',
  'stroke-dashoffset': 'strokeDashoffset',
  'stroke-linecap': 'strokeLinecap',
  'stroke-linejoin': 'strokeLinejoin',
  'stroke-miterlimit': 'strokeMiterlimit',
  'stroke-opacity': 'strokeOpacity',
  'stroke-width': 'strokeWidth',
  'tabindex': 'tabIndex',
  'text-anchor': 'textAnchor',
  'typemustmatch': 'typeMustMatch',
  'usemap': 'useMap',
  'vector-effect': 'vectorEffect',
  'xlink:href': 'xlinkHref',
  'xlink:title': 'xlinkTitle',
  'xml:space': 'xmlSpace',
  'xmlns:xlink': 'xmlnsXlink',
};

const _eventAttributes = <String>{
  'onblur',
  'onchange',
  'onclick',
  'oncontextmenu',
  'oncopy',
  'oncut',
  'ondblclick',
  'ondrag',
  'ondragend',
  'ondragenter',
  'ondragleave',
  'ondragover',
  'ondragstart',
  'ondrop',
  'onended',
  'onerror',
  'onfocus',
  'oninput',
  'onkeydown',
  'onkeypress',
  'onkeyup',
  'onload',
  'onmousedown',
  'onmouseenter',
  'onmouseleave',
  'onmousemove',
  'onmouseout',
  'onmouseover',
  'onmouseup',
  'onmousewheel',
  'onpaste',
  'onpause',
  'onplay',
  'onreset',
  'onscroll',
  'onselect',
  'onsubmit',
  'ontouchcancel',
  'ontouchend',
  'ontouchmove',
  'ontouchstart',
  'onwheel',
};

const _eventAttributeMap = <String, String>{
  'onblur': 'onBlur',
  'onchange': 'onChange',
  'onclick': 'onClick',
  'oncontextmenu': 'onContextMenu',
  'oncopy': 'onCopy',
  'oncut': 'onCut',
  'ondblclick': 'onDoubleClick',
  'ondrag': 'onDrag',
  'ondragend': 'onDragEnd',
  'ondragenter': 'onDragEnter',
  'ondragleave': 'onDragLeave',
  'ondragover': 'onDragOver',
  'ondragstart': 'onDragStart',
  'ondrop': 'onDrop',
  'onended': 'onEnded',
  'onerror': 'onError',
  'onfocus': 'onFocus',
  'oninput': 'onInput',
  'onkeydown': 'onKeyDown',
  'onkeypress': 'onKeyPress',
  'onkeyup': 'onKeyUp',
  'onload': 'onLoad',
  'onmousedown': 'onMouseDown',
  'onmouseenter': 'onMouseEnter',
  'onmouseleave': 'onMouseLeave',
  'onmousemove': 'onMouseMove',
  'onmouseout': 'onMouseOut',
  'onmouseover': 'onMouseOver',
  'onmouseup': 'onMouseUp',
  'onmousewheel': 'onWheel',
  'onpaste': 'onPaste',
  'onpause': 'onPause',
  'onplay': 'onPlay',
  'onreset': 'onReset',
  'onscroll': 'onScroll',
  'onselect': 'onSelect',
  'onsubmit': 'onSubmit',
  'ontouchcancel': 'onTouchCancel',
  'ontouchend': 'onTouchEnd',
  'ontouchmove': 'onTouchMove',
  'ontouchstart': 'onTouchStart',
  'onwheel': 'onWheel',
};

class HtmlJsxScreen extends StatefulWidget {
  const HtmlJsxScreen({super.key});

  @override
  State<HtmlJsxScreen> createState() => _HtmlJsxScreenState();
}

class _HtmlJsxScreenState extends State<HtmlJsxScreen> {
  String _input =
      '<div class="card" style="color: red; font-size: 14px">\n'
      '  <label for="name">Name</label>\n'
      '  <input id="name" type="text" disabled>\n'
      '  <button onclick="save()">Save</button>\n'
      '</div>';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final output = convertHtmlToJsx(_input);
    return Scaffold(
      appBar: AppBar(title: const Text('HTML to JSX Converter')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Convert HTML markup into JSX with className, htmlFor, camelCase '
            'attributes, inline style objects, event handlers, and comments.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Text('HTML input', style: theme.textTheme.labelLarge),
          const SizedBox(height: 6),
          ThemedCodeEditor(
            initialValue: _input,
            onChanged: (value) => setState(() => _input = value),
            minLines: 8,
            maxLines: 16,
            hint: '<div class="box">...</div>',
          ),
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
                          'JSX output',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      CopyButton(text: output),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ThemedCodeEditor(
                    initialValue: output,
                    onChanged: (_) {},
                    readOnly: true,
                    minLines: 6,
                    maxLines: 14,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          ToolStatusBar(
            info: [
              '${_input.length} → ${output.length} chars',
              '${_input.split('\n').length} input line(s)',
            ],
          ),
        ],
      ),
    );
  }
}
