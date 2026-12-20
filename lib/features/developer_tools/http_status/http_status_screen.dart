import 'package:flutter/material.dart';

import '../../../core/widgets/shared_widgets.dart';

class HttpStatusInfo {
  const HttpStatusInfo(this.code, this.name, this.description);

  final int code;
  final String name;
  final String description;

  int get statusClass => code ~/ 100;
}

const httpStatusCodes = <HttpStatusInfo>[
  HttpStatusInfo(
    100,
    'Continue',
    'The server received the request headers and the client should continue sending the body.',
  ),
  HttpStatusInfo(
    101,
    'Switching Protocols',
    'The server is switching protocols as requested by the client via Upgrade.',
  ),
  HttpStatusInfo(
    102,
    'Processing',
    'The server has received the request and is still processing it (WebDAV).',
  ),
  HttpStatusInfo(
    103,
    'Early Hints',
    'The server returns preliminary headers before the final response.',
  ),
  HttpStatusInfo(
    200,
    'OK',
    'The request succeeded and the response contains the requested representation.',
  ),
  HttpStatusInfo(
    201,
    'Created',
    'The request succeeded and a new resource was created.',
  ),
  HttpStatusInfo(
    202,
    'Accepted',
    'The request was accepted for processing but is not complete yet.',
  ),
  HttpStatusInfo(
    203,
    'Non-Authoritative Information',
    'The returned metadata came from a transforming proxy rather than the origin server.',
  ),
  HttpStatusInfo(
    204,
    'No Content',
    'The request succeeded and there is no body to return.',
  ),
  HttpStatusInfo(
    205,
    'Reset Content',
    'The client should reset the document view that submitted the request.',
  ),
  HttpStatusInfo(
    206,
    'Partial Content',
    'The response contains only part of the resource requested by a Range header.',
  ),
  HttpStatusInfo(
    207,
    'Multi-Status',
    'The response contains status for multiple independent operations (WebDAV).',
  ),
  HttpStatusInfo(
    208,
    'Already Reported',
    'Members of a DAV binding have already been enumerated in an earlier response.',
  ),
  HttpStatusInfo(
    226,
    'IM Used',
    'The server fulfilled a request using instance manipulations on the representation.',
  ),
  HttpStatusInfo(
    300,
    'Multiple Choices',
    'The request has more than one possible response; the client may choose one.',
  ),
  HttpStatusInfo(
    301,
    'Moved Permanently',
    'The resource has moved permanently to the URL given in Location.',
  ),
  HttpStatusInfo(
    302,
    'Found',
    'The resource is temporarily located at the URL given in Location.',
  ),
  HttpStatusInfo(
    303,
    'See Other',
    'The client should retrieve the result using GET at the URL given in Location.',
  ),
  HttpStatusInfo(
    304,
    'Not Modified',
    'The cached representation is still valid and no body is returned.',
  ),
  HttpStatusInfo(
    305,
    'Use Proxy',
    'The requested resource must be accessed through the proxy in Location.',
  ),
  HttpStatusInfo(
    307,
    'Temporary Redirect',
    'The request should be repeated at the temporary URL in Location with the same method.',
  ),
  HttpStatusInfo(
    308,
    'Permanent Redirect',
    'The request should be repeated permanently at the URL in Location with the same method.',
  ),
  HttpStatusInfo(
    400,
    'Bad Request',
    'The server cannot process the request due to malformed syntax or invalid parameters.',
  ),
  HttpStatusInfo(
    401,
    'Unauthorized',
    'Authentication is required and was missing or invalid.',
  ),
  HttpStatusInfo(
    402,
    'Payment Required',
    'Payment is required to access the resource; reserved for future use.',
  ),
  HttpStatusInfo(
    403,
    'Forbidden',
    'The server understood the request but refuses to authorize it.',
  ),
  HttpStatusInfo(
    404,
    'Not Found',
    'The server cannot find the requested resource.',
  ),
  HttpStatusInfo(
    405,
    'Method Not Allowed',
    'The HTTP method is not supported for the requested resource.',
  ),
  HttpStatusInfo(
    406,
    'Not Acceptable',
    'The resource cannot satisfy the Accept headers sent by the client.',
  ),
  HttpStatusInfo(
    407,
    'Proxy Authentication Required',
    'The client must authenticate with the proxy before making the request.',
  ),
  HttpStatusInfo(
    408,
    'Request Timeout',
    'The server timed out waiting for the client to send the complete request.',
  ),
  HttpStatusInfo(
    409,
    'Conflict',
    'The request conflicts with the current state of the target resource.',
  ),
  HttpStatusInfo(
    410,
    'Gone',
    'The resource is no longer available at the origin server and will not return.',
  ),
  HttpStatusInfo(
    411,
    'Length Required',
    'The server requires a Content-Length header in the request.',
  ),
  HttpStatusInfo(
    412,
    'Precondition Failed',
    'One or more precondition headers evaluated to false on the server.',
  ),
  HttpStatusInfo(
    413,
    'Content Too Large',
    'The request body is larger than the server is willing or able to process.',
  ),
  HttpStatusInfo(
    414,
    'URI Too Long',
    'The request target URI is longer than the server is willing to interpret.',
  ),
  HttpStatusInfo(
    415,
    'Unsupported Media Type',
    'The request payload format is not supported by the server.',
  ),
  HttpStatusInfo(
    416,
    'Range Not Satisfiable',
    'The requested byte range cannot be satisfied for the resource.',
  ),
  HttpStatusInfo(
    417,
    'Expectation Failed',
    'The server cannot meet the expectations given in the Expect header.',
  ),
  HttpStatusInfo(
    418,
    "I'm a teapot",
    'An April Fools status indicating the server is a teapot and cannot brew coffee.',
  ),
  HttpStatusInfo(
    421,
    'Misdirected Request',
    'The request was sent to a server that cannot produce a response for that authority.',
  ),
  HttpStatusInfo(
    422,
    'Unprocessable Content',
    'The request is well-formed but contains semantically invalid instructions.',
  ),
  HttpStatusInfo(
    423,
    'Locked',
    'The target resource is locked (WebDAV).',
  ),
  HttpStatusInfo(
    424,
    'Failed Dependency',
    'The request failed because a previous request in a batch failed.',
  ),
  HttpStatusInfo(
    425,
    'Too Early',
    'The server is unwilling to risk processing a request that may be replayed.',
  ),
  HttpStatusInfo(
    426,
    'Upgrade Required',
    'The client must switch to a different protocol specified in Upgrade.',
  ),
  HttpStatusInfo(
    428,
    'Precondition Required',
    'The origin server requires the request to be conditional.',
  ),
  HttpStatusInfo(
    429,
    'Too Many Requests',
    'The client has sent too many requests in a given amount of time.',
  ),
  HttpStatusInfo(
    431,
    'Request Header Fields Too Large',
    'The request headers exceed limits set by the server.',
  ),
  HttpStatusInfo(
    451,
    'Unavailable For Legal Reasons',
    'The resource is unavailable due to legal demands or censorship.',
  ),
  HttpStatusInfo(
    500,
    'Internal Server Error',
    'The server encountered an unexpected condition preventing the request from completing.',
  ),
  HttpStatusInfo(
    501,
    'Not Implemented',
    'The server does not support the functionality required to fulfill the request.',
  ),
  HttpStatusInfo(
    502,
    'Bad Gateway',
    'An upstream server returned an invalid response to the gateway or proxy.',
  ),
  HttpStatusInfo(
    503,
    'Service Unavailable',
    'The server is temporarily unable to handle the request, often due to load or maintenance.',
  ),
  HttpStatusInfo(
    504,
    'Gateway Timeout',
    'An upstream server did not respond in time to the gateway or proxy.',
  ),
  HttpStatusInfo(
    505,
    'HTTP Version Not Supported',
    'The HTTP protocol version used in the request is not supported by the server.',
  ),
  HttpStatusInfo(
    506,
    'Variant Also Negotiates',
    'Transparent content negotiation caused a circular reference.',
  ),
  HttpStatusInfo(
    507,
    'Insufficient Storage',
    'The server cannot store the representation needed to complete the request.',
  ),
  HttpStatusInfo(
    508,
    'Loop Detected',
    'The server detected an infinite loop while processing the request.',
  ),
  HttpStatusInfo(
    510,
    'Not Extended',
    'Further extensions to the request are required for the server to fulfill it.',
  ),
  HttpStatusInfo(
    511,
    'Network Authentication Required',
    'The client needs to authenticate to gain network access, such as a captive portal.',
  ),
];

