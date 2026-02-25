import 'package:get/get.dart';
import 'package:wechat/controller/Profile/profile_controller.dart';
import 'package:wechat/controller/app_lifecycle_controller/app_life_controller.dart';
import 'package:wechat/controller/chat/all_chats_controller.dart';
import 'package:wechat/controller/search/user_search_controller.dart';
import 'package:wechat/data/Auth/repository/auth_repository.dart';
import 'package:wechat/data/Auth/services/auth_service.dart';
import 'package:wechat/data/Chat/repository/chat_repository.dart';
import 'package:wechat/data/database/local_database/hive_repository.dart';
import 'package:wechat/data/database/repository/user_repository.dart';
import 'package:wechat/services/connectivity_service.dart';

import '../controller/Auth/auth_controller.dart';
import '../data/service/push_notification_service.dart';

class AuthBindings extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => AuthController());
  }
}

class AppBindings extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => AuthService(), fenix: true);
    Get.lazyPut(() => AuthRepository(), fenix: true);
    Get.lazyPut(() => UserRepository(), fenix: true);
    Get.lazyPut(() => ChatRepository(), fenix: true);
    Get.lazyPut(() => AuthController(), fenix: true);
    // ConnectivityService is a singleton — use permanent so it's never GC'd
    Get.put(ConnectivityService(), permanent: true);
    Get.lazyPut(() => HiveRepository(), fenix: true);
    Get.lazyPut(() => AppLifecycleController(), fenix: true);
    Get.putAsync(() => PushNotificationService().init());
  }
}

class HomeBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => UserSearchController());
    Get.lazyPut(() => ProfileController());
    Get.lazyPut(() => AllChatsController());
    // ChatRepository already registered in AppBindings — lazyPut ensures no duplicates
    Get.lazyPut(() => ChatRepository());
  }
}

class ProfileBindings extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => ProfileController());
  }
}
