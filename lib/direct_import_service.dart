part of 'main.dart';

typedef DirectImportHandler =
    Future<Map<String, dynamic>> Function(Map<String, dynamic> request);

class DirectImportService {
  static const int defaultPort = 43127;

  final DirectImportHandler onImport;
  final int port;
  HttpServer? _server;
  bool _accepting = false;
  String? _activeNonce;

  DirectImportService({required this.onImport, this.port = defaultPort});

  bool get isRunning => _server != null;
  int get boundPort => _server?.port ?? port;

  Future<void> start() async {
    if (_server != null) return;
    _server = await HttpServer.bind(
      InternetAddress.loopbackIPv4,
      port,
      shared: false,
    );
    _accepting = true;
    unawaited(_listen());
  }

  Future<void> stop() async {
    _accepting = false;
    final server = _server;
    _server = null;
    await server?.close(force: true);
  }

  Future<void> _listen() async {
    final server = _server;
    if (server == null) return;
    await for (final request in server) {
      if (!_accepting || identical(server, _server) == false) {
        await request.response.close();
        continue;
      }
      unawaited(_handle(request));
    }
  }

  Future<void> _handle(HttpRequest request) async {
    try {
      if (request.method == 'GET' && request.uri.path == '/v1/health') {
        _activeNonce = _generateNonce();
        await _jsonResponse(request, 200, {
          'protocolVersion': directImportProtocolVersion,
          'status': 'ready',
          'foreground': true,
          'nonce': _activeNonce,
        });
        return;
      }
      if (request.method != 'POST' || request.uri.path != '/v1/import') {
        await _jsonResponse(request, 404, {
          'protocolVersion': directImportProtocolVersion,
          'status': 'not_found',
          'message': 'Neznámý endpoint.',
        });
        return;
      }
      final contentLength = request.contentLength;
      if (contentLength < 0 || contentLength > maxDirectImportBytes) {
        await _jsonResponse(request, 413, {
          'protocolVersion': directImportProtocolVersion,
          'requestId': '',
          'status': 'invalid_request',
          'message': 'Požadavek překračuje povolenou velikost.',
        });
        return;
      }
      final bytes = await request
          .fold<List<int>>(<int>[], (data, chunk) {
            data.addAll(chunk);
            if (data.length > maxDirectImportBytes) {
              throw const DirectImportException(
                DirectImportStatus.invalidRequest,
                'Požadavek překračuje povolenou velikost.',
              );
            }
            return data;
          })
          .timeout(const Duration(seconds: 15));
      dynamic decoded;
      try {
        decoded = jsonDecode(utf8.decode(bytes));
      } catch (_) {
        throw const DirectImportException(
          DirectImportStatus.invalidRequest,
          'Požadavek není platný JSON.',
        );
      }
      if (decoded is! Map || !directImportJsonDepthValid(decoded)) {
        throw const DirectImportException(
          DirectImportStatus.invalidRequest,
          'Požadavek překračuje povolenou hloubku nebo není objekt.',
        );
      }
      final raw = Map<String, dynamic>.from(decoded);
      final nonce = raw['nonce'];
      if (nonce is! String || nonce != _activeNonce) {
        throw const DirectImportException(
          DirectImportStatus.invalidRequest,
          'Jednorázový nonce je neplatný nebo vypršel.',
        );
      }
      _activeNonce = null;
      final response = await onImport(raw);
      await _jsonResponse(request, 200, response);
    } on DirectImportException catch (error) {
      await _jsonResponse(request, 400, error.response(''));
    } catch (_) {
      await _jsonResponse(request, 500, {
        'protocolVersion': directImportProtocolVersion,
        'requestId': '',
        'status': 'internal_error',
        'message': 'Interní chyba kalkulačky.',
      });
    }
  }

  Future<void> _jsonResponse(
    HttpRequest request,
    int statusCode,
    Map<String, dynamic> body,
  ) async {
    request.response.statusCode = statusCode;
    request.response.headers.contentType = ContentType.json;
    request.response.write(jsonEncode(body));
    await request.response.close();
  }

  String _generateNonce() {
    final random = math.Random.secure();
    return List<String>.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }
}
