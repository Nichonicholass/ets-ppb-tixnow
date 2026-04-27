// lib/data/services/firestore_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/movie_model.dart';
import '../models/schedule_model.dart';
import '../models/seat_model.dart';
import '../models/booking_model.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ─── MOVIES ─────────────────────────────────────────────────────────────────

  /// Stream of all now-playing movies
  Stream<List<MovieModel>> getMovies() {
    return _db
        .collection('movies')
        .where('isNowPlaying', isEqualTo: true)
        .snapshots()
        .map((snap) => snap.docs.map(MovieModel.fromFirestore).toList());
  }

  /// Get a single movie by ID
  Future<MovieModel?> getMovieById(String movieId) async {
    final doc = await _db.collection('movies').doc(movieId).get();
    if (!doc.exists) return null;
    return MovieModel.fromFirestore(doc);
  }

  // ─── SCHEDULES ───────────────────────────────────────────────────────────────

  /// Get schedules for a specific movie
  Future<List<ScheduleModel>> getSchedules(String movieId) async {
    final snap = await _db
        .collection('schedules')
        .where('movieId', isEqualTo: movieId)
        .get();
    return snap.docs.map(ScheduleModel.fromFirestore).toList();
  }

  // ─── SEATS ───────────────────────────────────────────────────────────────────

  /// Real-time stream of seat map for a schedule
  Stream<List<SeatModel>> getSeats(String scheduleId) {
    return _db
        .collection('seats')
        .doc(scheduleId)
        .collection('seatMap')
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) =>
                SeatModel.fromMap(doc.id, doc.data()))
            .toList()
          ..sort((a, b) => a.label.compareTo(b.label)));
  }

  /// Initialize seat map for a schedule (dev/seed use)
  Future<void> initSeatMap(String scheduleId) async {
    final batch = _db.batch();
    const rows = ['A', 'B', 'C', 'D', 'E'];
    const cols = 8;
    for (final row in rows) {
      for (int col = 1; col <= cols; col++) {
        final label = '$row$col';
        final ref = _db
            .collection('seats')
            .doc(scheduleId)
            .collection('seatMap')
            .doc(label);
        batch.set(ref, {'label': label, 'isBooked': false, 'bookedBy': null});
      }
    }
    await batch.commit();
  }

  /// Book selected seats atomically using a transaction
  Future<void> bookSeats({
    required String scheduleId,
    required List<String> seatLabels,
    required String userId,
  }) async {
    await _db.runTransaction((transaction) async {
      final seatMapRef = _db
          .collection('seats')
          .doc(scheduleId)
          .collection('seatMap');

      // Read all selected seat documents
      for (final label in seatLabels) {
        final seatRef = seatMapRef.doc(label);
        final seatDoc = await transaction.get(seatRef);
        if (!seatDoc.exists) throw Exception('Seat $label not found');
        final isBooked = (seatDoc.data() as Map<String, dynamic>)['isBooked'] ?? false;
        if (isBooked) throw Exception('Seat $label is already booked');
      }

      // Write all bookings
      for (final label in seatLabels) {
        final seatRef = seatMapRef.doc(label);
        transaction.update(seatRef, {
          'isBooked': true,
          'bookedBy': userId,
        });
      }
    });
  }

  // ─── BOOKINGS ────────────────────────────────────────────────────────────────

  /// Save a booking document to Firestore
  Future<void> saveBooking(BookingModel booking) async {
    await _db
        .collection('bookings')
        .doc(booking.id)
        .set(booking.toMap());
  }

  /// Get all bookings for the current user
  Future<List<BookingModel>> getUserBookings(String userId) async {
    final snap = await _db
        .collection('bookings')
        .where('userId', isEqualTo: userId)
        .orderBy('timestamp', descending: true)
        .get();
    return snap.docs.map(BookingModel.fromFirestore).toList();
  }

  // ─── SEED DATA ───────────────────────────────────────────────────────────────

  /// Seed sample movies and schedules (call once from dev/admin)
  Future<void> seedData() async {
    final movies = [
      {
        'title': 'The Dark Knight',
        'genre': 'Action • Crime • Drama',
        'duration': '152 min',
        'rating': 9.0,
        'synopsis':
            'When the menace known as the Joker wreaks havoc and chaos on the people of Gotham, Batman must accept one of the greatest psychological and physical tests of his ability to fight injustice.',
        'posterUrl':
            'https://m.media-amazon.com/images/M/MV5BMTMxNTMwODM0NF5BMl5BanBnXkFtZTcwODAyMTk2Mw@@._V1_FMjpg_UX674_.jpg',
        'isNowPlaying': true,
      },
      {
        'title': 'Inception',
        'genre': 'Action • Adventure • Sci-Fi',
        'duration': '148 min',
        'rating': 8.8,
        'synopsis':
            'A thief who steals corporate secrets through the use of dream-sharing technology is given the inverse task of planting an idea into the mind of a C.E.O.',
        'posterUrl':
            'https://m.media-amazon.com/images/M/MV5BMjAxMzY3NjcxNF5BMl5BanBnXkFtZTcwNTI5OTM0Mw@@._V1_FMjpg_UX674_.jpg',
        'isNowPlaying': true,
      },
      {
        'title': 'Interstellar',
        'genre': 'Adventure • Drama • Sci-Fi',
        'duration': '169 min',
        'rating': 8.7,
        'synopsis':
            'A team of explorers travel through a wormhole in space in an attempt to ensure humanity\'s survival.',
        'posterUrl':
            'https://m.media-amazon.com/images/M/MV5BZjdkOTU3MDktN2IxOS00OGEyLWFmMjktY2FiMmZkNWIyODZiXkEyXkFqcGdeQXVyMTMxODk2OTU@._V1_FMjpg_UX674_.jpg',
        'isNowPlaying': true,
      },
      {
        'title': 'Avengers: Endgame',
        'genre': 'Action • Adventure • Drama',
        'duration': '181 min',
        'rating': 8.4,
        'synopsis':
            'After the devastating events of Avengers: Infinity War, the universe is in ruins. With the help of remaining allies, the Avengers assemble once more in order to reverse Thanos\' actions and restore balance to the universe.',
        'posterUrl':
            'https://m.media-amazon.com/images/M/MV5BMTc5MDE2ODcwNV5BMl5BanBnXkFtZTgwMzI2NzQ2NzM@._V1_FMjpg_UX674_.jpg',
        'isNowPlaying': true,
      },
      {
        'title': 'The Matrix',
        'genre': 'Action • Sci-Fi',
        'duration': '136 min',
        'rating': 8.7,
        'synopsis':
            'A computer hacker learns from mysterious rebels about the true nature of his reality and his role in the war against its controllers.',
        'posterUrl':
            'https://m.media-amazon.com/images/M/MV5BNzQzOTk3OTAtNDQ0Zi00ZTVlLTM5YTUtZGMyZmQ1ZmFhODFhXkEyXkFqcGdeQXVyNjU0OTQ0OTY@._V1_FMjpg_UX674_.jpg',
        'isNowPlaying': true,
      },
      {
        'title': 'Dune: Part Two',
        'genre': 'Adventure • Drama • Sci-Fi',
        'duration': '167 min',
        'rating': 8.6,
        'synopsis':
            'Paul Atreides unites with Chani and the Fremen while seeking revenge against the conspirators who destroyed his family.',
        'posterUrl':
            'https://m.media-amazon.com/images/M/MV5BN2QyZGU4ZDctOWMzMy00NTc5LThlOGQtODhmNDI1NmM0YmZhXkEyXkFqcGdeQXVyMDM2NDM2MQ@@._V1_FMjpg_UX674_.jpg',
        'isNowPlaying': true,
      },
    ];

    final batch = _db.batch();

    for (final movie in movies) {
      final movieRef = _db.collection('movies').doc();
      batch.set(movieRef, movie);

      // Add 3 schedules per movie
      final schedules = [
        {'time': '10:00', 'date': '2025-12-25', 'price': 45000},
        {'time': '14:00', 'date': '2025-12-25', 'price': 55000},
        {'time': '19:30', 'date': '2025-12-25', 'price': 65000},
      ];

      for (final schedule in schedules) {
        final scheduleRef = _db.collection('schedules').doc();
        batch.set(scheduleRef, {
          'movieId': movieRef.id,
          'date': schedule['date'],
          'time': schedule['time'],
          'cinema': 'Cinema XXI Hall ${schedules.indexOf(schedule) + 1}',
          'price': schedule['price'],
        });
      }
    }

    await batch.commit();
  }
  // ─── ADMIN METHODS ─────────────────────────────────────────────────────────────

  Future<void> addMovie(MovieModel movie) async {
    await _db.collection('movies').add(movie.toMap());
  }

  Future<void> updateMovie(MovieModel movie) async {
    await _db.collection('movies').doc(movie.id).update(movie.toMap());
  }

  Future<void> deleteMovie(String movieId) async {
    await _db.collection('movies').doc(movieId).delete();
  }

  Future<void> addSchedule(ScheduleModel schedule) async {
    await _db.collection('schedules').add(schedule.toMap());
  }

  Future<void> updateSchedule(ScheduleModel schedule) async {
    await _db.collection('schedules').doc(schedule.id).update(schedule.toMap());
  }

  Future<void> deleteSchedule(String scheduleId) async {
    await _db.collection('schedules').doc(scheduleId).delete();
  }
}
