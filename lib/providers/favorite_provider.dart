import 'package:flutter/material.dart';
import '../data/models/local_booking_model.dart';
import '../data/services/sqlite_service.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FavoriteProvider extends ChangeNotifier {
  final SqliteService _sqliteService = SqliteService();
  List<FavoriteMovieModel> _favorites = [];
  bool _isLoading = false;

  List<FavoriteMovieModel> get favorites => _favorites;
  bool get isLoading => _isLoading;

  Future<void> loadFavorites(String userId) async {
    _isLoading = true;
    notifyListeners();
    _favorites = await _sqliteService.getAllFavorites(userId);
    _isLoading = false;
    notifyListeners();
  }

  Future<void> addFavorite(FavoriteMovieModel movie) async {
    await _sqliteService.insertFavorite(movie);
    await loadFavorites(movie.userId);
  }

  Future<void> removeFavorite(String userId, String movieId) async {
    await _sqliteService.removeFavorite(userId, movieId);
    await loadFavorites(userId);
  }
}
