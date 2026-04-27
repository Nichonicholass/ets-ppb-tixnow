// lib/presentation/screens/seat_selection/seat_selection_screen.dart
import 'package:flutter/material.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/movie_model.dart';
import '../../../data/models/schedule_model.dart';
import '../../../data/models/seat_model.dart';
import '../../../data/services/firestore_service.dart';
import '../../widgets/seat_widget.dart';

class SeatSelectionScreen extends StatefulWidget {
  const SeatSelectionScreen({super.key});

  @override
  State<SeatSelectionScreen> createState() => _SeatSelectionScreenState();
}

class _SeatSelectionScreenState extends State<SeatSelectionScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final Set<String> _selectedSeats = {};

  late MovieModel _movie;
  late ScheduleModel _schedule;
  bool _initialized = false;
  bool _initializingSeats = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      final args =
          ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;
      _movie = args['movie'] as MovieModel;
      _schedule = args['schedule'] as ScheduleModel;
      _initialized = true;
      _ensureSeatMapExists();
    }
  }

  Future<void> _ensureSeatMapExists() async {
    setState(() => _initializingSeats = true);
    try {
      // Check if seat map exists, if not create it
      final seats = await _firestoreService.getSeats(_schedule.id).first;
      if (seats.isEmpty) {
        await _firestoreService.initSeatMap(_schedule.id);
      }
    } catch (_) {
      await _firestoreService.initSeatMap(_schedule.id);
    } finally {
      if (mounted) setState(() => _initializingSeats = false);
    }
  }

  void _toggleSeat(SeatModel seat) {
    if (seat.isBooked) return;
    setState(() {
      if (_selectedSeats.contains(seat.label)) {
        _selectedSeats.remove(seat.label);
      } else {
        if (_selectedSeats.length >= 6) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Maximum 6 seats per booking')),
          );
          return;
        }
        _selectedSeats.add(seat.label);
      }
    });
  }

  int get _totalPrice => _selectedSeats.length * _schedule.price;

  String get _formattedTotal {
    return 'Rp ${_totalPrice.toString().replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (m) => '${m[1]}.',
        )}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Select Seats',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
            Text(_movie.title,
                style: const TextStyle(
                    fontSize: 12, color: AppTheme.textSecondary)),
          ],
        ),
      ),
      body: _initializingSeats
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Screen indicator
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
                  child: Column(
                    children: [
                      Container(
                        width: double.infinity,
                        height: 6,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.transparent,
                              AppTheme.primaryColor.withOpacity(0.4),
                              AppTheme.primaryColor,
                              AppTheme.primaryColor.withOpacity(0.4),
                              Colors.transparent,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'SCREEN',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppTheme.textSecondary,
                          letterSpacing: 3,
                        ),
                      ),
                    ],
                  ),
                ),
                // Seat grid
                Expanded(
                  child: StreamBuilder<List<SeatModel>>(
                    stream: _firestoreService.getSeats(_schedule.id),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      final seats = snapshot.data ?? [];
                      if (seats.isEmpty) {
                        return const Center(
                            child: Text('No seats available for this schedule'));
                      }

                      // Group seats by row letter
                      final rowMap = <String, List<SeatModel>>{};
                      for (final seat in seats) {
                        final row = seat.label[0];
                        rowMap.putIfAbsent(row, () => []).add(seat);
                      }
                      final rowKeys = rowMap.keys.toList()..sort();

                      return ListView(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        children: rowKeys.map((row) {
                          final rowSeats = rowMap[row]!
                            ..sort((a, b) => a.label.compareTo(b.label));
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                SizedBox(
                                  width: 20,
                                  child: Text(row,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.textSecondary,
                                      )),
                                ),
                                const SizedBox(width: 4),
                                // Aisle gap in the middle
                                Wrap(
                                  spacing: 8,
                                  children: [
                                    for (int i = 0; i < rowSeats.length; i++) ...[
                                      if (i == rowSeats.length ~/ 2)
                                        const SizedBox(width: 16),
                                      SeatWidget(
                                        seat: rowSeats[i],
                                        isSelected: _selectedSeats
                                            .contains(rowSeats[i].label),
                                        onTap: () => _toggleSeat(rowSeats[i]),
                                      ),
                                    ]
                                  ],
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      );
                    },
                  ),
                ),
                // Legend
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _LegendItem(
                          color: AppTheme.seatAvailable, label: 'Available'),
                      const SizedBox(width: 24),
                      _LegendItem(
                          color: AppTheme.seatSelected, label: 'Selected'),
                      const SizedBox(width: 24),
                      _LegendItem(color: AppTheme.seatBooked, label: 'Booked'),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                // Bottom summary + CTA
                Container(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(24)),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black12,
                          blurRadius: 16,
                          offset: Offset(0, -4))
                    ],
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${_selectedSeats.length} seat(s) selected',
                                style: const TextStyle(
                                    color: AppTheme.textSecondary,
                                    fontSize: 13),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _selectedSeats.isEmpty
                                    ? 'Select seats above'
                                    : _selectedSeats.join(', '),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.textPrimary,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            _formattedTotal,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.primaryColor,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          key: const Key('continue_to_checkout_button'),
                          onPressed: _selectedSeats.isEmpty
                              ? null
                              : () => Navigator.pushNamed(
                                    context,
                                    AppConstants.routeCheckout,
                                    arguments: {
                                      'movie': _movie,
                                      'schedule': _schedule,
                                      'seats': _selectedSeats.toList(),
                                      'totalPrice': _totalPrice,
                                    },
                                  ),
                          child: const Text('Continue to Checkout'),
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

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendItem({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 6),
        Text(label,
            style:
                const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
      ],
    );
  }
}
