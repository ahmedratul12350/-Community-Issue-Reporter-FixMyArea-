import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase;
import 'package:fix_my_area/main.dart';
import 'package:fix_my_area/models.dart';
import 'package:fix_my_area/providers.dart';
import 'package:fix_my_area/ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _User implements firebase.User {
  @override
  String get uid => 'screen-resident';
  @override
  String get email => 'resident@example.test';
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Auth extends ChangeNotifier implements AuthProvider {
  @override
  firebase.User get user => _User();
  @override
  String get userId => user.uid;
  @override
  String get name => 'Mobile Resident';
  @override
  String get area => 'Central';
  @override
  bool get busy => false;
  @override
  bool get isAdmin => true;
  @override
  Future<void> loadProfile() async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('Saved votes show despite feed filters, including for admins',
      (tester) async {
    final db = FakeFirebaseFirestore();
    final auth = _Auth();
    final issues = IssueProvider(db, auth);
    final votes = VoteProvider(db, auth);
    addTearDown(auth.dispose);
    addTearDown(issues.dispose);
    addTearDown(votes.dispose);
    await db.doc('issues/supported').set({
      'title': 'Repair the crossing',
      'duplicateOf': '',
      'status': 'reported',
      'upvoteCount': 1,
    });
    await db
        .doc('issues/supported/votes/${auth.userId}')
        .set({'userId': auth.userId});
    await db
        .doc('issues/other')
        .set({'title': 'Another report', 'duplicateOf': ''});
    await db
        .doc('issues/other/votes/another-resident')
        .set({'userId': 'another-resident'});
    await db.doc('issues/duplicate').set({'duplicateOf': 'supported'});
    await db
        .doc('issues/duplicate/votes/${auth.userId}')
        .set({'userId': auth.userId});
    await issues.refresh();
    issues.setFilters(status: 'resolved');
    expect(issues.issues, isEmpty);
    expect(issues.visibleIssues, hasLength(2));

    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: auth),
        ChangeNotifierProvider<IssueProvider>.value(value: issues),
        ChangeNotifierProvider<VoteProvider>.value(value: votes),
      ],
      child: MaterialApp(theme: referenceTheme(), home: const HomeScreen()),
    ));
    await tester.pump(const Duration(milliseconds: 800));
    expect(votes.votedCount, 1);
    expect(votes.hasVoted('supported'), isTrue);
    expect(votes.hasVoted('other'), isFalse);
    expect(votes.hasVoted('duplicate'), isFalse);
    expect(find.text('Admin Dashboard'), findsOneWidget);
    final menu = find.text('Supported Issues');
    await tester.ensureVisible(menu);
    await tester.pump();
    await tester.tap(menu);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Repair the crossing'), findsOneWidget);
    expect(find.text('Another report'), findsNothing);
    await votes.toggle('supported');
    await tester.pump();
    expect(find.text('Repair the crossing'), findsNothing);
    expect(find.text('Your support starts here'), findsOneWidget);
    await votes.loadVotes();
    expect(votes.votedCount, 0);
  });

  for (final size in [const Size(320, 568), const Size(844, 390)]) {
    testWidgets('Feed, reports, discussion and admin fit $size with large text',
        (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final db = FakeFirebaseFirestore();
      final auth = _Auth();
      await db
          .doc('users/${auth.userId}')
          .set({'name': auth.name, 'area': auth.area});
      await db.doc('issues/mobile').set({
        'title': 'Crossing needs a safer streetlight',
        'description': 'Please fix the light near the community crossing.',
        'category': 'Lighting',
        'status': 'reported',
        'priority': 'medium',
        'duplicateOf': '',
        'areaName': 'Central',
        'areaId': 'central',
        'reporterName': auth.name,
        'isAnonymous': false,
        'upvoteCount': 3,
        'commentCount': 0,
      });
      final issue = Issue.fromSnapshot(await db.doc('issues/mobile').get());
      final issues = IssueProvider(db, auth);
      issues.ownedIssueIds.add(issue.id);
      final votes = VoteProvider(db, auth);
      final admin = AdminProvider(db, auth);
      final comments = CommentProvider(db, auth);
      addTearDown(auth.dispose);
      addTearDown(issues.dispose);
      addTearDown(votes.dispose);
      addTearDown(admin.dispose);
      addTearDown(comments.dispose);
      Widget screen(Widget child) => MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(value: auth),
              ChangeNotifierProvider<IssueProvider>.value(value: issues),
              ChangeNotifierProvider<VoteProvider>.value(value: votes),
              ChangeNotifierProvider<AdminProvider>.value(value: admin),
              ChangeNotifierProvider<CommentProvider>.value(value: comments),
            ],
            child: MaterialApp(
              theme: referenceTheme(),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(1.5)),
                child: child!,
              ),
              home: child,
            ),
          );
      for (final child in [
        const Scaffold(body: FeedScreen()),
        const Scaffold(body: MyReportsScreen()),
        const Scaffold(body: SupportedIssuesScreen()),
        const Scaffold(body: AdminScreen()),
        IssueDetailScreen(issue: issue),
      ]) {
        await tester.pumpWidget(screen(child));
        await tester.pump(const Duration(milliseconds: 700));
        expect(tester.takeException(), isNull,
            reason: '${child.runtimeType} / $size');
        if (child is IssueDetailScreen) {
          await tester.scrollUntilVisible(
              find.text('Community conversation'), 250,
              scrollable: find.byType(Scrollable).first);
          await tester.pump(const Duration(milliseconds: 300));
          expect(find.text('Be the first to share a helpful update.'),
              findsOneWidget);
          expect(tester.takeException(), isNull);
          await tester.scrollUntilVisible(find.text('Edit report'), -250,
              scrollable: find.byType(Scrollable).first);
          await tester.pump();
          await tester.tap(find.text('Edit report'));
          await tester.pump(const Duration(milliseconds: 400));
          expect(find.byType(AlertDialog), findsOneWidget);
          expect(tester.takeException(), isNull);
          await tester.tap(find.text('Cancel'));
          await tester.pump(const Duration(milliseconds: 400));
          await tester.scrollUntilVisible(find.text('Change status'), 250,
              scrollable: find.byType(Scrollable).first);
          await tester.pump();
          await tester.tap(find.text('Change status'));
          await tester.pump(const Duration(milliseconds: 400));
          expect(find.byType(AlertDialog), findsOneWidget);
          expect(tester.takeException(), isNull);
          await tester.tap(find.text('Cancel'));
          await tester.pump(const Duration(milliseconds: 400));
        }
      }
      await tester.pumpWidget(const SizedBox());
    });
  }
}
