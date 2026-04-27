// lib/presentation/screens/eticket/eticket_screen.dart
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:screenshot/screenshot.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/snackbar_helper.dart';
import '../../../data/models/booking_model.dart';
import '../../../data/models/movie_model.dart';
import '../../../data/services/gallery_service.dart';

class ETicketScreen extends StatefulWidget {
  const ETicketScreen({super.key});

  @override
  State<ETicketScreen> createState() => _ETicketScreenState();
}

class _ETicketScreenState extends State<ETicketScreen> {
  final ScreenshotController _screenshotController = ScreenshotController();
  bool _isSaving = false;
  late BookingModel _booking;
  late MovieModel _movie;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      final args =
          ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;
      _booking = args['booking'] as BookingModel;
      _movie = args['movie'] as MovieModel;
      _initialized = true;
    }
  }

  Future<void> _saveToGallery() async {
    setState(() => _isSaving = true);
    final success = await GalleryService.captureAndSave(
      _screenshotController,
      fileName: 'tixnow_ticket_${_booking.bookingCode}',
    );
    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      SnackbarHelper.showSuccess(context, 'E-Ticket saved to Gallery!');
    } else {
      SnackbarHelper.showError(
          context, 'Could not save. Please grant storage permission.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A1A2E),
        foregroundColor: Colors.white,
        title: const Text('Your E-Ticket',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
        automaticallyImplyLeading: false,
        actions: [
          TextButton.icon(
            icon: const Icon(Icons.home_rounded, color: Colors.white70),
            label: const Text('Home', style: TextStyle(color: Colors.white70)),
            onPressed: () => Navigator.pushNamedAndRemoveUntil(
              context,
              AppConstants.routeHome,
              (r) => false,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Screenshot(
                  controller: _screenshotController,
                  child: _ETicketCard(booking: _booking, movie: _movie),
                ),
              ),
            ),
          ),
          // Save to Gallery button
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
            child: Column(
              children: [
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    key: const Key('save_to_gallery_button'),
                    icon: _isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2))
                        : const Icon(Icons.download_rounded),
                    label: Text(_isSaving ? 'Saving...' : 'Save Ticket to Gallery'),
                    onPressed: _isSaving ? null : _saveToGallery,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      textStyle: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => Navigator.pushNamedAndRemoveUntil(
                      context,
                      AppConstants.routeHome,
                      (r) => false,
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.white30),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Back to Home'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ETicketCard extends StatelessWidget {
  final BookingModel booking;
  final MovieModel movie;

  const _ETicketCard({required this.booking, required this.movie});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 30,
            offset: const Offset(0, 10),
          )
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Top header with gradient
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppTheme.primaryColor, Color(0xFF7986CB)],
              ),
            ),
            child: Column(
              children: [
                const Icon(Icons.movie_creation_rounded,
                    color: Colors.white, size: 36),
                const SizedBox(height: 8),
                const Text(
                  AppConstants.appName,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '✅ CONFIRMED',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.9),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Movie info
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Text(
                  booking.movieTitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 16),
                // Info grid
                Row(
                  children: [
                    Expanded(
                        child: _TicketInfoItem(
                            label: 'Cinema', value: booking.cinema)),
                    Expanded(
                        child: _TicketInfoItem(
                            label: 'Date', value: booking.date)),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                        child: _TicketInfoItem(
                            label: 'Time', value: booking.time)),
                    Expanded(
                        child: _TicketInfoItem(
                            label: 'Seats',
                            value: booking.seats.join(', '))),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                        child: _TicketInfoItem(
                            label: 'Total Paid',
                            value: booking.formattedPrice,
                            highlight: true)),
                    Expanded(
                        child: _TicketInfoItem(
                            label: 'Qty', value: '${booking.seats.length} Seat(s)')),
                  ],
                ),
              ],
            ),
          ),
          // Dashed divider
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                const _CircleCut(),
                Expanded(
                  child: LayoutBuilder(builder: (_, c) {
                    return Flex(
                      direction: Axis.horizontal,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate(
                        (c.maxWidth / 12).floor(),
                        (_) => Container(
                          width: 6,
                          height: 1,
                          color: Colors.grey.shade300,
                        ),
                      ),
                    );
                  }),
                ),
                const _CircleCut(right: true),
              ],
            ),
          ),
          // QR Code section
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const Text(
                  'Scan at Cinema Entrance',
                  style: TextStyle(
                      fontSize: 13, color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 12),
                QrImageView(
                  data: 'TIXNOW:${booking.bookingCode}:${booking.movieTitle}:${booking.date}:${booking.time}:${booking.seats.join(",")}',
                  version: QrVersions.auto,
                  size: 160,
                  backgroundColor: Colors.white,
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Booking Code: ${booking.bookingCode}',
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      letterSpacing: 2,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Please show this ticket at the counter.',
                  style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TicketInfoItem extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;

  const _TicketInfoItem({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      margin: const EdgeInsets.only(right: 6),
      decoration: BoxDecoration(
        color: highlight
            ? AppTheme.primaryColor.withOpacity(0.08)
            : const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(
                  fontSize: 11, color: AppTheme.textSecondary)),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: highlight ? AppTheme.primaryColor : AppTheme.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _CircleCut extends StatelessWidget {
  final bool right;
  const _CircleCut({this.right = false});

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: Offset(right ? 16 : -16, 0),
      child: Container(
        width: 24,
        height: 24,
        decoration: const BoxDecoration(
          color: Color(0xFF1A1A2E),
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}
