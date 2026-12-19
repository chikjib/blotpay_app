import 'package:blotpay/screens/services/live_chat_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('loads current backend chat link without authentication', () async {
    var link = 'https://tawk.to/chat/property1/widget1';
    final client = MockClient((request) async {
      expect(request.url.path, '/v1/live-chat-config/');
      expect(request.headers.containsKey('authorization'), isFalse);
      return http.Response('{"data":{"tawk_chat_url":"$link"}}', 200);
    });
    expect(
      (await LiveChatService.fetchChatUri(client: client)).toString(),
      link,
    );
    link = 'https://tawk.to/chat/property2/widget2';
    expect(
      (await LiveChatService.fetchChatUri(client: client)).toString(),
      link,
    );
  });

  test('empty config disables chat', () async {
    expect(
      await LiveChatService.fetchChatUri(
        client: MockClient(
          (_) async => http.Response('{"data":{"tawk_chat_url":""}}', 200),
        ),
      ),
      isNull,
    );
  });

  test('rejects unsafe links and failed responses', () async {
    for (final link in [
      'https://tawk.to.evil.com/chat/a/b',
      'http://tawk.to/chat/a/b',
      'javascript:alert(1)',
    ]) {
      await expectLater(
        LiveChatService.fetchChatUri(
          client: MockClient(
            (_) async =>
                http.Response('{"data":{"tawk_chat_url":"$link"}}', 200),
          ),
        ),
        throwsFormatException,
      );
    }
    await expectLater(
      LiveChatService.fetchChatUri(
        client: MockClient((_) async => http.Response('unavailable', 503)),
      ),
      throwsException,
    );
  });
}
