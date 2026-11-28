import 'package:fix_my_area/main.dart';
import 'package:fix_my_area/models.dart';
import 'package:fix_my_area/providers.dart';
import 'package:fix_my_area/ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase;

// UI-only fixtures: these tests never read or write the live Firebase project.
class _Auth extends ChangeNotifier implements AuthProvider {
  @override
  firebase.User? get user => null;
  @override
  bool get busy => false;
  @override
  bool get isAdmin => false;
  @override
  String get name => 'Mobile Resident';
  @override
  String get area => 'Central';
  @override
  Future<void> loadProfile() async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Issues extends ChangeNotifier implements IssueProvider {
  @override
  List<Issue> get issues => [];
  @override
  Set<String> get ownedIssueIds => {};
  @override
  List<Issue> similarIssues(String category, String area) => [];
  @override
  Future<void> loadOwnedIssueIds() async {}
  @override
  Future<bool> hasUnreadStatus(Issue issue) async => true;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Votes extends ChangeNotifier implements VoteProvider {
  @override
  int get votedCount => 0;
  @override
  bool hasVoted(String id) => false;
  @override
  Future<void> loadVotes() async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget _app(Widget child, double textScale) => MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>(create: (_) => _Auth()),
        ChangeNotifierProvider<IssueProvider>(create: (_) => _Issues()),
        ChangeNotifierProvider<VoteProvider>(create: (_) => _Votes()),
      ],
      child: MaterialApp(
        theme: referenceTheme(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
          ),
          child: child!,
        ),
        home: child,
      ),
    );

void main() {
  testWidgets('Long reports and unread badges fit a small phone',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final issue = Issue(
      id: 'mobile-test',
      title: 'Broken streetlight near the neighborhood crossing',
      description: 'A test report',
      category: 'Lighting',
      areaId: 'central',
      areaName: 'Central',
      landmark: 'Community center',
      reporterName: 'Resident',
      isAnonymous: false,
      status: 'acknowledged',
      priority: 'medium',
      upvoteCount: 1234,
      commentCount: 1234,
      duplicateOf: '',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      statusChangedAt: DateTime.now(),
      resolvedAt: null,
    );
    await tester.pumpWidget(_app(
        Scaffold(
          body: ListView(padding: const EdgeInsets.all(16), children: [
            IssueCard(issue: issue, showStatusUnread: true),
          ]),
        ),
        1.5));
    await tester.pump();
    expect(find.text('Status changed'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final size in [
    const Size(320, 568),
    const Size(360, 800),
    const Size(390, 844),
    const Size(430, 932),
    const Size(844, 390),
  ]) {
    testWidgets('Mobile screens fit ${size.width} x ${size.height}',
        (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      for (final scale in [1.0, 1.5]) {
        await tester.pumpWidget(_app(const AuthScreen(), scale));
        await tester.pump();
        expect(tester.takeException(), isNull,
            reason: 'Login at $size / $scale');
        await tester.ensureVisible(find.text('Sign Up'));
        await tester.tap(find.text('Sign Up'));
        await tester.pump();
        expect(find.text('Create Account'), findsOneWidget);
        expect(tester.takeException(), isNull,
            reason: 'Signup at $size / $scale');

        await tester.pumpWidget(_app(const HomeScreen(), scale));
        await tester.pump();
        expect(tester.takeException(), isNull,
            reason: 'Home at $size / $scale');
        await tester.scrollUntilVisible(find.text('About'), 200,
            scrollable: find.byType(Scrollable).first);
        await tester.pump();
        expect(tester.takeException(), isNull,
            reason: 'Home grid at $size / $scale');

        await tester
            .pumpWidget(_app(const Scaffold(body: ReportScreen()), scale));
        await tester.pump();
        expect(tester.takeException(), isNull,
            reason: 'Report form at $size / $scale');
        await tester
            .pumpWidget(_app(const Scaffold(body: ProfileScreen()), scale));
        await tester.pump();
        expect(tester.takeException(), isNull,
            reason: 'Profile at $size / $scale');
      }
    });
  }
}
