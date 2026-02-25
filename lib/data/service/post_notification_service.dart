import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:googleapis_auth/auth_io.dart';

class PostNotificationService {
  static final Dio _dio = Dio();

  // Replace with your project ID from the JSON
  static final String _projectId = "myapp-986be";
  static final _scopes = ['https://www.googleapis.com/auth/firebase.messaging'];

  static Future<void> sendNotification({
    required String receiverToken,
    required String senderName,
    required String messageText,
    Map<String, dynamic>? extraData,
  }) async {
    if (receiverToken.isEmpty) {
      debugPrint('Cannot send notification: empty receiver token');
      return;
    }

    try {
      // 1. Load and parse the Service Account JSON from assets
      final String response = await rootBundle.loadString('assets/admin.json');
      final data = json.decode(response) as Map<String, dynamic>;

      // 2. Generate the Access Token
      final accountCredentials = ServiceAccountCredentials.fromJson(data);
      final client = await clientViaServiceAccount(accountCredentials, _scopes);
      final String accessToken = client.credentials.accessToken.data;

      // 3. Send the request via Dio
      await _dio.post(
        'https://fcm.googleapis.com/v1/projects/$_projectId/messages:send',
        options: Options(
          headers: {
            'Authorization': 'Bearer $accessToken',
            'Content-Type': 'application/json',
          },
        ),
        data: {
          'message': {
            'token': receiverToken,
            'notification': {'title': senderName, 'body': messageText},
            'data': extraData ?? {}, // Used for navigation logic
          },
        },
      );

      client.close();
      debugPrint('Notification sent successfully to $receiverToken');
    } catch (e) {
      debugPrint("Error sending notification: $e");
    }
  }
}
