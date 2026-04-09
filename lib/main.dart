import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'screens/auth_screen.dart';
import 'screens/home_screen.dart';
import 'services/supabase_service.dart';
import 'utils/constants.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://rbrdamampterhwudzvbk.supabase.co',
    anonKey: 'sb_publishable_GEk_jdDOrGkyE8mhNFu7Nw_Dmj2yKzm',
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      SupabaseService().setContext(navigatorKey.currentContext!);
    });

    return MaterialApp(
      title: AppConstants.appTitle,
      navigatorKey: navigatorKey,
      theme: ThemeData(
        primaryColor: AppConstants.primaryColor,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppConstants.primaryColor,
          primary: AppConstants.primaryColor,
        ),
        useMaterial3: true,
      ),
      home: StreamBuilder<AuthState>(
        stream: SupabaseService().authState,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.active) {
            final session = SupabaseService().currentSession;
            final user = SupabaseService().currentUser;

            if (session != null && user != null) {
              if (user.confirmedAt == null) {
                return const EmailVerificationScreen();
              }
              return const HomeScreen();
            }
            return const AuthScreen();
          }

          return const Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Загрузка...'),
                ],
              ),
            ),
          );
        },
      ),
      debugShowCheckedModeBanner: false,
    );
  }
}

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

class EmailVerificationScreen extends StatefulWidget {
  const EmailVerificationScreen({super.key});

  @override
  State<EmailVerificationScreen> createState() => _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends State<EmailVerificationScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  bool _isLoading = false;
  bool _isResending = false;

  @override
  void initState() {
    super.initState();
    _checkEmailVerification();
  }

  Future<void> _checkEmailVerification() async {
    await Future.delayed(const Duration(seconds: 3));
    final user = _supabaseService.currentUser;
    if (user?.confirmedAt != null && mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const HomeScreen()),
      );
      return;
    }
    if (mounted) {
      _checkEmailVerification();
    }
  }

  Future<void> _resendVerification() async {
    setState(() => _isResending = true);
    await _supabaseService.sendEmailVerification();
    setState(() => _isResending = false);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Письмо с подтверждением отправлено повторно'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  Future<void> _logout() async {
    setState(() => _isLoading = true);
    await _supabaseService.signOut();
    setState(() => _isLoading = false);
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const AuthScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _supabaseService.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Подтверждение email'),
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.email_outlined, size: 100, color: Colors.orange),
            const SizedBox(height: 24),
            const Text(
              'Подтвердите ваш email',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Text(
              'Мы отправили письмо с подтверждением на\n${user?.email ?? 'ваш email'}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 16),
            const Text(
              'Пожалуйста, перейдите по ссылке в письме,\nчтобы подтвердить аккаунт',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 32),
            if (_isLoading)
              const CircularProgressIndicator()
            else ...[
              ElevatedButton.icon(
                onPressed: _isResending ? null : _resendVerification,
                icon: _isResending
                    ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
                    : const Icon(Icons.send),
                label: Text(_isResending ? 'Отправка...' : 'Отправить письмо повторно'),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 50),
                ),
              ),
              const SizedBox(height: 16),
              TextButton.icon(
                onPressed: _logout,
                icon: const Icon(Icons.logout),
                label: const Text('Выйти и войти в другой аккаунт'),
                style: TextButton.styleFrom(foregroundColor: Colors.red),
              ),
            ],
          ],
        ),
      ),
    );
  }
}