import 'package:flutter/material.dart';
import 'models/user.dart'; // For JWT storage
import 'screens/login_screen.dart'; // Your Login screen
import 'screens/home_screen.dart'; // Your Home screen

void main() {
  runApp(AutoCareApp());
}

class AutoCareApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Auto Care',
      theme: ThemeData(primarySwatch: Colors.blue),
      debugShowCheckedModeBanner: false,
      home: FutureBuilder<String?>(
        future: User.getAccessToken(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            // Show loading while checking token
            return Scaffold(body: Center(child: CircularProgressIndicator()));
          } else if (snapshot.hasData && snapshot.data != null) {
            // Token exists, go to HomeScreen
            return HomeScreen();
          } else {
            // No token, show LoginScreen
            return LoginScreen();
          }
        },
      ),
    );
  }
}
