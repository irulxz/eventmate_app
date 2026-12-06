import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'config/app_theme.dart';
import 'providers/admin_category_provider.dart';
import 'providers/admin_dashboard_provider.dart';
import 'providers/admin_item_provider.dart';
import 'providers/admin_transaction_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/item_provider.dart';
import 'providers/notification_provider.dart';
import 'providers/profile_provider.dart';
import 'providers/transaction_provider.dart';
import 'providers/user_dashboard_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/splash_screen.dart';
import 'services/api_client.dart';
import 'services/auth_service.dart';
import 'services/category_service.dart';
import 'services/dashboard_service.dart';
import 'services/item_service.dart';
import 'services/notification_service.dart';
import 'services/profile_service.dart';
import 'services/token_storage.dart';
import 'services/transaction_service.dart';

/// Navigator key global agar interceptor 401 dapat mengarahkan pengguna ke halaman Login.
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Inisialisasi locale Indonesia untuk pemformatan tanggal dan waktu.
  await initializeDateFormatting('id_ID', null);

  final tokenStorage = TokenStorage();
  final apiClient = ApiClient(tokenStorage: tokenStorage);
  final authService = AuthService(
    apiClient: apiClient,
    tokenStorage: tokenStorage,
  );
  final authProvider = AuthProvider(
    authService: authService,
    tokenStorage: tokenStorage,
  );

  // Jika endpoint terproteksi mengembalikan 401, bersihkan sesi dan kembali ke Login.
  apiClient.onUnauthorized = () {
    authProvider.clearSessionLocally();
    navigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  };

  runApp(
    EventMateApp(
      apiClient: apiClient,
      authProvider: authProvider,
    ),
  );
}

class EventMateApp extends StatelessWidget {
  final ApiClient apiClient;
  final AuthProvider authProvider;

  const EventMateApp({
    super.key,
    required this.apiClient,
    required this.authProvider,
  });

  @override
  Widget build(BuildContext context) {
    final categoryService = CategoryService(apiClient: apiClient);
    final itemService = ItemService(apiClient: apiClient);
    final transactionService = TransactionService(apiClient: apiClient);
    final notificationService = NotificationService(apiClient: apiClient);
    final dashboardService = DashboardService(apiClient: apiClient);
    final profileService = ProfileService(apiClient: apiClient);

    return MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: apiClient),
        ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
        ChangeNotifierProvider<ProfileProvider>(
          create: (_) => ProfileProvider(profileService: profileService),
        ),
        // Provider User
        ChangeNotifierProvider<UserDashboardProvider>(
          create: (_) =>
              UserDashboardProvider(dashboardService: dashboardService),
        ),
        ChangeNotifierProvider<ItemProvider>(
          create: (_) => ItemProvider(
            itemService: itemService,
            categoryService: categoryService,
          ),
        ),
        ChangeNotifierProvider<TransactionProvider>(
          create: (_) =>
              TransactionProvider(transactionService: transactionService),
        ),
        ChangeNotifierProvider<NotificationProvider>(
          create: (_) =>
              NotificationProvider(notificationService: notificationService),
        ),
        // Provider Admin
        ChangeNotifierProvider<AdminDashboardProvider>(
          create: (_) =>
              AdminDashboardProvider(dashboardService: dashboardService),
        ),
        ChangeNotifierProvider<AdminCategoryProvider>(
          create: (_) =>
              AdminCategoryProvider(categoryService: categoryService),
        ),
        ChangeNotifierProvider<AdminItemProvider>(
          create: (_) => AdminItemProvider(
            itemService: itemService,
            categoryService: categoryService,
          ),
        ),
        ChangeNotifierProvider<AdminTransactionProvider>(
          create: (_) =>
              AdminTransactionProvider(transactionService: transactionService),
        ),
      ],
      child: MaterialApp(
        title: 'EventMate',
        debugShowCheckedModeBanner: false,
        navigatorKey: navigatorKey,
        theme: AppTheme.lightTheme,
        home: const SplashScreen(),
      ),
    );
  }
}
