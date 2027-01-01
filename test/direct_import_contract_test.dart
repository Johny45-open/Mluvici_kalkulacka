import 'package:flutter_test/flutter_test.dart';
import 'package:mluvici_kalkulacka/main.dart';

void main() {
  test('direct import request requires supported protocol and request id', () {
    expect(
      () => DirectImportRequest.fromJson({
        'protocolVersion': 2,
        'requestId': 'request',
        'nonce': 'nonce',
        'configuration': <String, dynamic>{},
        'statistics': <String, dynamic>{},
      }),
      throwsA(isA<DirectImportException>()),
    );
  });

  test('direct import response includes protocol and request id', () {
    final response = directImportResponse(
      requestId: 'request',
      status: DirectImportStatus.success,
      message: 'ok',
    );
    expect(response['protocolVersion'], directImportProtocolVersion);
    expect(response['requestId'], 'request');
    expect(response['status'], 'success');
  });

  test('direct statistics shape rejects unsupported version', () {
    expect(
      () => validateDirectStatisticsShape({
        'schemaVersion': 2,
        'folders': <dynamic>[],
        'sets': <dynamic>[],
        'currentIndex': 0,
      }),
      throwsA(isA<DirectImportException>()),
    );
  });
}
