import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spotify_emoodie/bloc/search_bloc.dart';
import 'package:spotify_emoodie/cubit/search_type_cubit.dart';
import 'package:spotify_emoodie/main.dart';

void main() {
  testWidgets('renders the existing album and artist search UI',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => SearchTypeCubit()),
          BlocProvider(create: (_) => SearchBloc()),
        ],
        child: const MyApp(),
      ),
    );

    expect(find.text('Search'), findsOneWidget);
    expect(find.text('Albums'), findsOneWidget);
    expect(find.text('Artists'), findsOneWidget);
    expect(find.text('Artists or Albums..'), findsOneWidget);
  });
}
