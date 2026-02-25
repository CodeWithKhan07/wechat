import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:wechat/data/database/repository/user_repository.dart';

import '../../controller/chat/active_chat_controller.dart';
import '../models/user_model.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('FCM background message: ${message.messageId}');
}

@pragma('vm:entry-point')
void onDidReceiveBackgroundNotificationResponse(NotificationResponse response) {
  debugPrint('Background notification tap payload: ${response.payload}');
}

// ---------------------------------------------------------------------------

class PushNotificationService extends GetxService {
  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final UserRepository userRepository = Get.find<UserRepository>();
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  final GetStorage _storage = GetStorage();
  static const String _tokenKey = 'fcm_token';
  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'chat_messages',
    'Chat Messages',
    description: 'Notifications for incoming chat messages',
    importance: Importance.max,
  );

  static PushNotificationService get to => Get.find();

  Future<PushNotificationService> init() async {
    await _setupLocalNotifications();
    await _requestPermissions();
    _listenToFcmMessages();
    final details = await _localNotifications.getNotificationAppLaunchDetails();
    if (details != null && details.didNotificationLaunchApp) {
      _navigateToChat(details.notificationResponse?.payload);
    }

    // 2. Check if FCM opened the app
    final initialMsg = await _fcm.getInitialMessage();
    if (initialMsg != null) {
      _navigateToChat(initialMsg.data['senderId']);
    }
    return this;
  }

  Future<void> setupToken(String userId) async {
    final token = await _fcm.getToken();
    if (token != null) await _updateUserToken(userId, token);

    // FCM can rotate the token at any time.
    _fcm.onTokenRefresh.listen((t) => _updateUserToken(userId, t));
  }

  /// Call on logout.
  Future<void> clearTokenCache() async => _storage.remove(_tokenKey);

  // ─── Setup ─────────────────────────────────────────────────────────────────

  Future<void> _setupLocalNotifications() async {
    await _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(_channel);
    const initSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );

    await _localNotifications.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: _onForegroundTap,
      // Top-level function — handles taps when the app was terminated.
      onDidReceiveBackgroundNotificationResponse:
          onDidReceiveBackgroundNotificationResponse,
    );
  }

  Future<void> _requestPermissions() async {
    await _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
    final settings = await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    debugPrint('FCM permission: ${settings.authorizationStatus}');
    await _fcm.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );
  }

  void _listenToFcmMessages() {
    FirebaseMessaging.onMessage.listen((RemoteMessage msg) {
      if (msg.notification != null) {
        _showLocalNotification(msg.notification!, msg.data);
      }
    });

    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage msg) {
      _navigateToChat(msg.data['chatId'] as String?);
    });
    _fcm.getInitialMessage().then((RemoteMessage? msg) {
      if (msg != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _navigateToChat(msg.data['chatId'] as String?);
        });
      }
    });
  }

  void _showLocalNotification(
    RemoteNotification notification,
    Map<String, dynamic> data,
  ) {
    _localNotifications.show(
      id: notification.hashCode,
      title: notification.title,
      body: notification.body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.max,
          priority: Priority.high,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      payload: data['chatId'] as String?,
    );
  }

  void _onForegroundTap(NotificationResponse response) {
    _navigateToChat(response.payload);
  }

  void _navigateToChat(String? senderId) async {
    if (senderId == null || senderId.isEmpty) return;

    // Avoid duplicate navigation if already on the screen
    if (Get.currentRoute == '/chat_screen') {
      final currentController = Get.find<ActiveChatController>();
      if (currentController.receiver.id == senderId) return;
    }

    // Fetch User Data to pass to the Controller
    try {
      final UserModel? senderData = await userRepository.getUserData(
        userid: senderId,
      );
      if (senderData != null) {
        // Navigate and pass the UserModel as an argument
        Get.toNamed(
          '/chat_screen',
          arguments: senderData,
          preventDuplicates: false,
        );
      }
    } catch (e) {
      debugPrint("Navigation Error: $e");
    }
  }

  Future<void> _updateUserToken(String userId, String token) async {
    try {
      final cached = _storage.read<String>(_tokenKey);
      if (token != cached) {
        debugPrint('FCM token changed — syncing...');
        await userRepository.updatePushToken(userId, token);
        await _storage.write(_tokenKey, token);
      } else {
        debugPrint('FCM token already up to date.');
      }
    } catch (e) {
      debugPrint('Error syncing FCM token: $e');
    }
  }
}
