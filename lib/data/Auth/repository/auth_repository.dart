import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../utils/app_exceptions.dart';
import '../services/auth_service.dart';

class AuthRepository {
  final AuthService authService = AuthService();

  Future<UserCredential?> loginWithEmailandPass({
    required String email,
    required String password,
  }) async {
    try {
      return await authService.signIn(email, password);
    } on FirebaseAuthException catch (e) {
      throw AuthException.fromCode(e.code);
    } catch (_) {
      throw AuthException("An unexpected error occurred.");
    }
  }

  Future<UserCredential?> signupWithEmailandPass({
    required String email,
    required String password,
  }) async {
    try {
      return await authService.signUp(email, password);
    } on FirebaseAuthException catch (e) {
      throw AuthException.fromCode(e.code);
    } catch (_) {
      throw AuthException("An unexpected error occurred.");
    }
  }

  Future<UserCredential?> loginWithGoogle() async {
    try {
      return await authService.signInWithGoogle();
    } on FirebaseAuthException catch (e) {
      throw AuthException.fromCode(e.code);
    } on GoogleSignInException catch (e) {
      throw AuthException("Google Sign-In failed: ${e.toString()}");
    } catch (_) {
      throw AuthException(
        "An error occurred during Google Sign-In. Please try again.",
      );
    }
  }

  Future<void> logOut() async {
    try {
      await authService.logOut();
    } on FirebaseAuthException catch (e) {
      throw AuthException.fromCode(e.code);
    } catch (_) {
      throw AuthException("Logout failed. Please try again.");
    }
  }

  Future<void> forgotPassword({required String email}) async {
    try {
      return authService.forgotPassword(email);
    } on FirebaseAuthException catch (e) {
      throw AuthException.fromCode(e.code);
    } catch (_) {
      throw AuthException("An unexpected error occurred.");
    }
  }
}
