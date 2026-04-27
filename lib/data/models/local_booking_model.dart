// lib/data/models/local_booking_model.dart
import 'dart:convert';

class LocalBookingModel {
  final int? id;
  final String userId;
  final String bookingCode;
  final String movieTitle;
  final String moviePosterUrl;
  final String cinema;
  final String date;
  final String time;
  final List<String> seats;
  final int totalPrice;
  final String createdAt;

  const LocalBookingModel({
    this.id,
    required this.userId,
    required this.bookingCode,
    required this.movieTitle,
    required this.moviePosterUrl,
    required this.cinema,
    required this.date,
    required this.time,
    required this.seats,
    required this.totalPrice,
    required this.createdAt,
  });

  factory LocalBookingModel.fromMap(Map<String, dynamic> map) {
    return LocalBookingModel(
      id: map['id'] as int?,
      userId: map['user_id'] ?? '',
      bookingCode: map['booking_code'] ?? '',
      movieTitle: map['movie_title'] ?? '',
      moviePosterUrl: map['movie_poster_url'] ?? '',
      cinema: map['cinema'] ?? '',
      date: map['date'] ?? '',
      time: map['time'] ?? '',
      seats: List<String>.from(jsonDecode(map['seats'] ?? '[]')),
      totalPrice: (map['total_price'] ?? 0) as int,
      createdAt: map['created_at'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'user_id': userId,
      'booking_code': bookingCode,
      'movie_title': movieTitle,
      'movie_poster_url': moviePosterUrl,
      'cinema': cinema,
      'date': date,
      'time': time,
      'seats': jsonEncode(seats),
      'total_price': totalPrice,
      'created_at': createdAt,
    };
  }

  LocalBookingModel copyWith({
    int? id,
    String? userId,
    String? bookingCode,
    String? movieTitle,
    String? moviePosterUrl,
    String? cinema,
    String? date,
    String? time,
    List<String>? seats,
    int? totalPrice,
    String? createdAt,
  }) {
    return LocalBookingModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      bookingCode: bookingCode ?? this.bookingCode,
      movieTitle: movieTitle ?? this.movieTitle,
      moviePosterUrl: moviePosterUrl ?? this.moviePosterUrl,
      cinema: cinema ?? this.cinema,
      date: date ?? this.date,
      time: time ?? this.time,
      seats: seats ?? this.seats,
      totalPrice: totalPrice ?? this.totalPrice,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  String get formattedPrice {
    return 'Rp ${totalPrice.toString().replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]}.',
        )}';
  }
}


class FavoriteMovieModel {
  final int? id;
  final String userId;
  final String movieId;
  final String title;
  final String posterUrl;
  final String genre;
  final double rating;

  const FavoriteMovieModel({
    this.id,
    required this.userId,
    required this.movieId,
    required this.title,
    required this.posterUrl,
    required this.genre,
    required this.rating,
  });

  factory FavoriteMovieModel.fromMap(Map<String, dynamic> map) {
    return FavoriteMovieModel(
      id: map['id'] as int?,
      userId: map['user_id'] ?? '',
      movieId: map['movie_id'] ?? '',
      title: map['title'] ?? '',
      posterUrl: map['poster_url'] ?? '',
      genre: map['genre'] ?? '',
      rating: (map['rating'] ?? 0.0).toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'user_id': userId,
      'movie_id': movieId,
      'title': title,
      'poster_url': posterUrl,
      'genre': genre,
      'rating': rating,
    };
  }
}
