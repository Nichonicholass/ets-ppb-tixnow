// lib/presentation/widgets/seat_widget.dart
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/seat_model.dart';

enum SeatStatus { available, selected, booked }

class SeatWidget extends StatelessWidget {
  final SeatModel seat;
  final bool isSelected;
  final VoidCallback? onTap;

  const SeatWidget({
    super.key,
    required this.seat,
    required this.isSelected,
    this.onTap,
  });

  SeatStatus get _status {
    if (seat.isBooked) return SeatStatus.booked;
    if (isSelected) return SeatStatus.selected;
    return SeatStatus.available;
  }

  @override
  Widget build(BuildContext context) {
    final color = switch (_status) {
      SeatStatus.available => AppTheme.seatAvailable,
      SeatStatus.selected  => AppTheme.seatSelected,
      SeatStatus.booked    => AppTheme.seatBooked,
    };

    final textColor = switch (_status) {
      SeatStatus.available => AppTheme.textSecondary,
      SeatStatus.selected  => Colors.white,
      SeatStatus.booked    => Colors.white,
    };

    return GestureDetector(
      onTap: seat.isBooked ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(6),
          border: isSelected
              ? Border.all(color: AppTheme.primaryColor, width: 2)
              : null,
        ),
        child: Center(
          child: Text(
            seat.label,
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
        ),
      ),
    );
  }
}
