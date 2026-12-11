import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'app_check_bootstrap.dart';
import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'views/received_confirmation_page.dart';
import 'views/request_page.dart';
import 'views/tracking_page.dart';
import 'views/admin/admin_login.dart';

typedef EnsureInitializedFn = WidgetsBinding Function();
typedef InitializeFirebaseFn =
    Future<FirebaseApp> Function({String? name, FirebaseOptions? options});
typedef RunAppFn = void Function(Widget app);

Future<void> bootstrapApp({
  EnsureInitializedFn ensureInitialized =
      WidgetsFlutterBinding.ensureInitialized,
  InitializeFirebaseFn initializeFirebase = Firebase.initializeApp,
  Future<void> Function()? initializeAppCheck,
  RunAppFn runAppFn = runApp,
  Widget app = const WanderStampApp(),
}) async {
  ensureInitialized();
  await initializeFirebase(options: DefaultFirebaseOptions.currentPlatform);
  await initializeAppCheck?.call();
  runAppFn(ChangeNotifierProvider(create: (_) => AuthProvider(), child: app));
}

void main() async {
  await bootstrapApp(initializeAppCheck: setupAppCheck);
}

class WanderStampApp extends StatelessWidget {
  final TileProvider Function()? tileProviderFactory;

  const WanderStampApp({super.key, this.tileProviderFactory});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'WanderStamp',
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.amber),
      initialRoute: '/',
      onGenerateRoute: (settings) {
        final route = Uri.tryParse(settings.name ?? '');
        if (route?.path == '/admin-login') {
          return MaterialPageRoute(builder: (_) => const AdminLoginPage());
        }
        if (route?.path == '/received') {
          return MaterialPageRoute(
            builder: (_) => ReceivedConfirmationPage(
              receiptToken: route?.queryParameters['token'],
              standalone: true,
            ),
          );
        }
        if (route?.path == '/track') {
          final code = route?.queryParameters['code'] ?? '';
          return MaterialPageRoute(
            builder: (_) => MainNavigator(
              tileProviderFactory: tileProviderFactory,
              initialIndex: 1,
              initialTrackingQuery: RegExp(r'^[A-Za-z0-9_-]{1,128}).hasMatch(code)
                  ? code
                  : '',
            ),
          );
        }

        int initialTab = 0;
        String initialTrackQuery = "";
        final args = settings.arguments;
        if (args is Map) {
          initialTab = (args['initialTab'] as int?) ?? 0;
          initialTrackQuery = (args['initialTrackQuery'] as String?) ?? "";
        }

        return MaterialPageRoute(
          builder: (_) => MainNavigator(
            tileProviderFactory: tileProviderFactory,
            initialIndex: initialTab,
            initialTrackingQuery: initialTrackQuery,
          ),
        );
      },
    );
  }
}

class MainNavigator extends StatefulWidget {
  final int initialIndex;
  final String initialTrackingQuery;
  final TileProvider Function()? tileProviderFactory;

  const MainNavigator({
    super.key,
    this.initialIndex = 0,
    this.initialTrackingQuery = "",
    this.tileProviderFactory,
  });

  @override
  State<MainNavigator> createState() => _MainNavigatorState();
}

class _MainNavigatorState extends State<MainNavigator> {
  late int _idx;
  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _idx = widget.initialIndex;
    _pages = [
      const RequestPage(),
      TrackingPage(
        initialSearchQuery: widget.initialTrackingQuery,
        tileProviderFactory: widget.tileProviderFactory,
      ),
      const ReceivedConfirmationPage(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("📮 WanderStamp"), centerTitle: true),
      body: IndexedStack(
        // 使用 IndexedStack 可以保留頁面狀態
        index: _idx,
        children: _pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _idx,
        onDestinationSelected: (i) => setState(() => _idx = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.send_rounded),
            label: "Request",
          ),
          NavigationDestination(
            icon: Icon(Icons.history_edu_rounded),
            label: "Track",
          ),
          NavigationDestination(
            icon: Icon(Icons.volunteer_activism_rounded),
            label: "Received",
          ),
        ],
      ),
    );
  }
}
).hasMatch(code)
                  ? code
                  : '',
            ),
          );
        }

        int initialTab = 0;
        String initialTrackQuery = "";
        final args = settings.arguments;
        if (args is Map) {
          initialTab = (args['initialTab'] as int?) ?? 0;
          initialTrackQuery = (args['initialTrackQuery'] as String?) ?? "";
        }

        return MaterialPageRoute(
          builder: (_) => MainNavigator(
            tileProviderFactory: tileProviderFactory,
            initialIndex: initialTab,
            initialTrackingQuery: initialTrackQuery,
          ),
        );
      },
    );
  }
}

class MainNavigator extends StatefulWidget {
  final int initialIndex;
  final String initialTrackingQuery;
  final TileProvider Function()? tileProviderFactory;

  const MainNavigator({
    super.key,
    this.initialIndex = 0,
    this.initialTrackingQuery = "",
    this.tileProviderFactory,
  });

  @override
  State<MainNavigator> createState() => _MainNavigatorState();
}

class _MainNavigatorState extends State<MainNavigator> {
  late int _idx;
  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _idx = widget.initialIndex;
    _pages = [
      const RequestPage(),
      TrackingPage(
        initialSearchQuery: widget.initialTrackingQuery,
        tileProviderFactory: widget.tileProviderFactory,
      ),
      const ReceivedConfirmationPage(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("📮 WanderStamp"), centerTitle: true),
      body: IndexedStack(
        // 使用 IndexedStack 可以保留頁面狀態
        index: _idx,
        children: _pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _idx,
        onDestinationSelected: (i) => setState(() => _idx = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.send_rounded),
            label: "Request",
          ),
          NavigationDestination(
            icon: Icon(Icons.history_edu_rounded),
            label: "Track",
          ),
          NavigationDestination(
            icon: Icon(Icons.volunteer_activism_rounded),
            label: "Received",
          ),
        ],
      ),
    );
  }
}
