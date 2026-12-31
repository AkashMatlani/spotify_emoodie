import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:spotify_emoodie/bloc/search_bloc.dart';
import 'package:spotify_emoodie/cubit/search_type_cubit.dart';
import 'package:spotify_emoodie/cubit/player_cubit.dart';
import 'package:spotify_emoodie/cubit/app_navigation_cubit.dart';
import 'package:spotify_emoodie/ui/emoodie_auth_gate.dart';

void main() {
  runApp(
    MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => SearchTypeCubit()),
        BlocProvider(create: (_) => PlayerCubit()),
        BlocProvider(create: (_) => AppNavigationCubit()),
        BlocProvider(create: (_) => SearchBloc()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    const spotifyGreen = Color(0xFF1ED760);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Emoodie',
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: spotifyGreen,
          brightness: Brightness.dark,
          surface: const Color(0xFF101411),
        ),
        scaffoldBackgroundColor: const Color(0xFF101411),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF101411),
          foregroundColor: Color(0xFFF5F7F5),
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
        ),
        cardTheme: CardThemeData(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          margin: EdgeInsets.zero,
        ),
        segmentedButtonTheme: SegmentedButtonThemeData(
          style: ButtonStyle(
            padding: const WidgetStatePropertyAll(
              EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            ),
            shape: WidgetStatePropertyAll(
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
        inputDecorationTheme: const InputDecorationTheme(
          hintStyle: TextStyle(color: Color(0xFF9AA39B)),
        ),
        progressIndicatorTheme: const ProgressIndicatorThemeData(
          circularTrackColor: Color(0xFF29332C),
        ),
      ),
      home: const EmoodieAuthGate(),
    );
  }
}
