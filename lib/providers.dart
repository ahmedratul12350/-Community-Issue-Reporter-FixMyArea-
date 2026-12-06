import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'models.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._auth, this._db) {
    _subscription = _auth.authStateChanges().listen((user) async {
      _user = user;
      _isAdmin = false;
      final userId = user?.uid;
      final isAdmin = userId == null
          ? false
          : (await _db.collection('admins').doc(userId).get()).exists;
      if (_user?.uid != userId) return;
      _isAdmin = isAdmin;
      notifyListeners();
    });
  }

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;
  late final StreamSubscription<User?> _subscription;
  User? _user;
  bool _isAdmin = false;
  bool _busy = false;
  String _name = 'Resident';
  String _area = '';

  User? get user => _user;
  bool get isAdmin => _isAdmin;
  bool get busy => _busy;
  String get name => _name;
  String get area => _area;
  String get userId => _user?.uid ?? '';

  Future<void> loadProfile() async {
    if (_user == null) return;
    final snapshot = await _db.collection('users').doc(_user!.uid).get();
    final data = snapshot.data();
    _name = data?['name'] as String? ?? 'Resident';
    _area = data?['area'] as String? ?? '';
    notifyListeners();
  }

  Future<void> signIn(String email, String password) async {
    _busy = true;
    notifyListeners();
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
      await loadProfile();
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> register(
    String name,
    String email,
    String password,
    String area,
  ) async {
    _busy = true;
    notifyListeners();
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      await _db.collection('users').doc(credential.user!.uid).set({
        'name': name.trim(),
        'email': credential.user!.email ?? email.trim(),
        'area': area,
        'createdAt': FieldValue.serverTimestamp(),
      });
      _name = name.trim();
      _area = area;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> signOut() => _auth.signOut();

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

enum IssueSort { newest, updated, upvoted }

class IssueProvider extends ChangeNotifier {
  IssueProvider(this._db, this.auth) {
    _subscription = _db
        .collection('issues')
        .where('duplicateOf', isEqualTo: '')
        .snapshots()
        .listen(
      (snapshot) {
        _issues = snapshot.docs
            .map(Issue.fromSnapshot)
            .where((issue) => issue.duplicateOf.isEmpty)
            .toList();
        loading = false;
        _error = null;
        notifyListeners();
      },
      onError: (Object error) {
        loading = false;
        _error = error.toString();
        notifyListeners();
      },
    );
  }

  final FirebaseFirestore _db;
  final AuthProvider auth;
  late final StreamSubscription<QuerySnapshot<Map<String, dynamic>>>
      _subscription;
  List<Issue> _issues = [];
  IssueSort sort = IssueSort.newest;
  String? _error;
  bool loading = true;
  final Set<String> _ownedIssueIds = {};
  final Map<String, bool> _ownershipChanges = {};
  String? _ownerUser;
  int _ownershipLoadId = 0;
  bool _ownershipLoading = false, _disposed = false;
  Object? _ownershipError;
  String statusFilter = 'All', categoryFilter = 'All', areaFilter = 'All';

  List<Issue> get visibleIssues => List.unmodifiable(_issues);

  Set<String> get ownedIssueIds =>
      _ownerUser == auth.userId ? Set.unmodifiable(_ownedIssueIds) : const {};
  bool get ownershipLoading => _ownerUser == auth.userId && _ownershipLoading;
  Object? get ownershipError =>
      _ownerUser == auth.userId ? _ownershipError : null;

  void _selectOwnerUser(String userId) {
    if (_ownerUser == userId) return;
    _ownerUser = userId;
    _ownedIssueIds.clear();
    _ownershipChanges.clear();
    _ownershipLoading = false;
    _ownershipError = null;
    _ownershipLoadId++;
  }

  void _recordOwnership(String userId, String issueId, bool owned) {
    if (_disposed || auth.userId != userId) return;
    _selectOwnerUser(userId);
    if (owned) {
      _ownedIssueIds.add(issueId);
    } else {
      _ownedIssueIds.remove(issueId);
      _issues.removeWhere((issue) => issue.id == issueId);
    }
    if (_ownershipLoading) _ownershipChanges[issueId] = owned;
    notifyListeners();
  }

  List<Issue> get issues {
    final result = _issues.where((issue) {
      return (statusFilter == 'All' || issue.status == statusFilter) &&
          (categoryFilter == 'All' || issue.category == categoryFilter) &&
          (areaFilter == 'All' || issue.areaName == areaFilter);
    }).toList();
    switch (sort) {
      case IssueSort.newest:
        result.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        break;
      case IssueSort.updated:
        result.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
        break;
      case IssueSort.upvoted:
        result.sort((a, b) => b.upvoteCount.compareTo(a.upvoteCount));
        break;
    }
    return result;
  }

  String? get error => _error;
  Future<void> refresh() async {
    loading = true;
    _error = null;
    notifyListeners();
    try {
      final snapshot = await _db
          .collection('issues')
          .where('duplicateOf', isEqualTo: '')
          .get();
      _issues = snapshot.docs.map(Issue.fromSnapshot).toList();
    } catch (error) {
      _error = error.toString();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  void setSort(IssueSort value) {
    sort = value;
    notifyListeners();
  }

  Future<void> loadOwnedIssueIds() async {
    final userId = auth.userId;
    if (userId.isEmpty || _disposed) return;
    _selectOwnerUser(userId);
    final loadId = ++_ownershipLoadId;
    _ownershipChanges.clear();
    _ownershipError = null;
    _ownershipLoading = true;
    notifyListeners();
    bool current() =>
        !_disposed && auth.userId == userId && _ownershipLoadId == loadId;
    try {
      // The rules allow the owner to read this specific private document.
      // The same rules do not allow a collection-group ownership query.
      final reports = await _db
          .collection('issues')
          .where('duplicateOf', isEqualTo: '')
          .get();
      final owned = <String>{};
      const batchSize = 12;
      for (var start = 0; start < reports.docs.length; start += batchSize) {
        if (!current()) return;
        await Future.wait(reports.docs.skip(start).take(batchSize).map(
          (report) async {
            try {
              final owner = await report.reference
                  .collection('private')
                  .doc('owner')
                  .get();
              if (owner.data()?['reporterId'] == userId) owned.add(report.id);
            } on FirebaseException catch (error) {
              // Owners of other reports are private; a denied read is expected.
              if (error.code != 'permission-denied') rethrow;
            }
          },
        ));
      }
      if (!current()) return;
      for (final change in _ownershipChanges.entries) {
        if (change.value) {
          owned.add(change.key);
        } else {
          owned.remove(change.key);
        }
      }
      _ownedIssueIds
        ..clear()
        ..addAll(owned);
    } catch (error) {
      if (current()) _ownershipError = error;
    } finally {
      if (current()) {
        _ownershipLoading = false;
        _ownershipChanges.clear();
        notifyListeners();
      }
    }
  }

  List<Issue> similarIssues(String category, String area) => _issues
      .where(
        (issue) =>
            issue.category == category &&
            issue.areaId == area &&
            !['resolved', 'rejected'].contains(issue.status),
      )
      .toList();

  void setFilters({String? status, String? category, String? area}) {
    if (status != null) statusFilter = status;
    if (category != null) categoryFilter = category;
    if (area != null) areaFilter = area;
    notifyListeners();
  }

  void resetFilters() {
    statusFilter = categoryFilter = areaFilter = 'All';
    notifyListeners();
  }

  Future<String> createIssue({
    required String title,
    required String description,
    required String category,
    required Area area,
    required String landmark,
    required bool anonymous,
    GeoPoint? location,
  }) async {
    final user = auth.user!;
    final ref = _db.collection('issues').doc();
    final batch = _db.batch();
    final timelineRef = ref.collection('timeline').doc();
    batch.set(ref, {
      'title': title.trim(),
      'description': description.trim(),
      'category': category,
      'areaId': area.id,
      'areaName': area.name,
      'landmark': landmark.trim(),
      if (location != null) 'location': location,
      'reporterName': anonymous ? '' : auth.name,
      'isAnonymous': anonymous,
      'status': 'reported',
      'priority': 'medium',
      'upvoteCount': 0,
      'commentCount': 0,
      'duplicateOf': '',
      'lastCommentId': '',
      'lastTimelineId': timelineRef.id,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'statusChangedAt': FieldValue.serverTimestamp(),
      'resolvedAt': null,
    });
    batch.set(ref.collection('private').doc('owner'), {'reporterId': user.uid});
    batch.set(
      _db
          .collection('users')
          .doc(user.uid)
          .collection('issueViews')
          .doc(ref.id),
      {'statusChangedAt': FieldValue.serverTimestamp()},
    );
    batch.set(timelineRef, {
      'status': 'reported',
      'note': 'Issue reported',
      'actorId': anonymous ? '' : user.uid,
      'actorName': anonymous ? 'Anonymous' : auth.name,
      'createdAt': FieldValue.serverTimestamp(),
    });
    try {
      await batch.commit();
    } on FirebaseException catch (error) {
      if (location != null && error.code == 'permission-denied') {
        throw StateError(
          'Firebase rejected this report with a map pin. The project owner may '
          'need to deploy the updated location rules. Remove the pin to retry '
          'without a location. No report was created.',
        );
      }
      rethrow;
    }
    _recordOwnership(user.uid, ref.id, true);
    return ref.id;
  }

  Future<void> editIssue(Issue issue, Map<String, Object?> changes) async {
    final ref = _db.collection('issues').doc(issue.id);
    await _db.runTransaction((transaction) async {
      final current = await transaction.get(ref);
      if (current.data()?['status'] != 'reported') {
        throw StateError('This issue can only be edited while Reported.');
      }
      transaction.update(ref, {
        ...changes,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> deleteIssue(Issue issue) async {
    final userId = auth.userId;
    if (userId.isEmpty) throw StateError('Sign in to delete your report.');
    final ref = _db.collection('issues').doc(issue.id);
    final ownerRef = ref.collection('private').doc('owner');
    await _db.runTransaction((transaction) async {
      final current = await transaction.get(ref);
      if (!current.exists) throw StateError('This report no longer exists.');
      if (current.data()?['status'] != 'reported') {
        throw StateError('This issue can only be deleted while Reported.');
      }
      final owner = await transaction.get(ownerRef);
      if (owner.data()?['reporterId'] != userId || auth.userId != userId) {
        throw StateError(
            'Only the person who submitted this report can delete it.');
      }
      transaction.delete(ownerRef);
      transaction.delete(ref);
    });
    _recordOwnership(userId, issue.id, false);
  }

  Future<void> markStatusViewed(Issue issue) async {
    final userId = auth.userId;
    if (userId.isEmpty) return;
    await _db
        .collection('users')
        .doc(userId)
        .collection('issueViews')
        .doc(issue.id)
        .set({'statusChangedAt': Timestamp.fromDate(issue.statusChangedAt)});
  }

  Future<bool> hasUnreadStatus(Issue issue) async {
    final userId = auth.userId;
    if (userId.isEmpty) return false;
    final snapshot = await _db
        .collection('users')
        .doc(userId)
        .collection('issueViews')
        .doc(issue.id)
        .get();
    final viewed = snapshot.data()?['statusChangedAt'] as Timestamp?;
    return viewed == null || issue.statusChangedAt.isAfter(viewed.toDate());
  }

  @override
  void dispose() {
    _disposed = true;
    _subscription.cancel();
    super.dispose();
  }
}

class VoteProvider extends ChangeNotifier {
  VoteProvider(this._db, this.auth);
  final FirebaseFirestore _db;
  final AuthProvider auth;
  final Set<String> _voted = {};
  final Map<String, bool> _votesChangedDuringLoad = {};
  String? _voteUser;
  bool _loading = false, _disposed = false;
  Object? _loadError;
  int _loadId = 0;

  int get votedCount => _voteUser == auth.userId ? _voted.length : 0;
  bool get loading => _voteUser == auth.userId && _loading;
  Object? get loadError => _voteUser == auth.userId ? _loadError : null;
  bool hasVoted(String issueId) =>
      _voteUser == auth.userId && _voted.contains(issueId);

  void _selectUser(String userId) {
    if (_voteUser == userId) return;
    _voteUser = userId;
    _voted.clear();
    _votesChangedDuringLoad.clear();
    _loading = false;
    _loadError = null;
    _loadId++;
  }

  Future<void> loadVotes() async {
    final userId = auth.userId;
    if (userId.isEmpty || _disposed) return;
    _selectUser(userId);
    final loadId = ++_loadId;
    _votesChangedDuringLoad.clear();
    _loading = true;
    _loadError = null;
    notifyListeners();
    bool isCurrent() =>
        !_disposed && auth.userId == userId && loadId == _loadId;
    try {
      // The existing rules allow direct reads of your own vote document.
      // Ignore duplicate reports, consistently with the community feed.
      final issues = await _db
          .collection('issues')
          .where('duplicateOf', isEqualTo: '')
          .get();
      final voted = <String>{};
      const batchSize = 12;
      for (var start = 0; start < issues.docs.length; start += batchSize) {
        if (!isCurrent()) return;
        final batch = issues.docs.skip(start).take(batchSize);
        final documents = await Future.wait(batch.map(
            (issue) => issue.reference.collection('votes').doc(userId).get()));
        for (final document in documents) {
          if (document.exists) voted.add(document.reference.parent.parent!.id);
        }
      }
      if (!isCurrent()) return;
      for (final entry in _votesChangedDuringLoad.entries) {
        if (entry.value) {
          voted.add(entry.key);
        } else {
          voted.remove(entry.key);
        }
      }
      _voted
        ..clear()
        ..addAll(voted);
    } catch (error) {
      if (isCurrent()) _loadError = error;
    } finally {
      if (isCurrent()) {
        _loading = false;
        _votesChangedDuringLoad.clear();
        notifyListeners();
      }
    }
  }

  Future<void> toggle(String issueId) async {
    final userId = auth.userId;
    if (userId.isEmpty || _disposed) return;
    _selectUser(userId);
    final issueRef = _db.collection('issues').doc(issueId);
    final voteRef = issueRef.collection('votes').doc(userId);
    final voted = await _db.runTransaction((transaction) async {
      final vote = await transaction.get(voteRef);
      final issue = await transaction.get(issueRef);
      if (!issue.exists) throw StateError('This issue no longer exists.');
      final count = (issue.data()?['upvoteCount'] as int?) ?? 0;
      if (vote.exists) {
        transaction.delete(voteRef);
        transaction.update(issueRef, {
          'upvoteCount': count > 0 ? count - 1 : 0,
        });
        return false;
      } else {
        transaction.set(voteRef, {
          'userId': userId,
          'createdAt': FieldValue.serverTimestamp(),
        });
        transaction.update(issueRef, {'upvoteCount': count + 1});
        return true;
      }
    });
    if (_disposed || auth.userId != userId || _voteUser != userId) return;
    if (voted) {
      _voted.add(issueId);
    } else {
      _voted.remove(issueId);
    }
    if (_loading) _votesChangedDuringLoad[issueId] = voted;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class AdminProvider extends ChangeNotifier {
  AdminProvider(this._db, this.auth);
  final FirebaseFirestore _db;
  final AuthProvider auth;
  final Map<String, Future<int>> _statusCounts = {};
  Future<double>? _averageResolution;

  Stream<List<Issue>> get queue => _db
      .collection('issues')
      .where('status', whereIn: ['reported', 'acknowledged', 'inProgress'])
      .where('duplicateOf', isEqualTo: '')
      .snapshots()
      .map((snapshot) => snapshot.docs.map(Issue.fromSnapshot).toList());

  Future<void> updateStatus(Issue issue, String status, String note) async {
    if (note.trim().isEmpty) throw ArgumentError('A status note is required.');
    if (!issueStatuses.contains(status)) throw ArgumentError('Invalid status.');
    final ref = _db.collection('issues').doc(issue.id);
    final timelineRef = ref.collection('timeline').doc();
    await _db.runTransaction((transaction) async {
      final current = await transaction.get(ref);
      if (!current.exists) throw StateError('This issue no longer exists.');
      transaction.update(ref, {
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
        'resolvedAt':
            status == 'resolved' ? FieldValue.serverTimestamp() : null,
        'lastTimelineId': timelineRef.id,
        'statusChangedAt': FieldValue.serverTimestamp(),
      });
      transaction.set(timelineRef, {
        'status': status,
        'note': note.trim(),
        'actorId': auth.user!.uid,
        'actorName': auth.name,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
    _invalidateDashboard();
  }

  Future<void> setPriority(Issue issue, String priority) async {
    if (!['low', 'medium', 'high'].contains(priority)) {
      throw ArgumentError('Invalid priority.');
    }
    await _db.collection('issues').doc(issue.id).update({
      'priority': priority,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> markDuplicate(Issue issue, String mainIssueId) async {
    if (issue.id == mainIssueId || mainIssueId.trim().isEmpty) {
      throw ArgumentError('Select a different main issue.');
    }
    final mainIssue =
        await _db.collection('issues').doc(mainIssueId.trim()).get();
    if (!mainIssue.exists || (mainIssue.data()?['duplicateOf'] ?? '') != '') {
      throw ArgumentError('Select an existing, non-duplicate main issue.');
    }
    await _db.collection('issues').doc(issue.id).update({
      'duplicateOf': mainIssueId.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    _invalidateDashboard();
  }

  Future<int> countStatus(String status) {
    return _statusCounts.putIfAbsent(status, () async {
      final result = await _db
          .collection('issues')
          .where('status', isEqualTo: status)
          .where('duplicateOf', isEqualTo: '')
          .count()
          .get();
      return result.count ?? 0;
    });
  }

  Future<double> averageResolutionDays() =>
      _averageResolution ??= _calculateAverageResolutionDays();

  Future<double> _calculateAverageResolutionDays() async {
    final docs = await _db
        .collection('issues')
        .where('status', isEqualTo: 'resolved')
        .where('duplicateOf', isEqualTo: '')
        .get();
    if (docs.docs.isEmpty) return 0;
    var days = 0.0;
    var resolvedCount = 0;
    for (final doc in docs.docs) {
      final data = doc.data();
      final created = data['createdAt'] as Timestamp?;
      final resolved = data['resolvedAt'] as Timestamp?;
      if (created != null && resolved != null) {
        days += resolved.toDate().difference(created.toDate()).inMinutes /
            (60 * 24);
        resolvedCount++;
      }
    }
    return resolvedCount == 0 ? 0 : days / resolvedCount;
  }

  void _invalidateDashboard() {
    _statusCounts.clear();
    _averageResolution = null;
  }
}

class CommentProvider extends ChangeNotifier {
  CommentProvider(this._db, this.auth);
  final FirebaseFirestore _db;
  final AuthProvider auth;

  Stream<List<IssueComment>> comments(String issueId) => _db
      .collection('issues')
      .doc(issueId)
      .collection('comments')
      .orderBy('createdAt')
      .snapshots()
      .map((snapshot) => snapshot.docs.map(IssueComment.fromSnapshot).toList());

  Stream<List<Map<String, dynamic>>> timeline(String issueId) => _db
      .collection('issues')
      .doc(issueId)
      .collection('timeline')
      .orderBy('createdAt')
      .snapshots()
      .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());

  Future<void> addComment(
    Issue issue,
    String text, {
    bool reopenRequested = false,
    bool anonymousAuthor = false,
  }) async {
    final user = auth.user!;
    if (anonymousAuthor && !issue.isAnonymous) {
      throw ArgumentError('Only anonymous reports can use anonymous comments.');
    }
    final ref = _db.collection('issues').doc(issue.id);
    if (issue.isAnonymous && !anonymousAuthor) {
      try {
        final owner = await ref.collection('private').doc('owner').get();
        anonymousAuthor = owner.data()?['reporterId'] == user.uid;
      } on FirebaseException catch (error) {
        if (error.code != 'permission-denied') rethrow;
      }
    }
    final batch = _db.batch();
    final commentRef = ref.collection('comments').doc();
    batch.set(commentRef, {
      'authorId': anonymousAuthor ? '' : user.uid,
      'authorName': anonymousAuthor ? 'Anonymous' : auth.name,
      'isAdmin': auth.isAdmin,
      'text': text.trim(),
      'reopenRequested': reopenRequested,
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.update(ref, {
      'commentCount': FieldValue.increment(1),
      'updatedAt': FieldValue.serverTimestamp(),
      'lastCommentId': commentRef.id,
    });
    await batch.commit();
  }
}
