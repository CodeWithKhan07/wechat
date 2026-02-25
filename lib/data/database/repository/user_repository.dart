import 'dart:async';
import 'dart:developer';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';

import '../../../utils/app_exceptions.dart';
import '../../models/user_model.dart';

class UserRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseDatabase _rtdb = FirebaseDatabase.instance;
  StreamSubscription? _presenceSubscription;

  Future<void> setupRTDBPresence(String userId) async {
    try {
      // Cancel any previous listener to avoid duplicates
      await _presenceSubscription?.cancel();

      final ref = _rtdb.ref('presence/$userId');
      final connectedRef = _rtdb.ref('.info/connected');

      _presenceSubscription = connectedRef.onValue.listen((event) async {
        final connected = event.snapshot.value as bool? ?? false;
        if (!connected) return;

        // Register onDisconnect BEFORE setting online — avoids race condition.
        await ref.onDisconnect().set({
          'isOnline': false,
          'lastOnline': ServerValue.timestamp,
        });

        // Now announce as online.
        await ref.set({'isOnline': true, 'lastOnline': ServerValue.timestamp});

        // Mirror to Firestore so existing UI reads still work.
        _mirrorPresenceToFirestore(userId, true);
        debugPrint('[Presence] $userId is ONLINE (RTDB)');
      });
    } catch (e) {
      debugPrint('[Presence] setupRTDBPresence error: $e');
    }
  }

  Stream<bool> watchUserOnlineStatus(String userId) {
    return _rtdb
        .ref('presence/$userId/isOnline')
        .onValue
        .map((event) => event.snapshot.value as bool? ?? false)
        .handleError((e) {
          debugPrint('[Presence] watchUserOnlineStatus error: $e');
          return false;
        });
  }

  Stream<List<UserModel>> watchAllUsers(String currentUid) {
    return _firestore
        .collection('users')
        .where('id', isNotEqualTo: currentUid) // Optional: filter out self
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => UserModel.fromMap(doc.data()..['id'] = doc.id))
              .toList(),
        );
  }

  // 2. Listen to a single user document
  Stream<UserModel?> watchUser(String userId) {
    return _firestore.collection('users').doc(userId).snapshots().map((
      snapshot,
    ) {
      if (snapshot.exists && snapshot.data() != null) {
        return UserModel.fromMap(snapshot.data()!..['id'] = snapshot.id);
      }
      return null;
    });
  }

  Stream<Map<String, dynamic>> watchUserPresence(String userId) {
    return _rtdb
        .ref('presence/$userId')
        .onValue
        .map((event) {
          final data = event.snapshot.value;
          if (data is Map) {
            return Map<String, dynamic>.from(data);
          }
          return <String, dynamic>{'isOnline': false};
        })
        .handleError((e) {
          debugPrint('[Presence] watchUserPresence error: $e');
          return <String, dynamic>{'isOnline': false};
        });
  }

  Future<void> setOffline(String userId) async {
    try {
      await _rtdb.ref('presence/$userId').set({
        'isOnline': false,
        'lastOnline': ServerValue.timestamp,
      });
      _mirrorPresenceToFirestore(userId, false);
      debugPrint('[Presence] $userId is OFFLINE (RTDB)');
    } catch (e) {
      debugPrint('[Presence] setOffline error: $e');
    }
  }

  void _mirrorPresenceToFirestore(String userId, bool isOnline) {
    _firestore
        .collection('users')
        .doc(userId)
        .update({
          'isOnline': isOnline,
          'lastOnline': FieldValue.serverTimestamp(),
        })
        .catchError((e) {
          debugPrint('[Presence] Firestore mirror error: $e');
        });
  }


  Future<void> setTyping({
    required String chatId,
    required String userId,
    required bool isTyping,
  }) async {
    try {
      final ref = _rtdb.ref('typing/$chatId/$userId');
      await ref.onDisconnect().set(false);
      await ref.set(isTyping);
    } catch (e) {
      debugPrint('[Typing] setTyping error: $e');
    }
  }

  Stream<bool> watchTypingStatus({
    required String chatId,
    required String userId,
  }) {
    return _rtdb
        .ref('typing/$chatId/$userId')
        .onValue
        .map((event) => event.snapshot.value as bool? ?? false)
        .handleError((e) {
          debugPrint('[Typing] watchTypingStatus error: $e');
          return false;
        });
  }

  Future<void> clearTyping({
    required String chatId,
    required String userId,
  }) async {
    try {
      await _rtdb.ref('typing/$chatId/$userId').set(false);
    } catch (e) {
      debugPrint('[Typing] clearTyping error: $e');
    }
  }

  Future<List<UserModel>> getAllUsers(String currentUserUid) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .where(FieldPath.documentId, isNotEqualTo: currentUserUid)
          .limit(10)
          .get();
      return snapshot.docs.map((doc) => UserModel.fromSnapshot(doc)).toList();
    } on FirebaseException catch (e) {
      throw DatabaseExceptions(e.code);
    } catch (e) {
      debugPrint('[UserRepo] getAllUsers error: $e');
      throw Exception(e.toString());
    }
  }

  Future<void> saveUser(UserModel user) async {
    try {
      await _firestore.collection('users').doc(user.id).set(user.toJson());
    } on FirebaseException catch (e) {
      throw DatabaseExceptions(e.code);
    } catch (e) {
      throw Exception(e.toString());
    }
  }

  Future<bool> checkUserProfile(String id) async {
    final user = await getUserData(userid: id);
    return user != null;
  }

  Future<bool> isUsernameTaken(String username) async {
    final result = await _firestore
        .collection('users')
        .where('username_lowercase', isEqualTo: username.toLowerCase())
        .get();
    return result.docs.isNotEmpty;
  }

  Future<List<UserModel>> searchUsers(
    String query,
    String currentUserUid,
  ) async {
    try {
      final searchKey = query.toLowerCase();
      final Map<String, UserModel> userMap = {};
      try {
        final results = await _firestore
            .collection('users')
            .where('username_lowercase', isGreaterThanOrEqualTo: searchKey)
            .where(
              'username_lowercase',
              isLessThanOrEqualTo: '$searchKey\uf8ff',
            )
            .limit(10)
            .get();
        for (final doc in results.docs) {
          if (doc.id != currentUserUid) {
            userMap[doc.id] = UserModel.fromSnapshot(doc);
          }
        }
      } catch (e) {
        debugPrint('[UserRepo] Username search error: $e');
      }

      // Search by name
      try {
        final results = await _firestore
            .collection('users')
            .where('name_lowercase', isGreaterThanOrEqualTo: searchKey)
            .where('name_lowercase', isLessThanOrEqualTo: '$searchKey\uf8ff')
            .limit(10)
            .get();
        for (final doc in results.docs) {
          if (doc.id != currentUserUid) {
            userMap[doc.id] = UserModel.fromSnapshot(doc);
          }
        }
      } catch (e) {
        debugPrint('[UserRepo] Name search error: $e');
      }

      if (userMap.isEmpty && query.isNotEmpty) {
        try {
          final all = await _firestore.collection('users').limit(100).get();
          for (final doc in all.docs) {
            if (doc.id != currentUserUid) {
              final user = UserModel.fromSnapshot(doc);
              if (user.name.toLowerCase().contains(searchKey) ||
                  user.username.toLowerCase().contains(searchKey) ||
                  user.email.toLowerCase().contains(searchKey)) {
                userMap[doc.id] = user;
              }
            }
          }
        } catch (e) {
          debugPrint('[UserRepo] Fallback search error: $e');
        }
      }

      return userMap.values.toList();
    } catch (e) {
      debugPrint('[UserRepo] searchUsers fatal: $e');
      throw Exception('Search failed: $e');
    }
  }

  Future<void> updatePushToken(String userId, String token) async {
    try {
      await _firestore.collection('users').doc(userId).update({
        'push_token': token,
      });
    } on FirebaseException catch (e) {
      throw DatabaseExceptions(e.code);
    } catch (e) {
      throw Exception(e.toString());
    }
  }

  Future<void> updateUserStatus(String userId, bool isOnline) async {
    try {
      await _firestore.collection('users').doc(userId).update({
        'isOnline': isOnline,
        'lastOnline': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('[UserRepo] updateUserStatus error: $e');
    }
  }

  Future<void> updateUser(UserModel user) async {
    try {
      await _firestore.collection('users').doc(user.id).update(user.toJson());
    } on FirebaseException catch (e) {
      throw DatabaseExceptions(e.code);
    } catch (e) {
      throw Exception(e.toString());
    }
  }

  Future<UserModel?> getUserData({required String userid}) async {
    try {
      final doc = await _firestore.collection('users').doc(userid).get();
      if (doc.exists) return UserModel.fromSnapshot(doc);
      log('[UserRepo] User $userid does not exist');
      return null;
    } on FirebaseException catch (e) {
      throw DatabaseExceptions(e.code);
    } catch (e) {
      throw Exception(e.toString());
    }
  }

  Stream<UserModel?> getCurrentUserStream(String userId) {
    return _firestore.collection('users').doc(userId).snapshots().map((snap) {
      if (snap.exists) return UserModel.fromSnapshot(snap);
      return null;
    });
  }

  Stream<UserModel?> getUserStream(String userId) {
    return _firestore.collection('users').doc(userId).snapshots().map((snap) {
      if (snap.exists) return UserModel.fromSnapshot(snap);
      return null;
    });
  }
}