HttpStatusInfo? lookupHttpStatus(int code) {
  for (final status in httpStatusCodes) {
    if (status.code == code) return status;
  }
  return null;
}

List<HttpStatusInfo> filterHttpStatuses(String query, {int? statusClass}) {
  final normalized = query.trim().toLowerCase();
  return httpStatusCodes
      .where((status) {
        if (statusClass != null && status.statusClass != statusClass) {
          return false;
        }
        if (normalized.isEmpty) return true;
        final haystack =
            '${status.code} ${status.name} ${status.description}'.toLowerCase();
        return haystack.contains(normalized);
      })
      .toList(growable: false);
}

class HttpStatusScreen extends StatefulWidget {
  const HttpStatusScreen({super.key});

  @override
  State<HttpStatusScreen> createState() => _HttpStatusScreenState();
}

class _HttpStatusScreenState extends State<HttpStatusScreen> {
  String _query = '';
  int? _statusClass;

  Color _classColor(int statusClass) {
    return switch (statusClass) {
      1 => Colors.blueGrey,
      2 => Colors.green,
      3 => Colors.blue,
      4 => Colors.orange,
      5 => Colors.red,
      _ => Colors.grey,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final results = filterHttpStatuses(_query, statusClass: _statusClass);
    return Scaffold(
      appBar: AppBar(title: const Text('HTTP Status Codes')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
            child: TextField(
              decoration: const InputDecoration(
                labelText: 'Search status code or name',
                hintText: '404, redirect, unauthorized...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ChoiceChip(
                    label: const Text('All'),
                    selected: _statusClass == null,
                    onSelected: (_) => setState(() => _statusClass = null),
                  ),
                  for (final statusClass in const [1, 2, 3, 4, 5]) ...[
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: Text('${statusClass}xx'),
                      selected: _statusClass == statusClass,
                      onSelected: (_) => setState(() => _statusClass = statusClass),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Expanded(
            child: results.isEmpty
                ? Center(
                    child: Text(
                      'No matching HTTP status codes.',
                      style: theme.textTheme.bodyMedium,
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                    itemCount: results.length,
                    itemBuilder: (context, index) {
                      final status = results[index];
                      final color = _classColor(status.statusClass);
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 52,
                                padding: const EdgeInsets.symmetric(vertical: 6),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: color.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${status.code}',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: color,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${status.code} ${status.name}',
                                      style: theme.textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      status.description,
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              CopyButton(
                                text: '${status.code} ${status.name}',
                                label: 'Copy',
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
              '${results.length} of ${httpStatusCodes.length} statuses',
              if (_statusClass != null) '${_statusClass}xx',
              'Offline reference',
            ],
          ),
        ],
      ),
    );
  }
}
