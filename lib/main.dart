import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:animated_splash_screen/animated_splash_screen.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:transportation/screens/Dashboard.dart';
import 'package:transportation/trips/tripsScreen.dart';
import 'package:page_transition/page_transition.dart';
import 'Auth/LogIn.dart';
import 'firebase_options.dart';
void main() async {
  WidgetsFlutterBinding.ensureInitialized(); // ✅ هذا ضروري
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});
  @override
  State<MyApp> createState() => _MyAppState();
}
class _MyAppState extends State<MyApp> {

  Widget build(BuildContext context){
    return MaterialApp(
        routes: {
          '/login': (context) => LoginPage(),
        },
        debugShowCheckedModeBanner: false,
        home:AnimatedSplashScreen(
          duration: 5000,
          splash: Column(
            children: [

              Expanded(child: Lottie.asset('images/splash.json',)),
              Text('TransGo',style:TextStyle(fontSize: 30,fontWeight: FontWeight.bold,color: Colors.indigoAccent) ,)
            ],
          ),
          splashIconSize: 300,
          nextScreen:  _handleAuthState(),
          splashTransition: SplashTransition.fadeTransition,
          animationDuration: Duration(seconds: 1),
          pageTransitionType:PageTransitionType.leftToRight,
          backgroundColor: Colors.white));
  }
}
Widget _handleAuthState() {
  final user = FirebaseAuth.instance.currentUser;
  if (user != null) {
    return UserDashboardScreen();
  } else {
    return LoginPage();
  }
}

