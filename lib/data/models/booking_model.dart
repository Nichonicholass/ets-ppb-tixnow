// lib/data/models/booking_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class BookingModel {
  final String id;
  final String userId;
  final String movieId;
  final String movieTitle;
  final String moviePosterUrl;
  final String cinema;
  final String date;
  final String time;
  final List<String> seats;
  final int totalPrice;
  final String bookingCode;
  final DateTime timestamp;

  const BookingModel({
    required this.id,
    required this.userId,
    required this.movieId,
    required this.movieTitle,
    required this.moviePosterUrl,
    required this.cinema,
    required this.date,
    required this.time,
    required this.seats,
    required this.totalPrice,
    required this.bookingCode,
    required this.timestamp,
  });

  factory BookingModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return BookingModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      movieId: data['movieId'] ?? '',
      movieTitle: data['movieTitle'] ?? '',
      moviePosterUrl: data['moviePosterUrl'] ?? '',
      cinema: data['cinema'] ?? '',
      date: data['date'] ?? '',
      time: data['time'] ?? '',
      seats: List<String>.from(data['seats'] ?? []),
      totalPrice: (data['totalPrice'] ?? 0) as int,
      bookingCode: data['bookingCode'] ?? '',
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'movieId': movieId,
      'movieTitle': movieTitle,
      'moviePosterUrl': moviePosterUrl,
      'cinema': cinema,
      'date': date,
      'time': time,
      'seats': seats,
      'totalPrice': totalPrice,
      'bookingCode': bookingCode,
      'timestamp': Timestamp.fromDate(timestamp),
    };
  }

  String get formattedPrice {
    return 'Rp ${totalPrice.toString().replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]}.',
        )}';
  }
}
