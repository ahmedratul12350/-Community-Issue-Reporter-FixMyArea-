import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase;
import 'package:fix_my_area/issue_map.dart';
import 'package:fix_my_area/models.dart';
import 'package:fix_my_area/providers.dart';
import 'package:fix_my_area/ui.dart';
import 'package:fix_my_area/presentation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';

class _LocalTiles extends TileProvider {
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      const AssetImage('assets/images/app_logo.png');
}

class _User implements firebase.User {
  @override
  String get uid => 'map-test-resident';
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Auth extends ChangeNotifier implements AuthProvider {
  @override
  firebase.User get user => _User();
  @override
  String get userId => user.uid;
  @override
  String get name => 'Map Resident';
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('Map controls fit with enlarged text and a visible keyboard',
      (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = const FakeViewPadding(bottom: 230);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpWidget(MaterialApp(
      theme: referenceTheme(),
      builder: (context, child) => MediaQuery(
        data:
            MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(1.5)),
        child: child!,
      ),
      home: IssueLocationPicker(tileProvider: _LocalTiles()),
    ));
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  test('Old reports without coordinates still deserialize', () {
    final report = Issue.fromMap('old-report', {'title': 'Legacy issue'});
    expect(report.location, isNull);
    expect(report.title, 'Legacy issue');
  });

  test('Report coordinates survive Firestore create, load and edit', () async {
    final db = FakeFirebaseFirestore();
    final auth = _Auth();
    final provider = IssueProvider(db, auth);
    addTearDown(provider.dispose);
    addTearDown(auth.dispose);
    const point = GeoPoint(23.8103, 90.4125);
    final id = await provider.createIssue(
      title: 'Broken crossing',
      description: 'Needs repair',
      category: 'Road',
      area: const Area('central', 'Central'),
      landmark: 'Community center',
      anonymous: true,
      location: point,
    );
    final document = await db.collection('issues').doc(id).get();
    final issue = Issue.fromSnapshot(document);
    expect(issue.location, point);
    expect(document.data()!['reporterName'], '');
    expect(document.data()!.containsKey('reporterId'), isFalse);
    expect(
        (await db.doc('issues/$id/private/owner').get()).data()!['reporterId'],
        auth.userId);
    await provider.editIssue(issue, {'location': const GeoPoint(0, 0)});
    expect((await db.doc('issues/$id').get()).data()!['location'],
        const GeoPoint(0, 0));
    await provider.editIssue(issue, {'location': null});
    expect(
        Issue.fromSnapshot(await db.doc('issues/$id').get()).location, isNull);
  });

  test('A report can still be submitted without a map pin', () async {
    final db = FakeFirebaseFirestore();
    final auth = _Auth();
    final provider = IssueProvider(db, auth);
    addTearDown(provider.dispose);
    addTearDown(auth.dispose);
    final id = await provider.createIssue(
      title: 'Lighting issue',
      description: 'Streetlight out',
      category: 'Lighting',
      area: const Area('central', 'Central'),
      landmark: '',
      anonymous: false,
    );
    expect((await db.doc('issues/$id').get()).data()!.containsKey('location'),
        isFalse);
  });

  for (final size in [const Size(320, 568), const Size(844, 390)]) {
    testWidgets('Map picker validates and returns coordinates at $size',
        (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      GeoPoint? selected;
      await tester.pumpWidget(MaterialApp(
        theme: referenceTheme(),
        home: Builder(
            builder: (context) => Scaffold(
                    body: TextButton(
                  onPressed: () async {
                    selected = await Navigator.push<GeoPoint>(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              IssueLocationPicker(tileProvider: _LocalTiles()),
                        ));
                  },
                  child: const Text('Open map'),
                ))),
      ));
      await tester.tap(find.text('Open map'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
          isNull);
      await tester.enterText(find.byType(TextField).at(0), 'NaN');
      await tester.enterText(find.byType(TextField).at(1), '181');
      await tester.ensureVisible(find.text('Apply coordinates'));
      await tester.tap(find.text('Apply coordinates'));
      await tester.pump();
      expect(find.textContaining('Latitude must be'), findsOneWidget);
      await tester.enterText(find.byType(TextField).at(0), '23.8103');
      await tester.enterText(find.byType(TextField).at(1), '90.4125');
      await tester.ensureVisible(find.text('Apply coordinates'));
      await tester.tap(find.text('Apply coordinates'));
      await tester.pump();
      expect(find.byType(MarkerLayer), findsOneWidget);
      expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();
      expect(find.byType(CityLoader), findsNothing,
          reason: 'Map loading overlay clears once local tiles are ready');
      await tester.tap(find.text('Use this location'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(selected, const GeoPoint(23.8103, 90.4125));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Issue map loads only when requested', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
          body: IssueLocationView(
        location: const GeoPoint(0, 0),
        tileProvider: _LocalTiles(),
      )),
    ));
    expect(find.byType(FlutterMap), findsNothing);
    await tester.tap(find.text('Show issue map'));
    await tester.pump();
    expect(find.byType(FlutterMap), findsOneWidget);
    await tester.tap(find.text('Hide issue map'));
    await tester.pump();
    expect(find.byType(FlutterMap), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
