import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'screens/auth_screen.dart';
import 'screens/customer_home.dart';
import 'screens/manage_home.dart';
import 'screens/splash_screen.dart';
import 'screens/staff_status_screen.dart';
import 'theme.dart';
import 'widgets/mobile_frame.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const ProviderScope(child: SmartQApp()));
}

class SmartQApp extends ConsumerStatefulWidget {
  const SmartQApp({super.key});

  @override
  ConsumerState<SmartQApp> createState() => _SmartQAppState();
}

class _SmartQAppState extends ConsumerState<SmartQApp> {
  bool showSplash = true;
//welcome screen is shown only once when the app is launched. After that, it will not be shown again until the app is restarted.
  @override
  Widget build(BuildContext context) {
    final authAsync = ref.watch(authStateProvider);
//ref.watch(authStateProvider) listens to the authentication state of the user. It returns an AsyncValue that can be in one of three states: loading, error, or data. The app uses this to determine what screen to show based on whether the user is signed in or not.
    return MaterialApp(
      title: 'SmartQ',
      debugShowCheckedModeBanner: false,
      theme: appTheme,
      // Center every screen inside a 430px phone-shaped container on Chrome
      builder: (_, child) => MobileFrame(child: child ?? const SizedBox()),
      home: authAsync.when(
        loading: () => const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
        error: (e, _) => Scaffold(
          body: Center(child: Text('Auth error: $e')),
        ),
        data: (firebaseUser) {
          if (firebaseUser == null) {
            if (showSplash) {
              return SplashScreen(
                onGetStarted: () => setState(() => showSplash = false),
              );
            }
            return AuthScreen(
              onBack: () => setState(() => showSplash = true),
            );
          }
          return _UserGate(key: ValueKey(firebaseUser.uid));
        },
      ),
    );
  }
}

// Routes signed-in users based on their role and approval status
//usergate is a widget that listens to the current user's profile and routes them to the appropriate screen based on their role and approval status. 
//It uses the currentUserProvider to fetch the user's profile and displays different screens based on whether the user is a customer, an approved staff member, or an unapproved staff member.
class _UserGate extends ConsumerWidget {
  const _UserGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(currentUserProvider);

    return userAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Could not load profile: $e'),
              TextButton(
                onPressed: () => ref.read(authServiceProvider).signOut(),
                child: const Text('Logout'),
              ),
            ],
          ),
        ),
      ),
      data: (user) {
        if (user == null) {
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 12),
                  const Text('Setting up your account...'),
                  TextButton(
                    onPressed: () => ref.read(authServiceProvider).signOut(),
                    child: const Text('Logout'),
                  ),
                ],
              ),
            ),
          );
        }
        if (user.isCustomer) return const CustomerHome();
        if (user.isApproved && user.orgId.isNotEmpty) {
          return ManageHome(user.orgId, isAdmin: user.isAdmin);
        }
        return StaffStatusScreen(user);
      },
    );
  }
}
