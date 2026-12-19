import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../constants/app_constants.dart';

class LiveChatService {
  static Future<Uri?> fetchChatUri({http.Client? client}) async {
    final ownsClient = client == null;
    final transport = client ?? http.Client();
    try {
      final response = await transport
          .get(Uri.parse('${AppConstant.baseUrl}/live-chat-config/'))
          .timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) {
        throw Exception('Unable to load chat configuration');
      }
      final value = jsonDecode(response.body)['data']['tawk_chat_url'];
      if (value == null || value == '') return null;
      if (value is! String ||
          !RegExp(
            r'^https://tawk\.to/chat/[A-Za-z0-9]+/[A-Za-z0-9]+/?$',
          ).hasMatch(value)) {
        throw const FormatException('Invalid chat configuration');
      }
      return Uri.parse(value);
    } finally {
      if (ownsClient) transport.close();
    }
  }
}
