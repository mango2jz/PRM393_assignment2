import 'package:flutter/material.dart';
import 'services/database_helper.dart';
import 'services/auth_service.dart';
import 'screens/login_screen.dart';
import 'screens/todo_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final databaseHelper = DatabaseHelper();
  final authService = AuthService(databaseHelper: databaseHelper);
  try {
    await databaseHelper.initDatabase();
    await authService.init();
  } catch (e) {
    runApp(_ErrorApp(error: e.toString()));
    return;
  }
  runApp(MyApp(authService: authService, databaseHelper: databaseHelper));
}

class _ErrorApp extends StatelessWidget {
  const _ErrorApp({required this.error});
  final String error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 64, color: Colors.red),
                const SizedBox(height: 16),
                const Text(
                  'Failed to start the app',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text('Please restart the app.'),
                const SizedBox(height: 16),
                Text(error, style: const TextStyle(color: Colors.grey, fontSize: 12)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, required this.authService, required this.databaseHelper});

  final AuthService authService;
  final DatabaseHelperBase databaseHelper;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Todo List',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
        ),
      ),
      home: _AuthGate(
        authService: authService,
        databaseHelper: databaseHelper,
      ),
    );
  }
}

class _AuthGate extends StatefulWidget {
  const _AuthGate({required this.authService, required this.databaseHelper});

  final AuthService authService;
  final DatabaseHelperBase databaseHelper;

  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> {
  bool _checking = true;

  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    final loggedIn = await widget.authService.isLoggedIn();
    if (!mounted) return;
    setState(() => _checking = false);
    if (loggedIn) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => TodoPage(
            title: 'Todo List',
            databaseHelper: widget.databaseHelper,
            authService: widget.authService,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_checking) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    return LoginScreen(
      authService: widget.authService,
      databaseHelper: widget.databaseHelper,
    );
  }
}
