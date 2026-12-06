import 'package:fix_my_area/ui.dart';
import 'package:fix_my_area/community_art.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';

void main() {
  testWidgets('All menu glyphs move and stop for reduced motion',
      (tester) async {
    const icons = [
      Icons.dynamic_feed,
      Icons.add_location_alt,
      Icons.assignment_turned_in,
      Icons.person,
      Icons.thumb_up,
      Icons.info,
      Icons.admin_panel_settings,
    ];
    Widget app(bool reduced) => MaterialApp(
            home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: Scaffold(
              body: Wrap(children: [
            for (final icon in icons)
              MovingMenuIcon(icon: icon, color: Colors.blue),
          ])),
        ));
    await tester.pumpWidget(app(false));
    await tester.pump(const Duration(milliseconds: 550));
    final moving = tester
        .widgetList<Transform>(find.byType(Transform))
        .map((widget) => widget.transform.storage.toList())
        .toList();
    await tester.pumpWidget(app(true));
    await tester.pump(const Duration(milliseconds: 500));
    final still = tester
        .widgetList<Transform>(find.byType(Transform))
        .map((widget) => widget.transform.storage.toList())
        .toList();
    expect(moving, isNot(equals(still)));
    await tester.pump(const Duration(seconds: 1));
    final later = tester
        .widgetList<Transform>(find.byType(Transform))
        .map((widget) => widget.transform.storage.toList())
        .toList();
    expect(still, equals(later));
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
  });

  testWidgets('Clash-style label retains one accessible text label',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: Center(child: ClashLabel('Community Issues'))),
    ));
    expect(find.text('Community Issues'), findsOneWidget);
    final text = tester.widget<Text>(find.text('Community Issues'));
    expect(text.style!.fontFamily, 'LilitaOne');
    expect(text.style!.color, Colors.white);
  });

  testWidgets('Welcome scene paints animated character poses on a small phone',
      (tester) async {
    for (final phase in [0.0, .25, .45, .5, .76, 1.0]) {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Center(
                child: SizedBox(
          width: 288,
          height: 240,
          child: CommunityArt(progress: phase),
        ))),
      ));
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'Animation phase $phase');
    }
  });

  testWidgets('Custom logo and Clash-style sans fonts are bundled offline',
      (tester) async {
    for (final file in ['LilitaOne-Regular.ttf', 'Nunito-Variable.ttf']) {
      final font = await rootBundle.load('assets/fonts/$file');
      expect(font.lengthInBytes, greaterThan(10000));
    }
    final logo = await rootBundle.load('assets/images/app_logo.png');
    expect(logo.lengthInBytes, greaterThan(1000));
    await tester.pumpWidget(MaterialApp(
      theme: referenceTheme(),
      home: const Scaffold(body: Center(child: AppBrand())),
    ));
    expect(find.text('FixMyArea'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Buttons animate on press without losing their action',
      (tester) async {
    var taps = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
          body: PressFeedback(
              child: ElevatedButton(
        onPressed: () => taps++,
        child: const Text('Continue'),
      ))),
    ));
    final gesture =
        await tester.startGesture(tester.getCenter(find.text('Continue')));
    await tester.pump(const Duration(milliseconds: 80));
    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, .96);
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 180));
    expect(taps, 1);
    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1);
  });

  testWidgets('Artwork animates and respects reduced motion', (tester) async {
    Widget app(bool reduced) => MaterialApp(
            home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: const Scaffold(
              body: SizedBox(
            width: 300,
            height: 250,
            child: AnimatedCommunityArt(),
          )),
        ));
    await tester.pumpWidget(app(false));
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.widget<CommunityArt>(find.byType(CommunityArt)).progress,
        greaterThan(0));
    await tester.pumpWidget(app(true));
    final progress =
        tester.widget<CommunityArt>(find.byType(CommunityArt)).progress;
    await tester.pump(const Duration(seconds: 1));
    expect(tester.widget<CommunityArt>(find.byType(CommunityArt)).progress,
        progress);
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
  });

  testWidgets('Neighborhood splash animates then reveals the app',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: referenceTheme(),
      home: const CommunitySplash(child: Scaffold(body: Text('App ready'))),
    ));
    expect(find.text('Small reports. Better neighborhoods.'), findsOneWidget);
    expect(find.byType(CommunityArt), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 900));
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(milliseconds: 2200));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('App ready'), findsOneWidget);
    expect(find.byType(CommunityArt), findsNothing);
  });

  testWidgets('Splash can be disposed before its timer completes',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: CommunitySplash(child: Text('Ready')),
    ));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 4));
    expect(tester.takeException(), isNull);
  });

  test('Theme uses the reference project colors and control sizing', () {
    final theme = referenceTheme();
    expect(theme.textTheme.bodyMedium?.fontFamily, 'Nunito');
    expect(theme.scaffoldBackgroundColor, Colors.blue.shade50);
    expect(theme.appBarTheme.backgroundColor, Colors.blue.shade200);
    expect(theme.colorScheme,
        ColorScheme.fromSeed(seedColor: Colors.blue.shade50));
    expect(theme.inputDecorationTheme.contentPadding, isNull);
  });

  testWidgets('Feature content stays full width on desktop like reference',
      (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      theme: referenceTheme(),
      home: FeaturePage(
        title: 'Reports',
        onLogout: () {},
        child: Container(key: const Key('content')),
      ),
    ));
    expect(tester.getSize(find.byKey(const Key('content'))).width, 1440);
  });

  testWidgets('Reference menu card is accessible and opens its feature',
      (tester) async {
    var tapped = false;
    await tester.pumpWidget(MaterialApp(
      theme: referenceTheme(),
      home: Scaffold(
        body: SizedBox(
          width: 150,
          height: 150,
          child: MenuCard(
            icon: Icons.dynamic_feed,
            title: 'Community Issues',
            color: Colors.deepPurple,
            onTap: () => tapped = true,
          ),
        ),
      ),
    ));
    await tester.tap(find.text('Community Issues'));
    expect(tapped, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Feature pages retain the reference header and logout',
      (tester) async {
    var loggedOut = false;
    await tester.pumpWidget(MaterialApp(
      theme: referenceTheme(),
      home: FeaturePage(
        title: 'My Reports',
        onLogout: () => loggedOut = true,
        child: const Text('Reports'),
      ),
    ));
    expect(find.text('My Reports'), findsOneWidget);
    expect(find.text('Reports'), findsOneWidget);
    await tester.tap(find.byTooltip('Logout'));
    expect(loggedOut, isTrue);
  });

  testWidgets('About screen fits a narrow mobile viewport', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      theme: referenceTheme(),
      home: const Scaffold(body: AboutContent()),
    ));
    expect(find.text('FixMyArea'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -1000));
    await tester.pumpAndSettle();
    expect(find.textContaining('UI adapted from'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
