import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:get/get.dart';
import 'package:wechat/data/service/offline_message_handler.dart';
import 'package:wechat/resources/theme/app_theme.dart';
import 'package:wechat/routes/app_bindings.dart';
import 'package:wechat/routes/app_routes.dart';
import 'package:wechat/services/permission_service.dart';

import 'data/database/local_database/hive_repository.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await PermissionService.requestStoragePermission();
  await HiveRepository.init();
  await OfflineMessageHandler().init();
  await dotenv.load(fileName: ".env");
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      debugShowCheckedModeBanner: false,
      theme: WeChatTheme.lightTheme,
      initialRoute: RouteNames.splash,
      initialBinding: AppBindings(),
      getPages: AppRoutes.appRoutes,
    );
  }
}
