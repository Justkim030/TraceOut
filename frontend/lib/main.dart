import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stay_nest/bloc/auth_bloc.dart';
import 'package:stay_nest/bloc/catalog_bloc.dart';
import 'package:stay_nest/bloc/house_bloc.dart';

import 'package:stay_nest/screens/login_screen.dart';
import 'package:stay_nest/screens/splash_screen.dart';
import 'package:stay_nest/screens/forgot_password_screen.dart';
import 'package:stay_nest/screens/dashboard_screen.dart';
import 'package:stay_nest/screens/search_screen.dart';
import 'package:stay_nest/services/auth_service.dart';
import 'package:stay_nest/services/house_repository.dart';
import 'package:stay_nest/services/house_service.dart';

import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => AuthBloc(AuthService())),
        BlocProvider(create: (_) => HouseBloc(houseRepository: HouseRepository())),
        BlocProvider(create: (_) => CatalogBloc(HouseService())),
      ],
      child: MaterialApp(
        title: 'Apartment Rental App',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme(),
        initialRoute: '/splash',
        routes: {
          '/splash': (context) => const SplashScreen(),
          '/': (context) => const DashboardScreen(),
          '/login': (context) => const LoginScreen(),
          '/forgot-password': (context) => const ForgotPasswordScreen(),
          '/search': (context) => const SearchScreen(),
        },
      ),
    );
  }
}