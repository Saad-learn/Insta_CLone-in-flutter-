import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:insta_clone/providers/image_upload_provider.dart';
import 'package:insta_clone/providers/navigation_provider.dart';
import 'package:insta_clone/providers/register_form_provider.dart';
import 'package:insta_clone/screens/auth_wrapper.dart';
import 'package:insta_clone/screens/authenticated_screens.dart';
import 'package:insta_clone/screens/login_screen.dart';
import 'package:insta_clone/screens/register_screen.dart';
import 'package:insta_clone/screens/register_screen_two.dart';
import 'package:insta_clone/screens/saved_posts_screen.dart';
import 'package:insta_clone/screens/upload_post_screen.dart';
import 'package:insta_clone/screens/upload_reel_screen.dart';
import 'package:insta_clone/services/auth_service.dart';
import 'package:insta_clone/utils/constants.dart';
import 'package:insta_clone/utils/generate_route.dart';
import 'package:provider/provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  const firebaseOptions = FirebaseOptions(
    apiKey: 'AIzaSyCIBpBagzD3pORCe0gSwGY1Oz0T3YyYoR0',
    appId: '1:144809664701:web:7d88900cc8188735ca17d4',
    messagingSenderId: '144809664701',
    projectId: 'insta-clone-9f684',
    storageBucket: 'insta-clone-9f684.firebasestorage.app',
    authDomain: 'insta-clone-9f684.firebaseapp.com',
    measurementId: 'G-W739PSXVFQ',
  );

  try {
    if (kIsWeb) {
      await Firebase.initializeApp(options: firebaseOptions);
    } else {
      await Firebase.initializeApp();
    }
  } catch (e, st) {
    debugPrint('Firebase initialization failed: $e');
    debugPrint('$st');
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AuthService>(create: (_) => AuthService()),
        StreamProvider(
          create: (context) => context.read<AuthService>().user,
          initialData: null,
        ),
        ChangeNotifierProvider(create: (_) => RegisterFormProvider()),
        ChangeNotifierProvider(create: (_) => NavigationProvider()),
        ChangeNotifierProvider(create: (_) => ImageUploadProvider()),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        navigatorKey: navigatorKey,
        theme: themeData,
        home: const AuthWrapper(),
        routes: {
          // Route through the auth gate so opening this URL directly (for
          // example after a browser refresh) cannot render authenticated
          // screens before Firebase restores the session.
          AuthenticatedScreens.routeName: (context) => const AuthWrapper(),
          LoginScreen.routeName: (context) => const LoginScreen(),
          RegisterScreen.routeName: (context) => const RegisterScreen(),
          RegisterScreenTwo.routeName: (context) => const RegisterScreenTwo(),
          UploadPostScreen.routeName: (context) => const UploadPostScreen(),
          UploadReelScreen.routeName: (context) => const UploadReelScreen(),
          SavedPostsScreen.routeName: (context) => const SavedPostsScreen(),
        },
        // For dynamic routes
        onGenerateRoute: (settings) => generateRoute(settings),
      ),
    );
  }
}
