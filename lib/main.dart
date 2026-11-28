import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:smart_crops/app/router/app_router.dart';
import 'package:smart_crops/app/router/auth_session_bridge.dart';
import 'package:smart_crops/app/router/onboarding_controller.dart';
import 'package:smart_crops/app/theme/app_theme.dart';
import 'package:smart_crops/app/localization/language_preference.dart';
import 'package:smart_crops/app/localization/locale_provider.dart';
import 'package:smart_crops/app/analytics/analytics.dart';
import 'package:smart_crops/app/analytics/route_observer.dart';
import 'package:smart_crops/app/build_config.dart';
import 'package:smart_crops/app/localization/ceb_fallback_localizations.dart';
import 'package:smart_crops/app/deep_link_handler.dart';
import 'package:smart_crops/app/push/push_notifications.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_crops/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'services/smart_crops_service.dart';
import 'services/weather_service.dart';
import 'features/pro/services/agri_pro_entitlement.dart';
import 'features/pro/domain/billing.dart';
import 'features/profile/services/device_place_finder.dart';
import 'features/scan/data/shared_preferences_scan_queue_store.dart';
import 'features/scan/services/scan_queue_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load environment variables from .env
  await dotenv.load(fileName: ".env");

  // Initialize Supabase with live keys from .env
  await Supabase.initialize(
    url: dotenv.env['SUPABASE_URL'] ?? 'https://placeholder-smart-crops.supabase.co',
    anonKey: dotenv.env['SUPABASE_ANON_KEY'] ?? 'ey_placeholder_anon_key_for_build_verification',
  );

  // Initialize language preference
  final languagePreference = LanguagePreference(
    store: SharedPreferencesLanguageStore(),
  );
  await languagePreference.load();

  final weatherService = WeatherService();
  await weatherService.restoreCachedWeather();

  final smartCropsService = SmartCropsService();
  await smartCropsService.initializeUserData();
  await smartCropsService.startRealtimeNotifications();

  final agriProEntitlement = AgriProEntitlement();
  await agriProEntitlement.load();

  // Onboarding is per device. Profile setup is per account, so it follows the
  // signed-in Farmer's own profile rather than a flag saved on the phone.
  final prefs = await SharedPreferences.getInstance();
  final onboardingController = OnboardingController(
    onboardingComplete: prefs.getBool('onboarding_complete') ?? false,
    profileComplete: smartCropsService.currentUserProfile?.isComplete ?? false,
  );
  smartCropsService.addListener(
    () => onboardingController.syncProfile(smartCropsService.currentUserProfile),
  );

  // Google and Facebook sign-in complete after launch, through a deep link.
  final authChanges = AuthSessionBridge(
    changes: Supabase.instance.client.auth.onAuthStateChange,
    onSignedIn: () async {
      await smartCropsService.initializeUserData();
      await smartCropsService.startRealtimeNotifications();
      // Agri Pro belongs to the account; without this the last Farmer's
      // plan would carry over to whoever signs in next.
      await agriProEntitlement.load();
    },
    onSignedOut: agriProEntitlement.load,
  );

  final localeProvider = LocaleProvider(preference: languagePreference);

  final analytics = Analytics(
    sink: kRemoteAnalyticsEnabled
        ? SupabaseAnalyticsSink(Supabase.instance.client)
        : const DebugAnalyticsSink(),
    language: () => localeProvider.currentLocale,
    tier: () => agriProEntitlement.isPro ? 'pro' : 'free',
  );

  runApp(SmartCropsApp(
    languagePreference: languagePreference,
    weatherService: weatherService,
    smartCropsService: smartCropsService,
    agriProEntitlement: agriProEntitlement,
    onboardingController: onboardingController,
    billingRepository: SimulatedProBilling(Supabase.instance.client),
    localeProvider: localeProvider,
    analytics: analytics,
    authChanges: authChanges,
  ));
}

class SmartCropsApp extends StatefulWidget {
  const SmartCropsApp({
    super.key,
    required this.languagePreference,
    required this.weatherService,
    required this.smartCropsService,
    required this.onboardingController,
    required this.agriProEntitlement,
    required this.billingRepository,
    required this.localeProvider,
    required this.analytics,
    this.authChanges,
  });

  final LanguagePreference languagePreference;
  final WeatherService weatherService;
  final SmartCropsService smartCropsService;
  final OnboardingController onboardingController;
  final AgriProEntitlement agriProEntitlement;
  final BillingRepository billingRepository;
  final LocaleProvider localeProvider;
  final Analytics analytics;
  final Listenable? authChanges;

  @override
  State<SmartCropsApp> createState() => _SmartCropsAppState();
}

class _SmartCropsAppState extends State<SmartCropsApp> {
  late final GoRouter _router;
  late final DeepLinkHandler _deepLinks;
  late final PushNotificationsService _push;

  @override
  void initState() {
    super.initState();
    _router = buildAppRouter(
      onboarding: widget.onboardingController,
      authChanges: widget.authChanges,
      observers: [AnalyticsRouteObserver(widget.analytics)],
    );
    _deepLinks = DeepLinkHandler(_router);
    _deepLinks.start();
    _push = PushNotificationsService(_router);
    _push.init();
  }

  @override
  void dispose() {
    _deepLinks.stop();
    _push.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: widget.smartCropsService),
        ChangeNotifierProvider.value(value: widget.weatherService),
        ChangeNotifierProvider.value(value: widget.onboardingController),
        ChangeNotifierProvider.value(value: widget.agriProEntitlement),
        Provider<BillingRepository>.value(value: widget.billingRepository),
        Provider<DevicePlaceFinder>(create: (_) => const GeolocatorPlaceFinder()),
        ChangeNotifierProvider(
          create: (context) => ScanQueueProvider(
            store: SharedPreferencesScanQueueStore(),
            service: context.read<SmartCropsService>(),
          )..initialize(),
        ),
        ChangeNotifierProvider<LocaleProvider>.value(value: widget.localeProvider),
        Provider<Analytics>.value(value: widget.analytics),
      ],
      child: Consumer<LocaleProvider>(
        builder: (context, localeProvider, _) {
          return MaterialApp.router(
            title: 'Smart Crops (Agri Lynk)',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            locale: Locale(localeProvider.currentLocale),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              CebMaterialLocalizationsDelegate(),
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
              CebCupertinoLocalizationsDelegate(),
            ],
            supportedLocales: const [
              Locale('en'),
              Locale('tl'),
              Locale('ceb'),
            ],
            routerConfig: _router,
          );
        },
      ),
    );
  }
}

