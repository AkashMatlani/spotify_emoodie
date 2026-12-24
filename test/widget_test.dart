import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spotify_emoodie/bloc/search_bloc.dart';
import 'package:spotify_emoodie/cubit/search_type_cubit.dart';
import 'package:spotify_emoodie/ui/search_screen.dart';

void main() {
  testWidgets('renders the Material 3 album and artist search UI',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => SearchTypeCubit()),
          BlocProvider(create: (_) => SearchBloc()),
        ],
        child: const MaterialApp(
          home: SearchScreen(userEmail: 'test@example.com'),
        ),
      ),
    );

    expect(find.text('Emoodie'), findsOneWidget);
    expect(find.text('Find your next favourite.'), findsOneWidget);
    expect(find.text('Albums'), findsOneWidget);
    expect(find.text('Artists'), findsOneWidget);
    expect(find.text('Tracks'), findsOneWidget);
    expect(find.text('What do you want to listen to?'), findsOneWidget);
  });
}
