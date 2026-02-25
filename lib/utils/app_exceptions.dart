class AuthException implements Exception {
  final String message;

  AuthException(this.message);

  factory AuthException.fromCode(String code) {
    switch (code.toLowerCase().trim()) {
      case 'user-not-found':
      case 'invalid-credential':
        return AuthException("Account doesn't exist. Please check your email.");
      case 'wrong-password':
      case 'invalid-password':
        return AuthException("Incorrect password. Please try again.");
      case 'invalid-email':
        return AuthException("Invalid email address format.");
      case 'email-already-in-use':
        return AuthException(
          "Email is already registered. Please sign in instead.",
        );
      case 'weak-password':
        return AuthException(
          "Password is too weak. Use 6+ characters with mix of letters and numbers.",
        );
      case 'operation-not-allowed':
        return AuthException("Email/password accounts are not enabled.");

      // Account Status Errors
      case 'user-disabled':
        return AuthException("This account has been disabled.");
      case 'account-exists-with-different-credential':
        return AuthException(
          "An account already exists with this email using a different method.",
        );

      // Rate Limiting & Network Errors
      case 'too-many-requests':
        return AuthException(
          "Too many login attempts. Please try again later.",
        );
      case 'network-request-failed':
        return AuthException(
          "Network error. Please check your internet connection.",
        );
      case 'timeout':
        return AuthException("Request timed out. Please try again.");

      // Password Reset Errors
      case 'invalid-action-code':
        return AuthException("Invalid or expired reset link.");
      case 'expired-action-code':
        return AuthException("Password reset link has expired.");

      // Google Sign-In Errors
      case 'popup-blocked':
        return AuthException("Sign-in popup was blocked. Please allow popups.");
      case 'popup-closed-by-user':
        return AuthException("Sign-in was cancelled.");
      case 'unauthorized-domain':
        return AuthException("This domain is not authorized.");

      default:
        return AuthException("Authentication failed. Please try again.");
    }
  }

  @override
  String toString() => message;
}

class UploadException implements Exception {
  final String message;

  UploadException(this.message);

  factory UploadException.fromCode(String code) {
    switch (code.toLowerCase().trim()) {
      case 'storage-full':
        return UploadException("Storage is full. Please delete some files.");
      case 'permission-denied':
        return UploadException("Permission denied. Cannot upload file.");
      case 'unauthenticated':
        return UploadException("Authentication required. Please sign in.");
      case 'invalid-argument':
        return UploadException("Invalid file. Please check and try again.");
      case 'retry-limit-exceeded':
        return UploadException("Upload failed. Please try again.");
      default:
        return UploadException("Upload failed. Please try again.");
    }
  }

  @override
  String toString() => message;
}

class DatabaseExceptions implements Exception {
  final String message;

  DatabaseExceptions(this.message);

  factory DatabaseExceptions.fromCode(String code) {
    switch (code) {
      case 'permission-denied':
        return DatabaseExceptions("You don't have permission to do this.");
      case 'not-found':
        return DatabaseExceptions("The requested item was not found.");
      case 'unavailable':
        return DatabaseExceptions("The service is currently unavailable.");
      case 'deadline-exceeded':
        return DatabaseExceptions("Request timed out. Try again.");
      case 'already-exists':
        return DatabaseExceptions("This record already exists.");
      case 'resource-exhausted':
        return DatabaseExceptions("Quota exceeded. Please contact support.");
      case 'failed-precondition':
        return DatabaseExceptions("Operation failed. System not ready.");
      case 'aborted':
        return DatabaseExceptions("The operation was aborted.");
      default:
        return DatabaseExceptions("A database error occurred.");
    }
  }

  @override
  String toString() => message;
}
