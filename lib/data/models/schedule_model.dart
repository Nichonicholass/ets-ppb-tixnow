// lib/data/models/schedule_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class ScheduleModel {
  final String id;
  final String movieId;
  final String date;
  final String time;
  final String cinema;
  final int price;

  const ScheduleModel({
    required this.id,
    required this.movieId,
    required this.date,
    required this.time,
    required this.cinema,
    required this.price,
  });

  factory ScheduleModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ScheduleModel(
      id: doc.id,
      movieId: data['movieId'] ?? '',
      date: data['date'] ?? '',
      time: data['time'] ?? '',
      cinema: data['cinema'] ?? '',
      price: (data['price'] ?? 0) as int,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'movieId': movieId,
      'date': date,
      'time': time,
      'cinema': cinema,
      'price': price,
    };
  }

  String get formattedPrice {
    return 'Rp ${price.toString().replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]}.',
        )}';
  }
}
