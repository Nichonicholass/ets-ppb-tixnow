// lib/presentation/screens/movie_detail/movie_detail_screen.dart
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/snackbar_helper.dart';
import '../../../data/models/movie_model.dart';
import '../../../data/models/schedule_model.dart';
import '../../../data/models/local_booking_model.dart';
import '../../../data/services/firestore_service.dart';
import 'package:provider/provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../data/services/sqlite_service.dart';
import '../../../providers/favorite_provider.dart';

class MovieDetailScreen extends StatefulWidget {
  const MovieDetailScreen({super.key});

  @override
  State<MovieDetailScreen> createState() => _MovieDetailScreenState();
}

class _MovieDetailScreenState extends State<MovieDetailScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final SqliteService _sqliteService = SqliteService();

  List<ScheduleModel> _schedules = [];
  ScheduleModel? _selectedSchedule;
  bool _isLoadingSchedules = true;
  bool _isFavorite = false;

  late MovieModel _movie;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _movie = ModalRoute.of(context)!.settings.arguments as MovieModel;
      _initialized = true;
      _loadData();
    }
  }

  Future<void> _loadData() async {
    await Future.wait([
      _loadSchedules(),
      _checkFavorite(),
    ]);
  }

  Future<void> _loadSchedules() async {
    try {
      final schedules = await _firestoreService.getSchedules(_movie.id);
      if (mounted) {
        setState(() {
          _schedules = schedules;
          _isLoadingSchedules = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingSchedules = false);
    }
  }

  Future<void> _checkFavorite() async {
    final user = context.read<AppAuthProvider>().user;
    if (user == null) {
      if (mounted) setState(() => _isFavorite = false);
      return;
    }
    final favProvider = context.read<FavoriteProvider>();
    await favProvider.loadFavorites(user.uid);
    final fav = favProvider.favorites.any((f) => f.movieId == _movie.id);
    if (mounted) setState(() => _isFavorite = fav);
  }

  Future<void> _toggleFavorite() async {
    final user = context.read<AppAuthProvider>().user;
    if (user == null) return;
    final favProvider = context.read<FavoriteProvider>();
    if (_isFavorite) {
      await favProvider.removeFavorite(user.uid, _movie.id);
      if (mounted) {
        setState(() => _isFavorite = false);
        SnackbarHelper.showInfo(context, 'Removed from favorites');
      }
    } else {
      await favProvider.addFavorite(FavoriteMovieModel(
        userId: user.uid,
        movieId: _movie.id,
        title: _movie.title,
        posterUrl: _movie.posterUrl,
        genre: _movie.genre,
        rating: _movie.rating,
      ));
      if (mounted) {
        setState(() => _isFavorite = true);
        SnackbarHelper.showSuccess(context, 'Added to favorites!');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: CustomScrollView(
        slivers: [
          // Collapsible poster header
          SliverAppBar(
            expandedHeight: 380,
            pinned: true,
            backgroundColor: Colors.white,
            leading: IconButton(
              icon: const CircleAvatar(
                backgroundColor: Colors.white,
                child: Icon(Icons.arrow_back_ios_rounded,
                    color: AppTheme.textPrimary, size: 18),
              ),
              onPressed: () => Navigator.pop(context),
            ),
            actions: [
              IconButton(
                icon: CircleAvatar(
                  backgroundColor: Colors.white,
                  child: Icon(
                    _isFavorite ? Icons.favorite : Icons.favorite_border,
                    color: _isFavorite ? Colors.red : AppTheme.textSecondary,
                    size: 20,
                  ),
                ),
                onPressed: _toggleFavorite,
              ),
              const SizedBox(width: 8),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Hero(
                tag: 'poster_${_movie.id}',
                child: CachedNetworkImage(
                  imageUrl: _movie.posterUrl,
                  fit: BoxFit.cover,
                  placeholder: (_, __) => Container(
                    color: const Color(0xFFE8EAF6),
                    child: const Center(child: CircularProgressIndicator()),
                  ),
                  errorWidget: (_, __, ___) => Container(
                    color: const Color(0xFFE8EAF6),
                    child:
                        const Icon(Icons.movie, size: 80, color: Colors.grey),
                  ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Container(
              decoration: const BoxDecoration(
                color: AppTheme.backgroundColor,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(24),
                  topRight: Radius.circular(24),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title and rating row
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            _movie.title,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFBBF24).withOpacity(0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.star_rounded,
                                  color: Color(0xFFFBBF24), size: 18),
                              const SizedBox(width: 4),
                              Text(
                                _movie.rating.toStringAsFixed(1),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFD97706),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // Tags
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _Tag(label: _movie.genre.split(' • ').first),
                        _Tag(label: _movie.duration),
                        _Tag(label: 'Now Playing', isHighlighted: true),
                      ],
                    ),
                    const SizedBox(height: 24),
                    // Synopsis
                    const Text(
                      'Synopsis',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _movie.synopsis,
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppTheme.textSecondary,
                        height: 1.6,
                      ),
                    ),
                    const SizedBox(height: 28),
                    // Schedules
                    const Text(
                      'Available Schedules',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_isLoadingSchedules)
                      const Center(child: CircularProgressIndicator())
                    else if (_schedules.isEmpty)
                      const Text(
                        'No schedules available for this movie.',
                        style: TextStyle(color: AppTheme.textSecondary),
                      )
                    else
                      SizedBox(
                        height: 100,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _schedules.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(width: 12),
                          itemBuilder: (_, i) {
                            final s = _schedules[i];
                            final isSelected = _selectedSchedule?.id == s.id;
                            return GestureDetector(
                              onTap: () =>
                                  setState(() => _selectedSchedule = s),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                width: 160,
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? AppTheme.primaryColor
                                      : Colors.white,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: isSelected
                                        ? AppTheme.primaryColor
                                        : const Color(0xFFE5E7EB),
                                    width: isSelected ? 2 : 1,
                                  ),
                                  boxShadow: isSelected
                                      ? [
                                          BoxShadow(
                                            color: AppTheme.primaryColor
                                                .withOpacity(0.3),
                                            blurRadius: 12,
                                            offset: const Offset(0, 4),
                                          )
                                        ]
                                      : null,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      s.time,
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                        color: isSelected
                                            ? Colors.white
                                            : AppTheme.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      s.cinema,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: isSelected
                                            ? Colors.white.withOpacity(0.8)
                                            : AppTheme.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      s.formattedPrice,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: isSelected
                                            ? Colors.white
                                            : AppTheme.primaryColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    const SizedBox(height: 32),
                    // Book Now button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        key: const Key('book_now_button'),
                        icon: const Icon(Icons.event_seat_rounded),
                        label: const Text('Select Seats'),
                        onPressed: _selectedSchedule == null
                            ? null
                            : () => Navigator.pushNamed(
                                  context,
                                  AppConstants.routeSeatSelection,
                                  arguments: {
                                    'movie': _movie,
                                    'schedule': _selectedSchedule,
                                  },
                                ),
                        style: ElevatedButton.styleFrom(
                          disabledBackgroundColor: Colors.grey.shade200,
                          disabledForegroundColor: Colors.grey.shade400,
                        ),
                      ),
                    ),
                    if (_selectedSchedule == null)
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Center(
                          child: Text(
                            'Please select a schedule first',
                            style: TextStyle(
                                fontSize: 12, color: AppTheme.textSecondary),
                          ),
                        ),
                      ),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String label;
  final bool isHighlighted;

  const _Tag({required this.label, this.isHighlighted = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: isHighlighted
            ? AppTheme.primaryColor.withOpacity(0.1)
            : const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: isHighlighted ? AppTheme.primaryColor : AppTheme.textSecondary,
        ),
      ),
    );
  }
}
