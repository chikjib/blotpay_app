import 'dart:convert';
import 'package:flutter/material.dart';
import '../../helpers/auth_helpers.dart';
import '../../utils/format_errors.dart';

class PayvesselApiException implements Exception {
  final String message;
  final Map<String, dynamic> body;
  final int statusCode;
  PayvesselApiException(this.message, this.body, [this.statusCode = 400]);
  @override
  String toString() => message;
}

class PayvesselApi {
  String _errorMessage(dynamic body) {
    final messages = extractErrorMessages(body);
    return messages.isEmpty
        ? 'Unable to complete your request. Please try again.'
        : messages.join('\n');
  }

  Future<Map<String, dynamic>> getObject(
    String path, {
    BuildContext? context,
  }) async {
    final response = await authGet(path, context: context);
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw PayvesselApiException(
        _errorMessage(body),
        body,
        response.statusCode,
      );
    }
    return body;
  }

  Future<List<dynamic>> getList(String path, {BuildContext? context}) async {
    final response = await authGet(path, context: context);
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw PayvesselApiException(
        _errorMessage(body),
        body,
        response.statusCode,
      );
    }
    final data = body['data'];
    if (data is List) return data;
    if (data is Map) return data.values.toList();
    return [];
  }

  Future<Map<String, dynamic>> post(
    String path,
    Map<String, dynamic> payload,
    BuildContext context,
  ) async {
    final response = await authPost(path, payload, context: context);
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw PayvesselApiException(
        _errorMessage(body),
        body,
        response.statusCode,
      );
    }
    return body;
  }
}
