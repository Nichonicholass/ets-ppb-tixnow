// lib/data/models/seat_model.dart

class SeatModel {
  final String id;
  final String label;
  final bool isBooked;
  final String? bookedBy;

  const SeatModel({
    required this.id,
    required this.label,
    required this.isBooked,
    this.bookedBy,
  });

  factory SeatModel.fromMap(String id, Map<String, dynamic> data) {
    return SeatModel(
      id: id,
      label: data['label'] ?? id,
      isBooked: data['isBooked'] ?? false,
      bookedBy: data['bookedBy'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'label': label,
      'isBooked': isBooked,
      'bookedBy': bookedBy,
    };
  }

  SeatModel copyWith({
    String? id,
    String? label,
    bool? isBooked,
    String? bookedBy,
  }) {
    return SeatModel(
      id: id ?? this.id,
      label: label ?? this.label,
      isBooked: isBooked ?? this.isBooked,
      bookedBy: bookedBy ?? this.bookedBy,
    );
  }
}
