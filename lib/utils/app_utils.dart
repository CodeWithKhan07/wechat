import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:intl/intl.dart';

class AppUtils {
  static void showToast({required String msg}) {
    Fluttertoast.showToast(msg: msg);
  }

  static String formatChatTimestamp(dynamic time) {
    DateTime dateTime;

    // Handle Firestore Timestamp
    if (time is Timestamp) {
      dateTime = time.toDate();
    }
    // Handle standard DateTime
    else if (time is DateTime) {
      dateTime = time;
    } else {
      return "";
    }

    final now = DateTime.now();
    final difference = now.difference(dateTime).inDays;

    if (difference == 0) {
      return DateFormat('hh:mm a').format(dateTime);
    } else if (difference == 1) {
      return "Yesterday";
    } else if (difference < 7) {
      return DateFormat('EEEE').format(dateTime); // e.g., Monday
    } else {
      return DateFormat('dd/MM/yy').format(dateTime);
    }
  }
}
