import 'package:fix_my_area/ui.dart';
import 'package:fix_my_area/community_art.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
    expect(tester.takeException(), isNull);
  });
}
