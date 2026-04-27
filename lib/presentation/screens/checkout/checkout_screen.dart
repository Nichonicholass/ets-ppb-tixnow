// lib/presentation/screens/checkout/checkout_screen.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:uuid/uuid.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/snackbar_helper.dart';
import '../../../data/models/booking_model.dart';
import '../../../data/models/local_booking_model.dart';
import '../../../data/models/movie_model.dart';
import '../../../data/models/schedule_model.dart';
import '../../../data/services/firestore_service.dart';
import '../../../data/services/sqlite_service.dart';
import '../../../data/services/notification_service.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final SqliteService _sqliteService = SqliteService();
  final NotificationService _notificationService = NotificationService();

  late MovieModel _movie;
  late ScheduleModel _schedule;
  late List<String> _seats;
  late int _totalPrice;
  bool _initialized = false;
  bool _isBooking = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      final args =
          ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;
      _movie = args['movie'] as MovieModel;
      _schedule = args['schedule'] as ScheduleModel;
      _seats = List<String>.from(args['seats'] as List);
      _totalPrice = args['totalPrice'] as int;
      _initialized = true;
    }
  }

  String get _formattedTotal {
    return 'Rp ${_totalPrice.toString().replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]}.',
        )}';
  }

  Future<void> _confirmBooking() async {
    setState(() => _isBooking = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        SnackbarHelper.showError(context, 'You must be logged in to book.');
        return;
      }

      final bookingCode = const Uuid().v4().substring(0, 8).toUpperCase();
      final bookingId = const Uuid().v4();
      final now = DateTime.now();

      // 1. Book seats in Firestore (atomic transaction)
      await _firestoreService.bookSeats(
        scheduleId: _schedule.id,
        seatLabels: _seats,
        userId: user.uid,
      );

      // 2. Save booking to Firestore
      final booking = BookingModel(
        id: bookingId,
        userId: user.uid,
        movieId: _movie.id,
        movieTitle: _movie.title,
        moviePosterUrl: _movie.posterUrl,
        cinema: _schedule.cinema,
        date: _schedule.date,
        time: _schedule.time,
        seats: _seats,
        totalPrice: _totalPrice,
        bookingCode: bookingCode,
        timestamp: now,
      );
      await _firestoreService.saveBooking(booking);

      // 3. Save to local SQLite history
      await _sqliteService.insertBooking(LocalBookingModel(
        userId: user.uid,
        bookingCode: bookingCode,
        movieTitle: _movie.title,
        moviePosterUrl: _movie.posterUrl,
        cinema: _schedule.cinema,
        date: _schedule.date,
        time: _schedule.time,
        seats: _seats,
        totalPrice: _totalPrice,
        createdAt: now.toIso8601String(),
      ));

      // 4. Trigger local notification
      await _notificationService.showBookingSuccessNotification(
        bookingCode: bookingCode,
        movieTitle: _movie.title,
      );

      if (!mounted) return;

      // 5. Navigate to ETicket screen
      Navigator.pushReplacementNamed(
        context,
        AppConstants.routeETicket,
        arguments: {
          'booking': booking,
          'movie': _movie,
        },
      );
    } catch (e) {
      if (mounted) {
        SnackbarHelper.showError(
          context,
          e.toString().contains('already booked')
              ? 'One or more seats were just taken. Please go back and reselect.'
              : 'Booking failed. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _isBooking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(title: const Text('Checkout')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Movie info card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: const [
                  BoxShadow(color: Colors.black12, blurRadius: 8)
                ],
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.network(
                      _movie.posterUrl,
                      width: 70,
                      height: 100,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        width: 70,
                        height: 100,
                        color: const Color(0xFFE8EAF6),
                        child: const Icon(Icons.movie),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _movie.title,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        _InfoRow(
                            icon: Icons.location_on_outlined,
                            text: _schedule.cinema),
                        _InfoRow(
                            icon: Icons.calendar_today_outlined,
                            text: _schedule.date),
                        _InfoRow(
                            icon: Icons.access_time_outlined,
                            text: _schedule.time),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            // Seats
            _SectionCard(
              title: 'Selected Seats',
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _seats
                    .map((s) => Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            s,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppTheme.primaryColor,
                            ),
                          ),
                        ))
                    .toList(),
              ),
            ),
            const SizedBox(height: 16),
            // Price breakdown
            _SectionCard(
              title: 'Price Summary',
              child: Column(
                children: [
                  _PriceRow(
                    label:
                        'Ticket × ${_seats.length} (${_schedule.formattedPrice} each)',
                    amount: _formattedTotal,
                    isTotal: false,
                  ),
                  const Divider(height: 20),
                  _PriceRow(
                    label: 'Total Payment',
                    amount: _formattedTotal,
                    isTotal: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            // Confirm button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                key: const Key('confirm_booking_button'),
                onPressed: _isBooking ? null : _confirmBooking,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.successColor,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                ),
                child: _isBooking
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.check_circle_rounded),
                          SizedBox(width: 8),
                          Text(
                            'Confirm Booking',
                            style: TextStyle(
                                fontSize: 17, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;

  const _SectionCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 8)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary)),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Icon(icon, size: 14, color: AppTheme.textSecondary),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

class _PriceRow extends StatelessWidget {
  final String label;
  final String amount;
  final bool isTotal;

  const _PriceRow(
      {required this.label, required this.amount, required this.isTotal});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: isTotal ? 15 : 13,
            fontWeight: isTotal ? FontWeight.w700 : FontWeight.w400,
            color: isTotal ? AppTheme.textPrimary : AppTheme.textSecondary,
          ),
        ),
        Text(
          amount,
          style: TextStyle(
            fontSize: isTotal ? 17 : 13,
            fontWeight: FontWeight.w700,
            color: isTotal ? AppTheme.primaryColor : AppTheme.textPrimary,
          ),
        ),
      ],
    );
  }
}
