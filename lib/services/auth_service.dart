import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:image_picker/image_picker.dart';
import 'package:insta_clone/models/user_model.dart';
import 'package:insta_clone/services/api_client.dart';
import 'package:insta_clone/services/cloud_storage.dart';
import 'package:insta_clone/services/profile_service.dart';

class AuthService {
  final _auth = FirebaseAuth.instance;

  Stream<User?> get user => _auth.authStateChanges();
  String? get userId => _auth.currentUser?.uid;

  Future<UserModel> get currentUser {
    return ProfileService().getRealtimeUser(userId!);
  }

  // * Login a user
  Future<String> login({
    required String email,
    required String password,
    required BuildContext context,
  }) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
      return "ok";
    } on FirebaseAuthException catch (e) {
      return e.code;
    }
  }

  // * Register a user
  Future<String> register({
    required String email,
    required String password,
    required Map<String, dynamic> profileData,
  }) async {
    try {
      final user = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final imageFile = profileData['avatar'];
      String avatar = "";
      if (imageFile is XFile) {
        avatar = await CloudStorage().uploadImagetoCloud(
          file: imageFile,
          folder: "users",
        );
        // Fall back to "no photo" instead of storing "error".
        if (avatar == "error") avatar = "";
      }

      try {
        await ProfileService().createProfile({
          "id": user.user?.uid,
          ...profileData,
          "avatar": avatar,
        });
      } on ApiException catch (e) {
        // The Firebase user was created before the profile. Remove it so the
        // person can retry (for example after choosing a taken username).
        try {
          await user.user?.delete();
        } catch (_) {}
        return e.code ?? "profile-error";
      }

      return "ok";
    } on FirebaseAuthException catch (e) {
      return e.code;
    } catch (e) {
      return "error";
    }
  }

  // * Logout the user
  Future<String> logout() async {
    try {
      await _auth.signOut();
      return "ok";
    } on FirebaseAuthException catch (e) {
      return e.code;
    }
  }
}
