import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spotify_emoodie/bloc/search_bloc.dart';
import 'package:spotify_emoodie/cubit/search_type_cubit.dart';
import 'package:spotify_emoodie/ui/search_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const launcher = MethodChannel('plugins.flutter.io/url_launcher');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  Future<void> openDiscover(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(1400, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => SearchTypeCubit()),
          BlocProvider(create: (_) => SearchBloc()),
        ],
        child: const MaterialApp(home: SearchScreen()),
      ),
    );
    await tester.tap(find.text('DISCOVER MUSIC').first);
    await tester.pumpAndSettle();
  }

  tearDown(() => messenger.setMockMethodCallHandler(launcher, null));

  for (final card in [
    (
      'Happy Mood Booster',
      'https://open.spotify.com/playlist/37i9dQZF1DX3rxVfibe1L0'
    ),
    (
      'Blinding Lights',
      'https://open.spotify.com/track/0VjIjW4GlUZAMYd2vXMi3b'
    ),
  ]) {
    for (final throws in [false, true]) {
      testWidgets(
          '${card.$1}: ${throws ? 'exception' : 'false'} offers a working retry',
          (tester) async {
        final urls = <String>[];
        messenger.setMockMethodCallHandler(launcher, (call) async {
          expect(call.method, 'launch');
          urls.add(call.arguments['url'] as String);
          if (urls.length == 1) {
            if (throws) throw PlatformException(code: 'launch_failed');
            return false;
          }
          return true;
        });

        await openDiscover(tester);
        await tester.tap(find.text(card.$1));
        await tester.pumpAndSettle();
        final message = throws
            ? 'Spotify could not be opened. Please try again.'
            : 'Could not open Spotify. Please check your browser or app settings.';
        expect(find.text(message), findsOneWidget);
        expect(find.text('Retry'), findsOneWidget);

        await tester.tap(find.text('Retry'));
        await tester.pumpAndSettle();
        expect(urls, [card.$2, card.$2]);
        expect(find.byType(SnackBar), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('a successful launch shows no error', (tester) async {
    messenger.setMockMethodCallHandler(launcher, (_) async => true);
    await openDiscover(tester);
    await tester.tap(find.text('Happy Mood Booster'));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('discover cards fit a narrow screen with larger text',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1400, 1200);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(
        tester.binding.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => SearchTypeCubit()),
          BlocProvider(create: (_) => SearchBloc()),
        ],
        child: const MaterialApp(home: SearchScreen()),
      ),
    );
    await tester.tap(find.text('DISCOVER MUSIC').first);
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(390, 844);
    tester.binding.platformDispatcher.textScaleFactorTestValue = 1.5;
    await tester.pumpAndSettle();
    expect(find.text('Happy Mood Booster'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Blinding Lights'), 300);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'a failed launch after leaving discover does not use a disposed context',
      (tester) async {
    final result = Completer<bool>();
    messenger.setMockMethodCallHandler(launcher, (_) => result.future);
    await openDiscover(tester);
    await tester.tap(find.text('Happy Mood Booster'));
    await tester.tap(find.text('BACK TO SEARCH'));
    await tester.pumpAndSettle();
    result.complete(false);
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
