import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:deer_bookclub_app/screens/Auth/onboarding_page.dart';

void main() {
  // enable immersive mode - app takes full screen so no android navbar etc.
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setEnabledSystemUIMode(
    SystemUiMode.immersiveSticky,
  );

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
    ),
  );

  // run app
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFE74265),
        ),
      ),
      home: OnBoardingPage(),
      debugShowCheckedModeBanner: false,
      // home: const MyHomePage(),
    );
  }
}