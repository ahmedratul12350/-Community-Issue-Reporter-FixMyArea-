import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:fix_my_area/presentation.dart';
import 'package:fix_my_area/ui.dart';
import 'package:fix_my_area/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _ReadyFirebase implements FirebaseApp {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('Startup errors have a recovery screen and retry safely',
      (tester) async {
    var attempts = 0;
    await tester.pumpWidget(AppStartup(
      initializeFirebase: () async {
        attempts++;
        if (attempts == 1)
          throw FirebaseException(plugin: 'test', code: 'unavailable');
        return _ReadyFirebase();
      },
      readyApp: const MaterialApp(home: Scaffold(body: Text('Ready screen'))),
    ));
    await tester.pump();
    expect(find.text('A small detour'), findsOneWidget);
    expect(find.textContaining('internet connection'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pump();
    await tester.pump();
    expect(attempts, 2);
    expect(find.text('Ready screen'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('Errors are actionable and never expose unknown exception payloads', () {
    expect(
        friendlyFailure(
            FirebaseException(plugin: 'test', code: 'permission-denied')),
        contains('not allowed'));
    expect(
        friendlyFailure(FirebaseException(plugin: 'test', code: 'unavailable')),
        contains('internet'));
    expect(
        friendlyFailure(
            FirebaseException(plugin: 'test', code: 'invalid-credential')),
        contains('email and password'));
    expect(friendlyFailure(Exception('secret internal payload')),
        isNot(contains('secret')));
    expect(friendlyFailure(StateError('Please remove the pin and retry.')),
        'Please remove the pin and retry.');
  });

  testWidgets('Custom loader fits compact spaces and stops for reduced motion',
      (tester) async {
    Widget app(bool reduced) => MaterialApp(
            home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: const Scaffold(
              body: Center(
            child: SizedBox(width: 20, height: 10, child: CityLoader(size: 74)),
          )),
        ));
    await tester.pumpWidget(app(false));
    await tester.pump(const Duration(milliseconds: 300));
    CityLoaderPainter painter() => tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((paint) => paint.painter)
        .whereType<CityLoaderPainter>()
        .single;
    expect(painter().progress, greaterThan(0));
    await tester.pumpWidget(app(true));
    final paused = painter().progress;
    await tester.pump(const Duration(seconds: 1));
    expect(painter().progress, paused);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
      'Async buttons prevent duplicate requests and recover after completion',
      (tester) async {
    final pending = Completer<void>();
    var calls = 0;
    await tester.pumpWidget(MaterialApp(
      theme: referenceTheme(),
      home: Scaffold(
          body: AppActionButton(
              label: 'Send',
              onPressed: () {
                calls++;
                return pending.future;
              })),
    ));
    await tester.tap(find.text('Send'));
    await tester.pump();
    expect(find.byType(CityLoader), findsOneWidget);
    await tester.tap(find.text('Send'));
    await tester.pump();
    expect(calls, 1);
    pending.complete();
    await tester.pump();
    expect(find.byType(CityLoader), findsNothing);
    await tester.tap(find.text('Send'));
    await tester.pump();
    expect(calls, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Async failures show a styled notice and re-enable the button',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: referenceTheme(),
      home: Scaffold(
          body: AppActionButton(
              label: 'Save changes',
              onPressed: () async {
                throw FirebaseException(plugin: 'test', code: 'unavailable');
              })),
    ));
    await tester.tap(find.text('Save changes'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byType(NoticePanel), findsOneWidget);
    expect(find.textContaining('internet connection'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNotNull);
    await tester.tap(find.byTooltip('Dismiss message'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(NoticePanel), findsNothing);
  });

  testWidgets('Completing an action after leaving its screen is safe',
      (tester) async {
    final pending = Completer<void>();
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: AppActionButton(
      label: 'Working',
      onPressed: () => pending.future,
    ))));
    await tester.tap(find.text('Working'));
    await tester.pump();
    await tester.pumpWidget(const SizedBox());
    pending.complete();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Long custom notices fit a small phone with large text',
      (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      theme: referenceTheme(),
      builder: (context, child) => MediaQuery(
        data:
            MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(1.5)),
        child: child!,
      ),
      home: Builder(
          builder: (context) => Scaffold(
                  body: TextButton(
                onPressed: () => showAppNotice(
                    context,
                    List.filled(12, 'Check your connection and try again.')
                        .join(' '),
                    tone: NoticeTone.error),
                child: const Text('Show notice'),
              ))),
    ));
    await tester.tap(find.text('Show notice'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(NoticePanel), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('State cards retain their recovery action', (tester) async {
    var retried = false;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
      child: StateCard(
          title: 'A small detour',
          message: 'Please try again.',
          error: true,
          action: 'Retry',
          onAction: () => retried = true),
    ))));
    await tester.tap(find.text('Retry'));
    expect(retried, isTrue);
  });
}
