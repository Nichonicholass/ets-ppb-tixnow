// lib/data/models/movie_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class MovieModel {
  final String id;
  final String title;
  final String genre;
  final String duration;
  final double rating;
  final String synopsis;
  final String posterUrl;
  final bool isNowPlaying;

  const MovieModel({
    required this.id,
    required this.title,
    required this.genre,
    required this.duration,
    required this.rating,
    required this.synopsis,
    required this.posterUrl,
    required this.isNowPlaying,
  });

  factory MovieModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return MovieModel(
      id: doc.id,
      title: data['title'] ?? '',
      genre: data['genre'] ?? '',
      duration: data['duration'] ?? '',
      rating: (data['rating'] ?? 0.0).toDouble(),
      synopsis: data['synopsis'] ?? '',
      posterUrl: data['posterUrl'] ?? '',
      isNowPlaying: data['isNowPlaying'] ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'genre': genre,
      'duration': duration,
      'rating': rating,
      'synopsis': synopsis,
      'posterUrl': posterUrl,
      'isNowPlaying': isNowPlaying,
    };
  }
}
