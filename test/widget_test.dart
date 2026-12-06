import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:eventmate_app/main.dart';
import 'package:eventmate_app/providers/auth_provider.dart';
import 'package:eventmate_app/services/api_client.dart';
import 'package:eventmate_app/services/auth_service.dart';
import 'package:eventmate_app/services/token_storage.dart';

void main() {
  testWidgets('EventMateApp renders splash screen', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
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

    await tester.pumpWidget(
      EventMateApp(apiClient: apiClient, authProvider: authProvider),
    );

    expect(find.text('EventMate'), findsOneWidget);
  });
}
