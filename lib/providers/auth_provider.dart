
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../data/services/auth_service.dart';

class AppAuthProvider extends ChangeNotifier {

    Future<void> updateProfilePhoto(String url) async {
      await _authService.updateProfilePhoto(url);
      await _fetchUserProfile();
      notifyListeners();
    }
  final AuthService _authService = AuthService();

  User? _user;
  bool _isLoading = false;
  String? _errorMessage;

  // Firestore profile fields
  String? _displayName;
  String? _photoUrl;
  String? _email;
  bool _isAdmin = false;

  User? get user => _user;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _user != null;
  String get displayName => _displayName ?? _user?.displayName ?? 'Guest';
  String get photoUrl => _photoUrl ?? '';
  String get email => _email ?? _user?.email ?? '';
  bool get isAdmin => _isAdmin;


  AppAuthProvider() {
    // Listen for auth state changes
    _authService.authStateChanges.listen((user) async {
      _user = user;
      if (user != null) {
        await _fetchUserProfile();
      } else {
        _displayName = null;
        _photoUrl = null;
        _email = null;
        _isAdmin = false;
      }
      notifyListeners();
    });
  }

  Future<void> _fetchUserProfile() async {
    final data = await _authService.getUserProfile();
    if (data != null) {
      _displayName = data['displayName'] ?? _user?.displayName ?? 'Guest';
      _photoUrl = data['photoUrl'] ?? '';
      _email = data['email'] ?? _user?.email ?? '';
      _isAdmin = await _authService.isAdmin();
    }
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _setError(String? message) {
    _errorMessage = message;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  /// Sign in with email and password
  Future<bool> signIn(String email, String password) async {
    _setLoading(true);
    _setError(null);
    try {
      await _authService.signIn(email: email, password: password);
      await _fetchUserProfile();
      _setLoading(false);
      return true;
    } on FirebaseAuthException catch (e) {
      _setError(AuthService.getErrorMessage(e));
      _setLoading(false);
      return false;
    } catch (e) {
      _setError('An unexpected error occurred.');
      _setLoading(false);
      return false;
    }
  }

  /// Register a new user
  Future<bool> signUp(String email, String password, String displayName) async {
    _setLoading(true);
    _setError(null);
    try {
      await _authService.signUp(
        email: email,
        password: password,
        displayName: displayName,
      );
      await _fetchUserProfile();
      _setLoading(false);
      return true;
    } on FirebaseAuthException catch (e) {
      _setError(AuthService.getErrorMessage(e));
      _setLoading(false);
      return false;
    } catch (e) {
      _setError('An unexpected error occurred.');
      _setLoading(false);
      return false;
    }
  }

  /// Sign out
  Future<void> signOut() async {
    await _authService.signOut();
    _user = null;
    _displayName = null;
    _photoUrl = null;
    _email = null;
    _isAdmin = false;
    notifyListeners();
  }
}
