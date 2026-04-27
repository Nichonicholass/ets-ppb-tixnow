// lib/presentation/screens/profile/profile_screen.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/snackbar_helper.dart';
import '../../../data/models/local_booking_model.dart';
import '../../../data/models/booking_model.dart';
import '../../../data/models/movie_model.dart';
import '../../../data/services/sqlite_service.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/favorite_provider.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cached_network_image/cached_network_image.dart';

class ProfileScreen extends StatefulWidget {
  final bool isEmbedded;
  const ProfileScreen({super.key, this.isEmbedded = false});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  final SqliteService _sqliteService = SqliteService();
  final ImagePicker _imagePicker = ImagePicker();

  List<LocalBookingModel> _bookings = [];
  File? _profileImage;
  bool _isLoadingBookings = true;
  bool _isLoadingFavorites = true;

  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    await Future.wait([
      _loadBookings(),
      _loadFavoritesFromProvider()
    ]);
  }

  Future<void> _loadFavoritesFromProvider() async {
    final user = context.read<AppAuthProvider>().user;
    if (user == null) {
      if (mounted) setState(() => _isLoadingFavorites = false);
      return;
    }
    await context.read<FavoriteProvider>().loadFavorites(user.uid);
    if (mounted) setState(() => _isLoadingFavorites = false);
  }

  Future<void> _loadBookings() async {
    final user = context.read<AppAuthProvider>().user;
    if (user == null) {
      if (mounted) setState(() {
        _bookings = [];
        _isLoadingBookings = false;
      });
      return;
    }
    final bookings = await _sqliteService.getAllBookings(user.uid);
    if (mounted) setState(() {
      _bookings = bookings;
      _isLoadingBookings = false;
    });
  }

  // _loadFavorites() dihapus, digantikan oleh _loadFavoritesFromProvider()

  Future<void> _pickImage(ImageSource source) async {
    Navigator.pop(context); // Close bottom sheet
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );
      if (image == null) {
        if (mounted) {
          SnackbarHelper.showError(context, 'No image selected.');
        }
        return;
      }
      setState(() => _profileImage = File(image.path));
      // Upload to Firebase Storage
      final auth = context.read<AppAuthProvider>();
      final user = auth.user;
      if (user != null) {
        try {
          print('[Profile] Start upload to Firebase Storage...');
          final ref = FirebaseStorage.instance.ref().child('profile_photos/${user.uid}.jpg');
          final uploadTask = await ref.putFile(File(image.path));
          print('[Profile] Upload complete. State: \\${uploadTask.state}');
          final url = await ref.getDownloadURL();
          print('[Profile] Download URL: \\${url}');
          if (url.isNotEmpty) {
            // Update Firestore
            await auth.updateProfilePhoto(url);
            print('[Profile] Firestore updated with photoUrl.');
            // Reset local image agar setelah login ulang ambil dari provider
            setState(() => _profileImage = null);
            SnackbarHelper.showSuccess(context, 'Profile photo updated!');
          } else {
            print('[Profile] Download URL is empty!');
            if (mounted) {
              SnackbarHelper.showError(context, 'Failed to get photo URL from storage.');
            }
          }
        } catch (e, s) {
          print('[Profile] Upload error: $e');
          print(s);
          if (mounted) {
            SnackbarHelper.showError(context, 'Failed to upload photo. Please check your connection or storage permission.');
          }
        }
      }
    } catch (e, s) {
      print('[Profile] Picker error: $e');
      print(s);
      if (mounted) {
        SnackbarHelper.showError(context, 'Could not access camera or gallery.');
      }
    }
  }

  void _showImagePickerSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Change Profile Photo',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: _PickerOption(
                      icon: Icons.camera_alt_rounded,
                      label: 'Camera',
                      onTap: () => _pickImage(ImageSource.camera),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _PickerOption(
                      icon: Icons.photo_library_rounded,
                      label: 'Gallery',
                      onTap: () => _pickImage(ImageSource.gallery),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _deleteBooking(int id) async {
    await _sqliteService.deleteBooking(id);
    SnackbarHelper.showInfo(context, 'Booking removed from history');
    _loadBookings();
  }

  Future<void> _removeFavorite(String movieId) async {
    final user = context.read<AppAuthProvider>().user;
    if (user == null) return;
    await context.read<FavoriteProvider>().removeFavorite(user.uid, movieId);
    SnackbarHelper.showInfo(context, 'Removed from favorites');
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AppAuthProvider>();

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: NestedScrollView(
        headerSliverBuilder: (_, __) => [
          SliverToBoxAdapter(
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(20, 60, 20, 24),
              child: Column(
                children: [
                  // Avatar
                  Stack(
                    children: [
                      CircleAvatar(
                        radius: 50,
                        backgroundColor: AppTheme.primaryColor.withOpacity(0.1),
                        backgroundImage: auth.photoUrl.isNotEmpty
                            ? CachedNetworkImageProvider(auth.photoUrl)
                            : _profileImage != null
                                ? FileImage(_profileImage!) as ImageProvider
                                : null,
                        child: (auth.photoUrl.isEmpty && _profileImage == null)
                            ? Text(
                                auth.displayName.isNotEmpty
                                    ? auth.displayName.substring(0, 1).toUpperCase()
                                    : 'U',
                                style: const TextStyle(
                                  fontSize: 36,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.primaryColor,
                                ),
                              )
                            : null,
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: GestureDetector(
                          onTap: _showImagePickerSheet,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryColor,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            child: const Icon(Icons.camera_alt,
                                color: Colors.white, size: 14),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    auth.displayName,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    auth.email,
                    style: const TextStyle(
                        fontSize: 14, color: AppTheme.textSecondary),
                  ),
                  const SizedBox(height: 20),
                  // Admin Panel button
                  if (auth.isAdmin) ...[
                    OutlinedButton.icon(
                      icon: const Icon(Icons.admin_panel_settings, size: 18),
                      label: const Text('Admin Dashboard'),
                      onPressed: () {
                        Navigator.pushNamed(context, AppConstants.routeAdmin);
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.primaryColor,
                        side: const BorderSide(color: AppTheme.primaryColor),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 10),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  // Logout button
                  OutlinedButton.icon(
                    icon: const Icon(Icons.logout_rounded, size: 18),
                    label: const Text('Sign Out'),
                    onPressed: () async {
                      await context.read<AppAuthProvider>().signOut();
                      if (mounted) {
                        Navigator.pushReplacementNamed(
                            context, AppConstants.routeLogin);
                      }
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.errorColor,
                      side: const BorderSide(color: AppTheme.errorColor),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 10),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPersistentHeader(
            pinned: true,
            delegate: _TabBarDelegate(
              TabBar(
                controller: _tabController,
                labelColor: AppTheme.primaryColor,
                unselectedLabelColor: AppTheme.textSecondary,
                indicatorColor: AppTheme.primaryColor,
                indicatorWeight: 3,
                tabs: const [
                  Tab(text: 'Booking History'),
                  Tab(text: 'Favorites'),
                ],
              ),
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabController,
          children: [
            // --- Booking History Tab ---
            _isLoadingBookings
                ? const Center(child: CircularProgressIndicator())
                : _bookings.isEmpty
                    ? _EmptyState(
                        icon: Icons.receipt_long_outlined,
                        message: 'No booking history yet.\nBook a movie to get started!',
                      )
                    : RefreshIndicator(
                        onRefresh: _loadBookings,
                        child: ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: _bookings.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 12),
                          itemBuilder: (_, i) =>
                              _BookingHistoryCard(
                                booking: _bookings[i],
                                onTap: () {
                                  final b = _bookings[i];
                                  final bookingModel = BookingModel(
                                    id: b.id.toString(),
                                    userId: b.userId,
                                    movieId: '',
                                    movieTitle: b.movieTitle,
                                    moviePosterUrl: b.moviePosterUrl,
                                    cinema: b.cinema,
                                    date: b.date,
                                    time: b.time,
                                    seats: b.seats,
                                    totalPrice: b.totalPrice,
                                    bookingCode: b.bookingCode,
                                    timestamp: DateTime.tryParse(b.createdAt) ?? DateTime.now(),
                                  );
                                  final movieModel = MovieModel(
                                    id: '',
                                    title: b.movieTitle,
                                    genre: '',
                                    duration: '',
                                    rating: 0.0,
                                    synopsis: '',
                                    posterUrl: b.moviePosterUrl,
                                    isNowPlaying: false,
                                  );
                                  Navigator.pushNamed(context, AppConstants.routeETicket, arguments: {
                                    'booking': bookingModel,
                                    'movie': movieModel,
                                  });
                                },
                                onDelete: () =>
                                    _deleteBooking(_bookings[i].id!),
                              ),
                        ),
                      ),
            // --- Favorites Tab ---
            Consumer<FavoriteProvider>(
              builder: (context, favProvider, _) {
                final favorites = favProvider.favorites;
                if (_isLoadingFavorites) {
                  return const Center(child: CircularProgressIndicator());
                } else if (favorites.isEmpty) {
                  return _EmptyState(
                    icon: Icons.favorite_border,
                    message: 'No favorites yet.\nHeart a movie to save it here!',
                  );
                } else {
                  return RefreshIndicator(
                    onRefresh: () async {
                      final user = context.read<AppAuthProvider>().user;
                      if (user != null) {
                        await favProvider.loadFavorites(user.uid);
                      }
                    },
                    child: ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: favorites.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (_, i) => _FavoriteCard(
                        movie: favorites[i],
                        onRemove: () => _removeFavorite(favorites[i].movieId),
                      ),
                    ),
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _BookingHistoryCard extends StatelessWidget {
  final LocalBookingModel booking;
  final VoidCallback onDelete;
  final VoidCallback onTap;

  const _BookingHistoryCard({required this.booking, required this.onDelete, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: Key(booking.bookingCode),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        decoration: BoxDecoration(
          color: AppTheme.errorColor,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      confirmDismiss: (_) async {
        return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Delete Booking'),
            content: const Text('Are you sure you want to delete this booking?'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
              TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
            ],
          ),
        ) ?? false;
      },
      onDismissed: (_) => onDelete(),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: const [
              BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 2))
            ],
          ),
        child: Row(
          children: [
            // Poster thumbnail
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                booking.moviePosterUrl,
                width: 50,
                height: 72,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  width: 50,
                  height: 72,
                  color: const Color(0xFFE8EAF6),
                  child: const Icon(Icons.movie, size: 24, color: Colors.grey),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          booking.movieTitle,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${booking.date} • ${booking.time}',
                    style: const TextStyle(
                        fontSize: 12, color: AppTheme.textSecondary),
                  ),
                  Text(
                    booking.cinema,
                    style: const TextStyle(
                        fontSize: 12, color: AppTheme.textSecondary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      _Chip(label: booking.seats.join(', ')),
                      const SizedBox(width: 8),
                      _Chip(
                        label: booking.formattedPrice,
                        color: AppTheme.primaryColor.withOpacity(0.1),
                        textColor: AppTheme.primaryColor,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

class _FavoriteCard extends StatelessWidget {
  final FavoriteMovieModel movie;
  final VoidCallback onRemove;

  const _FavoriteCard({required this.movie, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: Key(movie.movieId),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        decoration: BoxDecoration(
          color: AppTheme.errorColor,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      onDismissed: (_) => onRemove(),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [
            BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 2))
          ],
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                movie.posterUrl,
                width: 50,
                height: 72,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  width: 50,
                  height: 72,
                  color: const Color(0xFFE8EAF6),
                  child: const Icon(Icons.movie, size: 24, color: Colors.grey),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(movie.title,
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary)),
                  const SizedBox(height: 4),
                  Text(movie.genre,
                      style: const TextStyle(
                          fontSize: 12, color: AppTheme.textSecondary)),
                  const SizedBox(height: 6),
                  Row(children: [
                    const Icon(Icons.star_rounded,
                        size: 14, color: Color(0xFFFBBF24)),
                    const SizedBox(width: 4),
                    Text(movie.rating.toStringAsFixed(1),
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w600)),
                  ]),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.favorite, color: Colors.red),
              onPressed: onRemove,
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String message;

  const _EmptyState({required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text(message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppTheme.textSecondary, height: 1.5)),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final Color? color;
  final Color? textColor;

  const _Chip({required this.label, this.color, this.textColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color ?? const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: textColor ?? AppTheme.textSecondary),
      ),
    );
  }
}

class _PickerOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _PickerOption(
      {required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: AppTheme.primaryColor.withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Icon(icon, size: 32, color: AppTheme.primaryColor),
            const SizedBox(height: 8),
            Text(label,
                style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primaryColor)),
          ],
        ),
      ),
    );
  }
}

class _TabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;
  const _TabBarDelegate(this.tabBar);

  @override
  Widget build(_, __, ___) => Container(
        color: Colors.white,
        child: tabBar,
      );

  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  double get minExtent => tabBar.preferredSize.height;

  @override
  bool shouldRebuild(_) => false;
}
