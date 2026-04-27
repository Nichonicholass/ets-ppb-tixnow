// lib/data/services/sqlite_service.dart
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/local_booking_model.dart';

class SqliteService {
  static final SqliteService _instance = SqliteService._internal();
  factory SqliteService() => _instance;
  SqliteService._internal();

  Database? _database;

  /// Get or initialize the database
  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'cinema_app.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // Local booking history table
    await db.execute('''
      CREATE TABLE local_bookings (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id TEXT NOT NULL,
        booking_code TEXT NOT NULL,
        movie_title TEXT NOT NULL,
        movie_poster_url TEXT NOT NULL DEFAULT '',
        cinema TEXT NOT NULL,
        date TEXT NOT NULL,
        time TEXT NOT NULL,
        seats TEXT NOT NULL,
        total_price INTEGER NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    // Favorites table
    await db.execute('''
      CREATE TABLE favorites (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id TEXT NOT NULL,
        movie_id TEXT NOT NULL,
        title TEXT NOT NULL,
        poster_url TEXT NOT NULL,
        genre TEXT NOT NULL,
        rating REAL NOT NULL,
        UNIQUE(user_id, movie_id)
      )
    ''');
  }

  // ─── LOCAL BOOKINGS CRUD ─────────────────────────────────────────────────────

  /// INSERT: Save a new booking to local history
  Future<int> insertBooking(LocalBookingModel booking) async {
    final db = await database;
    return await db.insert(
      'local_bookings',
      booking.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// READ: Get all local booking history for a user (newest first)
  Future<List<LocalBookingModel>> getAllBookings(String userId) async {
    final db = await database;
    final maps = await db.query(
      'local_bookings',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'created_at DESC',
    );
    return maps.map(LocalBookingModel.fromMap).toList();
  }

  /// READ: Get a single booking by ID
  Future<LocalBookingModel?> getBookingById(int id) async {
    final db = await database;
    final maps = await db.query(
      'local_bookings',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return LocalBookingModel.fromMap(maps.first);
  }

  /// UPDATE: Update booking record
  Future<int> updateBooking(LocalBookingModel booking) async {
    final db = await database;
    return await db.update(
      'local_bookings',
      booking.toMap(),
      where: 'id = ?',
      whereArgs: [booking.id],
    );
  }

  /// DELETE: Remove a booking from local history
  Future<int> deleteBooking(int id) async {
    final db = await database;
    return await db.delete(
      'local_bookings',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// DELETE ALL: Clear all local booking history
  Future<int> deleteAllBookings() async {
    final db = await database;
    return await db.delete('local_bookings');
  }

  // ─── FAVORITES CRUD ──────────────────────────────────────────────────────────


  /// INSERT: Add movie to favorites (user-specific)
  Future<int> insertFavorite(FavoriteMovieModel movie) async {
    final db = await database;
    return await db.insert(
      'favorites',
      movie.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }


  /// READ: Get all favorites for a user
  Future<List<FavoriteMovieModel>> getAllFavorites(String userId) async {
    final db = await database;
    final maps = await db.query(
      'favorites',
      where: 'user_id = ?',
      whereArgs: [userId],
    );
    return maps.map(FavoriteMovieModel.fromMap).toList();
  }


  /// READ: Check if a movie is in favorites for a user
  Future<bool> isFavorite(String userId, String movieId) async {
    final db = await database;
    final maps = await db.query(
      'favorites',
      where: 'user_id = ? AND movie_id = ?',
      whereArgs: [userId, movieId],
      limit: 1,
    );
    return maps.isNotEmpty;
  }

  /// DELETE: Remove movie from favorites for a user
  Future<int> removeFavorite(String userId, String movieId) async {
    final db = await database;
    return await db.delete(
      'favorites',
      where: 'user_id = ? AND movie_id = ?',
      whereArgs: [userId, movieId],
    );
  }
}
