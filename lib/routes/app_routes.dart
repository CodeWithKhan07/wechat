import 'package:get/get.dart';
import 'package:wechat/views/Auth/Create_Profile/create_profile_screen.dart';
import 'package:wechat/views/Auth/Login/login_screen.dart';
import 'package:wechat/views/Auth/forgot_password/forgot_password.dart';
import 'package:wechat/views/Auth/sign_up/signup_screen.dart';
import 'package:wechat/views/home/Chats/all_chats.dart';
import 'package:wechat/views/home/Chats/chat_screen.dart';
import 'package:wechat/views/home/Discover/discover_screen.dart';
import 'package:wechat/views/home/Discover/view_profile.dart';
import 'package:wechat/views/home/Profile/profile_page.dart';
import 'package:wechat/views/home/home_screen.dart';
import 'package:wechat/views/splash/splash_screen.dart';

import '../controller/chat/active_chat_controller.dart';
import '../data/models/user_model.dart';
import 'app_bindings.dart';

class RouteNames {
  static final String home = '/home';
  static final String splash = '/splash';
  static final String login = '/login';
  static final String signUp = '/signUp';
  static final String createProfile = '/createProfile';
  static final String forgotPassword = '/forgotPassword';
  static final String allchats = '/allchats';
  static final String discover = '/discover';
  static final String profile = '/profile';
  static final String chatscreen = '/chatscreen';
  static final String viewProfile = '/viewProfile';
}

class AppRoutes {
  static final Transition _transition = Transition.rightToLeft;
  static final Duration _duration = Duration(milliseconds: 500);
  static final appRoutes = [
    GetPage(
      name: RouteNames.splash,
      page: () => SplashScreen(),
      transition: _transition,
      transitionDuration: _duration,
    ),
    GetPage(
      name: RouteNames.home,
      page: () => HomeScreen(),
      transition: _transition,
      transitionDuration: _duration,
      binding: HomeBinding(),
    ),
    GetPage(
      name: RouteNames.chatscreen,
      page: () => ChatScreen(),
      transition: _transition,
      transitionDuration: _duration,
      binding: BindingsBuilder(() {
        final dynamic args = Get.arguments;
        UserModel receiver;

        if (args is UserModel) {
          receiver = args;
        } else if (args is String) {
          // If only userId is passed, create a placeholder
          receiver = UserModel(
            id: args,
            name: 'User',
            email: '',
            username: '',
            profilePicUrl: '',
          );
        } else {
          // Fallback
          receiver = UserModel(
            id: '',
            name: 'User',
            email: '',
            username: '',
            profilePicUrl: '',
          );
        }

        Get.put(ActiveChatController(receiver: receiver));
      }),
    ),
    GetPage(
      name: RouteNames.login,
      page: () => LoginScreen(),
      transition: _transition,
      // binding: AuthBindings(),
      transitionDuration: _duration,
    ),
    GetPage(
      name: RouteNames.signUp,
      page: () => SignupScreen(),
      transition: _transition,
      // binding: AuthBindings(),
      transitionDuration: _duration,
    ),
    GetPage(
      name: RouteNames.createProfile,
      page: () => CreateProfileScreen(),
      transition: _transition,
      transitionDuration: _duration,
      binding: ProfileBindings(),
    ),
    GetPage(
      name: RouteNames.forgotPassword,
      page: () => ForgotPasswordScreen(),
      transition: _transition,
      transitionDuration: _duration,
    ),
    GetPage(
      name: RouteNames.allchats,
      page: () => AllChatsScreen(),
      transition: _transition,
      transitionDuration: _duration,
    ),
    GetPage(
      name: RouteNames.discover,
      page: () => DiscoverScreen(),
      transition: _transition,
      transitionDuration: _duration,
    ),
    GetPage(
      name: RouteNames.profile,
      page: () => ProfileViewScreen(),
      transition: _transition,
      transitionDuration: _duration,
    ),
    GetPage(
      name: RouteNames.viewProfile,
      page: () => ViewProfile(),
      transition: _transition,
      transitionDuration: _duration,
    ),
  ];
}
