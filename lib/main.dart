import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/app_config.dart';
import 'core/app_info.dart';
import 'core/app_router.dart';
import 'core/app_theme.dart';
import 'core/formatters.dart';
import 'providers/asset_list_request.dart';
import 'providers/auth_provider.dart';
import 'providers/notification_badge_provider.dart';
import 'providers/settings_provider.dart';
import 'providers/ticket_list_request.dart';
import 'repositories/asset_repository.dart';
import 'repositories/assignment_repository.dart';
import 'repositories/auth_repository.dart';
import 'repositories/audit_repository.dart';
import 'repositories/category_repository.dart';
import 'repositories/department_repository.dart';
import 'repositories/employee_repository.dart';
import 'repositories/maintenance_repository.dart';
import 'repositories/notification_repository.dart';
import 'repositories/report_repository.dart';
import 'repositories/ticket_repository.dart';
import 'repositories/user_repository.dart';
import 'screens/home/home_content.dart';
import 'services/api_client.dart';
import 'services/list_cache.dart';
import 'services/settings_storage.dart';
import 'services/token_storage.dart';
import 'widgets/camera_code_reader.dart';

/// Yalnızca servisleri oluşturur, genel provider'ları ağaca ekler ve uygulamayı başlatır (docs/03).
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AppInfo.registerLicenses();
  await initializeFormatters();
  final config = AppConfig.fromEnvironment();
  final tokenStorage = SecureTokenStorage();
  final apiClient = ApiClient(config: config, tokenStorage: tokenStorage);
  final authRepository = AuthRepository(apiClient);
  final authProvider = AuthProvider(
    repository: authRepository,
    tokenStorage: tokenStorage,
  )..attachTo(apiClient);
  final settings = SettingsProvider(PrefsSettingsStorage());
  // Telefondan okunur, ağ beklenmez; ilk yönlendirme ve ilk karenin teması bu değerlere bakar.
  await settings.load();
  runApp(
    ItOpsApp(
      config: config,
      apiClient: apiClient,
      authRepository: authRepository,
      authProvider: authProvider,
      settings: settings,
      listStorage: PrefsListStorage(),
    ),
  );
}

class ItOpsApp extends StatefulWidget {
  const ItOpsApp({
    super.key,
    required this.config,
    required this.apiClient,
    required this.authRepository,
    required this.authProvider,
    required this.settings,
    required this.listStorage,
    this.codeReader = CameraCodeReader.new,
    this.clock = DateTime.now,
  });

  final AppConfig config;
  final ApiClient apiClient;
  final AuthRepository authRepository;
  final AuthProvider authProvider;
  final SettingsProvider settings;

  /// Son görülen listelerin saklandığı yer (FR-63).
  final ListStorage listStorage;

  /// QR / barkod okuyucu; testte kamera olmadığı için yerine sahtesi verilir.
  final CodeReaderBuilder codeReader;

  /// Selamlamanın ve saklanan listelerin saati; testte sabitlenir.
  final Clock clock;

  @override
  State<ItOpsApp> createState() => _ItOpsAppState();
}

class _ItOpsAppState extends State<ItOpsApp> {
  // Router bir kez oluşturulur; her build'de yenilenseydi açık ekran kaybolurdu.
  late final _router = createRouter(widget.authProvider, widget.settings);
  late final NotificationRepository _notifications;
  late final NotificationBadgeProvider _badge;
  late final ListCache _listCache;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _listCache = ListCache(
      widget.listStorage,
      now: widget.clock,
      isConnected: widget.apiClient.isConnected,
    );
    widget.authProvider.addListener(_syncListCache);
    _syncListCache();
    _notifications = NotificationRepository(widget.apiClient);
    _badge = NotificationBadgeProvider(
      repository: _notifications,
      auth: widget.authProvider,
    );
    // Uygulama arka plandan dönünce okunmamış sayısı ve açık bildirim listesi tazelenir (FR-42).
    _lifecycle = AppLifecycleListener(onResume: _badge.refreshAll);
  }

  /// Kopyalar ancak sunucu oturumu doğrulayınca açılır, oturum bitince silinir (FR-63).
  void _syncListCache() {
    final auth = widget.authProvider;
    switch ((auth.status, auth.user)) {
      case (AuthStatus.signedIn, final user?):
        _listCache.open(userId: user.id, role: user.role);
      case (AuthStatus.signedOut, _):
        _listCache.close();
      default: // Açılış kontrolü sürüyor: ne okunur ne silinir.
    }
  }

  @override
  void dispose() {
    widget.authProvider.removeListener(_syncListCache);
    _lifecycle.dispose();
    _badge.dispose();
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AppConfig>.value(value: widget.config),
        Provider<ApiClient>.value(value: widget.apiClient),
        Provider<AuthRepository>.value(value: widget.authRepository),
        Provider<ReportRepository>(
          create: (_) => ReportRepository(widget.apiClient),
        ),
        Provider<AssetRepository>(
          create: (_) => AssetRepository(widget.apiClient),
        ),
        Provider<TicketRepository>(
          create: (_) => TicketRepository(widget.apiClient),
        ),
        Provider<AssignmentRepository>(
          create: (_) => AssignmentRepository(widget.apiClient),
        ),
        Provider<MaintenanceRepository>(
          create: (_) => MaintenanceRepository(widget.apiClient),
        ),
        Provider<EmployeeRepository>(
          create: (_) => EmployeeRepository(widget.apiClient),
        ),
        Provider<UserRepository>(
          create: (_) => UserRepository(widget.apiClient),
        ),
        Provider<AuditRepository>(
          create: (_) => AuditRepository(widget.apiClient),
        ),
        Provider<CategoryRepository>(
          create: (_) => CategoryRepository(widget.apiClient),
        ),
        Provider<DepartmentRepository>(
          create: (_) => DepartmentRepository(widget.apiClient),
        ),
        Provider<NotificationRepository>.value(value: _notifications),
        Provider<ListCache>.value(value: _listCache),
        Provider<Clock>.value(value: widget.clock),
        Provider<CodeReaderBuilder>.value(value: widget.codeReader),
        ChangeNotifierProvider<AuthProvider>.value(value: widget.authProvider),
        ChangeNotifierProvider<SettingsProvider>.value(value: widget.settings),
        ChangeNotifierProvider<NotificationBadgeProvider>.value(value: _badge),
        ChangeNotifierProvider(create: (_) => AssetListRequest()),
        ChangeNotifierProvider(create: (_) => TicketListRequest()),
      ],
      child: Selector<SettingsProvider, ThemeMode>(
        selector: (_, settings) => settings.themeMode,
        builder: (context, themeMode, _) => MaterialApp.router(
          title: AppInfo.name,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: themeMode,
          // Telefonun dili ne olursa olsun hazır metinler ("Geri" gibi) Türkçe.
          locale: const Locale('tr'),
          supportedLocales: const [Locale('tr')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          routerConfig: _router,
        ),
      ),
    );
  }
}
