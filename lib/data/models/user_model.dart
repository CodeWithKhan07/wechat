import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hive/hive.dart';

part 'user_model.g.dart';

@HiveType(typeId: 3)
class UserModel {
  @HiveField(0)
  final String? id;
  @HiveField(1)
  final String email;
  @HiveField(2)
  final String name;
  @HiveField(3)
  final String username;
  @HiveField(4)
  final String profilePicUrl;
  @HiveField(5)
  final String? pushToken;
  @HiveField(6)
  final bool isOnline;
  @HiveField(7)
  final DateTime? lastOnline;

  UserModel({
    this.id,
    required this.email,
    required this.name,
    required this.username,
    required this.profilePicUrl,
    this.pushToken,
    this.isOnline = false,
    this.lastOnline,
  });

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'],
      email: map['email'] ?? '',
      name: map['name'] ?? '',
      username: map['username'] ?? '',
      profilePicUrl: map['profilePicUrl'] ?? '',
      pushToken: map['push_token'],
      isOnline: map['isOnline'] ?? false,
      lastOnline: map['lastOnline'] != null
          ? (map['lastOnline'] is Timestamp
                ? (map['lastOnline'] as Timestamp).toDate()
                : DateTime.tryParse(map['lastOnline'].toString()))
          : null,
    );
  }

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
    id: json['id'],
    email: json['email'] ?? '',
    name: json['name'] ?? '',
    username: json['username'] ?? '',
    profilePicUrl: json['profilePicUrl'] ?? '',
    pushToken: json['push_token'],
    isOnline: json['isOnline'] ?? false,
    lastOnline: json['lastOnline'] != null
        ? DateTime.parse(json['lastOnline'])
        : null,
  );

  factory UserModel.fromSnapshot(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? {};
    return UserModel(
      id: snapshot.id,
      email: data['email'] ?? '',
      name: data['name'] ?? '',
      username: data['username'] ?? '',
      profilePicUrl: data['profilePicUrl'] ?? '',
      pushToken: data['push_token'],
      isOnline: data['isOnline'] ?? false,
      lastOnline: data['lastOnline'] != null
          ? (data['lastOnline'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'email': email,
      'name': name,
      // NEW: Added for case-insensitive searching by Name
      'name_lowercase': name.toLowerCase(),
      'username': username,
      'username_lowercase': username.toLowerCase(),
      'profilePicUrl': profilePicUrl,
      'push_token': pushToken,
      'isOnline': isOnline,
      'lastOnline': lastOnline != null
          ? Timestamp.fromDate(lastOnline!)
          : FieldValue.serverTimestamp(),
    };
  }
}
