import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/app_config.dart';
import 'core/app_theme.dart';
import 'providers/auth_provider.dart';
import 'repositories/auth_repository.dart';
import 'screens/startup/startup_screen.dart';
import 'services/api_client.dart';
import 'services/token_storage.dart';

/// Yalnızca servisleri oluşturur, genel provider'ları ağaca ekler ve uygulamayı başlatır (docs/03).
void main() {
  final config = AppConfig.fromEnvironment();
  final tokenStorage = SecureTokenStorage();
  final apiClient = ApiClient(config: config, tokenStorage: tokenStorage);
  final authProvider = AuthProvider(
    repository: AuthRepository(apiClient),
    tokenStorage: tokenStorage,
  )..attachTo(apiClient);
  runApp(
    ItOpsApp(config: config, apiClient: apiClient, authProvider: authProvider),
  );
}

class ItOpsApp extends StatelessWidget {
  const ItOpsApp({
    super.key,
    required this.config,
    required this.apiClient,
    required this.authProvider,
  });

  final AppConfig config;
  final ApiClient apiClient;
  final AuthProvider authProvider;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AppConfig>.value(value: config),
        Provider<ApiClient>.value(value: apiClient),
        ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
      ],
      // Geçici: go_router (MaterialApp.router) Adım 7'de gelecek.
      child: MaterialApp(
        title: 'ITOps Mobile',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.system,
        home: const StartupScreen(),
      ),
    );
  }
}
