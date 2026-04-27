// lib/main.dart
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'data/services/notification_service.dart';
import 'providers/auth_provider.dart';
import 'presentation/screens/splash/splash_screen.dart';
import 'presentation/screens/auth/login_screen.dart';
import 'presentation/screens/auth/register_screen.dart';
import 'presentation/screens/home/home_screen.dart';
import 'presentation/screens/movie_detail/movie_detail_screen.dart';
import 'presentation/screens/seat_selection/seat_selection_screen.dart';
import 'presentation/screens/checkout/checkout_screen.dart';
import 'presentation/screens/eticket/eticket_screen.dart';
import 'presentation/screens/profile/profile_screen.dart';
import 'presentation/screens/admin/admin_dashboard_screen.dart';
import 'providers/favorite_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Initialize Local Notifications
  await NotificationService().initialize();

  runApp(const TixnowApp());
}

class TixnowApp extends StatelessWidget {
  const TixnowApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppAuthProvider()),
        ChangeNotifierProvider(create: (_) => FavoriteProvider()),
      ],
      child: MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        initialRoute: AppConstants.routeSplash,
        routes: {
          AppConstants.routeSplash:   (_) => const SplashScreen(),
          AppConstants.routeLogin:    (_) => const LoginScreen(),
          AppConstants.routeRegister: (_) => const RegisterScreen(),
          AppConstants.routeHome:     (_) => const HomeScreen(),
          AppConstants.routeMovieDetail:   (_) => const MovieDetailScreen(),
          AppConstants.routeSeatSelection: (_) => const SeatSelectionScreen(),
          AppConstants.routeCheckout:      (_) => const CheckoutScreen(),
          AppConstants.routeETicket:       (_) => const ETicketScreen(),
          AppConstants.routeProfile:       (_) => const ProfileScreen(),
          AppConstants.routeAdmin:         (_) => const AdminDashboardScreen(),
        },
      ),
    );
  }
}
