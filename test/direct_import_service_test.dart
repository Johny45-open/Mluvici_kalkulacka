import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mluvici_kalkulacka/main.dart';

void main() {
  test('health endpoint responds on loopback', () async {
    final service = DirectImportService(
      port: 0,
      onImport: (_) async => <String, dynamic>{},
    );
    await service.start();
    final port = service.boundPort;
    final client = HttpClient();
    try {
      final request = await client.getUrl(
        Uri.parse('http://127.0.0.1:$port/v1/health'),
      );
      final response = await request.close();
      final body =
          jsonDecode(await response.transform(utf8.decoder).join())
              as Map<String, dynamic>;
      expect(response.statusCode, HttpStatus.ok);
      expect(body['status'], 'ready');
      expect(body['nonce'], isA<String>());
    } finally {
      client.close(force: true);
      await service.stop();
    }
  });
}
