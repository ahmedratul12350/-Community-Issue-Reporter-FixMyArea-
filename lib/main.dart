import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'models.dart';
import 'providers.dart';
import 'ui.dart';
import 'community_art.dart';
import 'issue_map.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const FixMyAreaApp());
}

class FixMyAreaApp extends StatelessWidget {
  const FixMyAreaApp({super.key});

  @override
  Widget build(BuildContext context) => MultiProvider(
        providers: [
          ChangeNotifierProvider(
            create: (_) =>
                AuthProvider(FirebaseAuth.instance, FirebaseFirestore.instance),
          ),
          ChangeNotifierProxyProvider<AuthProvider, IssueProvider>(
            create: (context) => IssueProvider(
                FirebaseFirestore.instance, context.read<AuthProvider>()),
            update: (_, auth, previous) =>
                previous ?? IssueProvider(FirebaseFirestore.instance, auth),
          ),
          ChangeNotifierProxyProvider<AuthProvider, VoteProvider>(
            create: (context) => VoteProvider(
                FirebaseFirestore.instance, context.read<AuthProvider>()),
            update: (_, auth, previous) =>
                previous ?? VoteProvider(FirebaseFirestore.instance, auth),
          ),
          ChangeNotifierProxyProvider<AuthProvider, AdminProvider>(
            create: (context) => AdminProvider(
                FirebaseFirestore.instance, context.read<AuthProvider>()),
            update: (_, auth, previous) =>
                previous ?? AdminProvider(FirebaseFirestore.instance, auth),
          ),
          ChangeNotifierProxyProvider<AuthProvider, CommentProvider>(
            create: (context) => CommentProvider(
                FirebaseFirestore.instance, context.read<AuthProvider>()),
            update: (_, auth, previous) =>
                previous ?? CommentProvider(FirebaseFirestore.instance, auth),
          ),
        ],
        child: MaterialApp(
          title: 'FixMyArea',
          debugShowCheckedModeBanner: false,
          theme: referenceTheme(),
          home: const CommunitySplash(child: AuthGate()),
        ),
      );
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) => Consumer<AuthProvider>(
        builder: (_, auth, __) {
          if (auth.user == null) return const AuthScreen();
          return const HomeScreen();
        },
      );
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _register = false;
  String _area = seededAreas.first;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: double.infinity),
                child: Form(
                  key: _form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(child: AppBrand(size: 48, fontSize: 28)),
                      if (!_register) ...[
                        const SizedBox(height: 20),
                        const SizedBox(
                            height: 155, child: AnimatedCommunityArt()),
                      ],
                      SizedBox(height: _register ? 30 : 40),
                      Text(
                        _register
                            ? 'Create Account'
                            : 'Sign In with your email & password',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.w400),
                      ),
                      SizedBox(height: _register ? 25 : 20),
                      if (_register) ...[
                        TextFormField(
                          controller: _name,
                          decoration: const InputDecoration(
                            labelText: 'Name',
                            prefixIcon: Icon(Icons.person),
                          ),
                          validator: (v) => v == null || v.trim().isEmpty
                              ? 'Enter name'
                              : null,
                        ),
                        const SizedBox(height: 15),
                      ],
                      TextFormField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          prefixIcon: Icon(Icons.email),
                        ),
                        validator: (v) => v == null || !v.contains('@')
                            ? 'Enter a valid email'
                            : null,
                      ),
                      const SizedBox(height: 15),
                      TextFormField(
                        controller: _password,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Password',
                          prefixIcon: Icon(Icons.lock),
                        ),
                        validator: (v) => v == null || v.length < 6
                            ? 'Use at least 6 characters'
                            : null,
                      ),
                      if (_register) ...[
                        const SizedBox(height: 15),
                        TextFormField(
                          controller: _confirm,
                          obscureText: true,
                          decoration: const InputDecoration(
                            labelText: 'Confirm password',
                            prefixIcon: Icon(Icons.lock),
                          ),
                          validator: (v) => v != _password.text
                              ? 'Passwords do not match'
                              : null,
                        ),
                        const SizedBox(height: 15),
                        DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: _area,
                          decoration: const InputDecoration(
                            labelText: 'Area',
                            prefixIcon: Icon(Icons.place),
                          ),
                          items: seededAreas
                              .map((area) => DropdownMenuItem(
                                    value: area,
                                    child: Text(area),
                                  ))
                              .toList(),
                          onChanged: (value) =>
                              setState(() => _area = value ?? _area),
                        ),
                      ],
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(_error!,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              )),
                        ),
                      const SizedBox(height: 25),
                      PressFeedback(
                          child: ElevatedButton(
                        onPressed:
                            context.watch<AuthProvider>().busy ? null : _submit,
                        child: AnimatedSwitcher(
                          duration: MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : const Duration(milliseconds: 180),
                          child: context.watch<AuthProvider>().busy
                              ? const SizedBox(
                                  key: ValueKey('loading'),
                                  width: 20,
                                  height: 20,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2))
                              : ClashLabel(_register ? 'Sign Up' : 'Login',
                                  fontSize: 19, key: ValueKey(_register)),
                        ),
                      )),
                      const SizedBox(height: 15),
                      Center(
                        child: Wrap(
                          alignment: WrapAlignment.center,
                          children: [
                            Text(
                                _register
                                    ? 'Have an account? '
                                    : "Don't have an account? ",
                                style: const TextStyle(
                                    color: Colors.black,
                                    fontWeight: FontWeight.w400)),
                            InkWell(
                              onTap: () => setState(() {
                                _register = !_register;
                                _error = null;
                                _form.currentState?.reset();
                              }),
                              child: Text(_register ? 'Sign In' : 'Sign Up',
                                  style: const TextStyle(
                                      color: Colors.green,
                                      fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ),
                      ),
                      if (!_register) ...[
                        const SizedBox(height: 15),
                        Center(
                            child: InkWell(
                          onTap: context.watch<AuthProvider>().busy
                              ? null
                              : _resetPassword,
                          child: const Text('Forgot Password?',
                              style: TextStyle(color: Colors.grey)),
                        )),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );

  Future<void> _resetPassword() async {
    final email = _email.text.trim();
    if (!email.contains('@')) {
      setState(() => _error = 'Enter your email first to reset your password.');
      return;
    }
    await _run(context, () async {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (mounted) _notice(context, 'Password reset email sent.');
    });
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    try {
      final auth = context.read<AuthProvider>();
      if (_register) {
        await auth.register(_name.text, _email.text, _password.text, _area);
      } else {
        await auth.signIn(_email.text.trim(), _password.text);
      }
    } on FirebaseAuthException catch (error) {
      setState(() => _error = error.message ?? error.code);
    } catch (error) {
      setState(() => _error = error.toString());
    }
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AuthProvider>().loadProfile();
      context.read<VoteProvider>().loadVotes();
      context.read<IssueProvider>().loadOwnedIssueIds();
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      appBar: AppBar(
        title: const AppBrand(),
        actions: [
          IconButton(
            tooltip: 'Logout',
            color: Colors.red,
            onPressed: () => _logout(context),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: double.infinity),
            child: Column(
              children: [
                Container(
                  height: (MediaQuery.sizeOf(context).width - 32)
                          .clamp(0.0, 600.0) *
                      5 /
                      6,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const AnimatedCommunityArt(),
                ),
                const SizedBox(height: 10),
                const ClashLabel('Welcome to FixMyArea', fontSize: 26),
                const Divider(color: Colors.red),
                const SizedBox(height: 20),
                CommunityMenuGrid(
                  children: [
                    MenuCard(
                        icon: Icons.dynamic_feed,
                        title: 'Community Issues',
                        color: Colors.deepPurple,
                        onTap: () =>
                            _open('Community Issues', const FeedScreen())),
                    MenuCard(
                        icon: Icons.add_location_alt,
                        title: 'Report an Issue',
                        color: Colors.blue,
                        onTap: () =>
                            _open('Report an Issue', const ReportScreen())),
                    MenuCard(
                        icon: Icons.assignment_turned_in,
                        title: 'My Reports',
                        color: Colors.green,
                        onTap: () =>
                            _open('My Reports', const MyReportsScreen())),
                    MenuCard(
                        icon: Icons.person,
                        title: 'My Profile',
                        color: Colors.purpleAccent,
                        onTap: () =>
                            _open('My Profile', const ProfileScreen())),
                    MenuCard(
                        icon: auth.isAdmin
                            ? Icons.admin_panel_settings
                            : Icons.thumb_up,
                        title: auth.isAdmin
                            ? 'Admin Dashboard'
                            : 'Supported Issues',
                        color: Colors.pink,
                        onTap: () => auth.isAdmin
                            ? _open('Admin Dashboard', const AdminScreen())
                            : _open('Supported Issues',
                                const SupportedIssuesScreen())),
                    MenuCard(
                        icon: Icons.info,
                        title: 'About',
                        color: Colors.greenAccent,
                        onTap: () => _open('About', const AboutContent())),
                  ],
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _open(String title, Widget child) => Navigator.of(context).push(
        MaterialPageRoute(
            builder: (_) => FeaturePage(
                  title: title,
                  onLogout: () => _logout(context),
                  child: child,
                )),
      );
}

Future<void> _logout(BuildContext context) async {
  await _run(context, () async {
    await context.read<AuthProvider>().signOut();
    if (context.mounted)
      Navigator.of(context).popUntil((route) => route.isFirst);
  });
}

class SupportedIssuesScreen extends StatelessWidget {
  const SupportedIssuesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final votes = context.watch<VoteProvider>();
    final issues = context
        .watch<IssueProvider>()
        .issues
        .where((issue) => votes.hasVoted(issue.id))
        .toList();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (issues.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text(
                'No supported issues yet. Upvote an issue in the community feed.'),
          ),
        ...issues
            .map((issue) => IssueCard(issue: issue, showStatusUnread: true)),
      ],
    );
  }
}

class FeedScreen extends StatelessWidget {
  const FeedScreen({super.key});

  @override
  Widget build(BuildContext context) => Consumer<IssueProvider>(
        builder: (context, provider, _) {
          final issues = provider.issues;
          return Column(
            children: [
              _Filters(provider: provider),
              Expanded(
                child: provider.loading
                    ? const Center(child: CircularProgressIndicator())
                    : provider.error != null
                        ? Center(
                            child: Text(
                                'Could not load issues: ${provider.error}'),
                          )
                        : issues.isEmpty
                            ? _EmptyState(
                                message: 'No issues match',
                                action: 'Reset filters',
                                onPressed: provider.resetFilters,
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.all(16),
                                itemCount: issues.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 12),
                                itemBuilder: (_, index) =>
                                    IssueCard(issue: issues[index]),
                              ),
              ),
            ],
          );
        },
      );
}

class _Filters extends StatelessWidget {
  const _Filters({required this.provider});
  final IssueProvider provider;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
        child: Row(
          children: [
            _filter<String>(
              'Status',
              ['All', ...issueStatuses],
              selected: provider.statusFilter,
              onChanged: (v) => provider.setFilters(status: v),
            ),
            _filter<String>(
              'Category',
              ['All', ...issueCategories],
              selected: provider.categoryFilter,
              onChanged: (v) => provider.setFilters(category: v),
            ),
            _filter<String>(
              'Area',
              ['All', ...seededAreas],
              selected: provider.areaFilter,
              onChanged: (v) => provider.setFilters(area: v),
            ),
            DropdownButton<IssueSort>(
              value: provider.sort,
              underline: const SizedBox(),
              items: const [
                DropdownMenuItem(
                    value: IssueSort.newest, child: Text('Newest')),
                DropdownMenuItem(
                  value: IssueSort.updated,
                  child: Text('Recently updated'),
                ),
                DropdownMenuItem(
                  value: IssueSort.upvoted,
                  child: Text('Most upvoted'),
                ),
              ],
              onChanged: (v) {
                provider.setSort(v ?? IssueSort.newest);
              },
            ),
          ],
        ),
      );

  Widget _filter<T>(
    String label,
    List<T> values, {
    required T selected,
    required ValueChanged<T> onChanged,
  }) =>
      Padding(
        padding: const EdgeInsets.only(right: 6),
        child: DropdownButton<T>(
          hint: Text(label),
          underline: const SizedBox(),
          value: selected,
          items: values
              .map(
                (v) => DropdownMenuItem<T>(
                  value: v,
                  child:
                      Text(v.toString() == 'All' ? 'All $label' : v.toString()),
                ),
              )
              .toList(),
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      );
}

class IssueCard extends StatelessWidget {
  const IssueCard({
    required this.issue,
    this.showStatusUnread = false,
    super.key,
  });
  final Issue issue;
  final bool showStatusUnread;

  @override
  Widget build(BuildContext context) => Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () async {
            await _run(
              context,
              () => context.read<IssueProvider>().markStatusViewed(issue),
            );
            if (context.mounted) {
              Navigator.of(context).push(
                MaterialPageRoute(
                    builder: (_) => IssueDetailScreen(issue: issue)),
              );
            }
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      issue.title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Wrap(
                      spacing: 6,
                      children: [
                        _StatusChip(status: issue.status),
                        if (showStatusUnread)
                          FutureBuilder<bool>(
                            future:
                                context.read<IssueProvider>().hasUnreadStatus(
                                      issue,
                                    ),
                            builder: (_, snapshot) => snapshot.data == true
                                ? const Padding(
                                    padding: EdgeInsets.only(left: 6),
                                    child: Chip(label: Text('Status changed')),
                                  )
                                : const SizedBox.shrink(),
                          ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '${issue.category} · ${issue.areaName} · ${_age(issue.createdAt)}',
                ),
                if (issue.landmark.isNotEmpty)
                  Text(
                    'Near ${issue.landmark}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Toggle upvote',
                      onPressed: () => _run(
                        context,
                        () => context.read<VoteProvider>().toggle(issue.id),
                      ),
                      icon: Icon(
                        context.watch<VoteProvider>().hasVoted(issue.id)
                            ? Icons.thumb_up
                            : Icons.thumb_up_outlined,
                      ),
                    ),
                    Text('${issue.upvoteCount}'),
                    const Spacer(),
                    Flexible(
                        child: Text('${issue.commentCount} comments',
                            textAlign: TextAlign.end)),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
}

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});
  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final _title = TextEditingController(),
      _description = TextEditingController();
  final _landmark = TextEditingController();
  String _category = issueCategories.first, _areaName = seededAreas.first;
  bool _anonymous = false, _checkedSimilar = false, _saving = false;
  GeoPoint? _location;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _landmark.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<IssueProvider>();
    final area = Area(_areaName.toLowerCase().replaceAll(' ', '-'), _areaName);
    final similar = _checkedSimilar
        ? provider.similarIssues(_category, area.id)
        : <Issue>[];
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const ClashLabel('Report a local issue', fontSize: 26),
        const SizedBox(height: 12),
        TextField(
          controller: _title,
          decoration: const InputDecoration(
            labelText: 'Title',
            prefixIcon: Icon(Icons.edit_note),
          ),
        ),
        const SizedBox(height: 15),
        TextField(
          controller: _description,
          minLines: 3,
          maxLines: 5,
          decoration: const InputDecoration(
            labelText: 'What happened?',
            prefixIcon: Icon(Icons.description),
          ),
        ),
        const SizedBox(height: 15),
        DropdownButtonFormField<String>(
          isExpanded: true,
          initialValue: _category,
          decoration: const InputDecoration(
            labelText: 'Category',
            prefixIcon: Icon(Icons.category),
          ),
          items: issueCategories
              .map((v) => DropdownMenuItem(value: v, child: Text(v)))
              .toList(),
          onChanged: (v) => setState(() {
            _category = v ?? _category;
            _checkedSimilar = false;
          }),
        ),
        const SizedBox(height: 15),
        DropdownButtonFormField<String>(
          isExpanded: true,
          initialValue: _areaName,
          decoration: const InputDecoration(
            labelText: 'Area',
            prefixIcon: Icon(Icons.place),
          ),
          items: seededAreas
              .map((v) => DropdownMenuItem(value: v, child: Text(v)))
              .toList(),
          onChanged: (v) => setState(() {
            _areaName = v ?? _areaName;
            _checkedSimilar = false;
          }),
        ),
        const SizedBox(height: 15),
        TextField(
          controller: _landmark,
          decoration: const InputDecoration(
            labelText: 'Nearby landmark (optional)',
            prefixIcon: Icon(Icons.location_on),
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          icon: const Icon(Icons.map_outlined),
          label: Text(_location == null
              ? 'Add map location (optional)'
              : 'Change map location'),
          onPressed: _saving
              ? null
              : () async {
                  final point = await Navigator.of(context).push<GeoPoint>(
                    MaterialPageRoute(
                        builder: (_) =>
                            IssueLocationPicker(initialLocation: _location)),
                  );
                  if (point != null && mounted)
                    setState(() => _location = point);
                },
        ),
        const Text(
            'Pins are visible to signed-in residents, including on anonymous reports.',
            style: TextStyle(fontSize: 12, color: Colors.black54)),
        if (_location != null)
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              Text(
                  '${_location!.latitude.toStringAsFixed(5)}, ${_location!.longitude.toStringAsFixed(5)}'),
              TextButton(
                  onPressed: () => setState(() => _location = null),
                  child: const Text('Remove pin')),
            ],
          ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Report anonymously'),
          value: _anonymous,
          onChanged: (v) => setState(() => _anonymous = v),
        ),
        OutlinedButton.icon(
          onPressed: () => setState(() => _checkedSimilar = true),
          icon: const Icon(Icons.search),
          label: const Text('Check for similar open issues'),
        ),
        if (similar.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.only(top: 16),
            child: Text('Is it one of these?'),
          ),
          ...similar.map(
            (issue) => ListTile(
              title: Text(issue.title),
              subtitle: Text(
                '${issue.areaName} · ${issue.upvoteCount} upvotes',
              ),
              trailing: IconButton(
                icon: const Icon(Icons.thumb_up_outlined),
                onPressed: () => _run(
                  context,
                  () => context.read<VoteProvider>().toggle(issue.id),
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        PressFeedback(
            child: FilledButton(
          onPressed: _saving ? null : () => _submit(context, area),
          child: ClashLabel(_saving ? 'Submitting…' : 'Submit report',
              fontSize: 19),
        )),
      ],
    );
  }

  Future<void> _submit(BuildContext context, Area area) async {
    if (_title.text.trim().isEmpty || _description.text.trim().isEmpty) {
      _notice(context, 'Add a title and description first.');
      return;
    }
    if (!_checkedSimilar) {
      _notice(context, 'Check for similar issues before submitting.');
      return;
    }
    if (context
        .read<IssueProvider>()
        .similarIssues(_category, area.id)
        .isNotEmpty) {
      _notice(
        context,
        'Review similar issues above or submit a distinct report.',
      );
    }
    setState(() => _saving = true);
    try {
      await context.read<IssueProvider>().createIssue(
            title: _title.text,
            description: _description.text,
            category: _category,
            area: area,
            landmark: _landmark.text,
            anonymous: _anonymous,
            location: _location,
          );
      if (mounted) {
        _title.clear();
        _description.clear();
        _landmark.clear();
        setState(() {
          _checkedSimilar = false;
          _location = null;
        });
        _notice(context, 'Your report was submitted.');
      }
    } catch (error) {
      if (mounted) _notice(context, 'Could not submit report: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

class IssueDetailScreen extends StatelessWidget {
  const IssueDetailScreen({required this.issue, super.key});
  final Issue issue;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Issue details')),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(issue.title, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                _StatusChip(status: issue.status),
                Chip(label: Text(issue.priority.toUpperCase())),
                Chip(label: Text(issue.category)),
              ],
            ),
            Text('${issue.areaName} · ${_age(issue.createdAt)}'),
            if (issue.landmark.isNotEmpty) Text('Near ${issue.landmark}'),
            if (issue.location != null) ...[
              const SizedBox(height: 12),
              IssueLocationView(location: issue.location!),
            ] else
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('No map location was attached to this report.',
                    style: TextStyle(color: Colors.black54)),
              ),
            const SizedBox(height: 12),
            Text(issue.description),
            Text(
              'Reported by ${issue.isAnonymous ? "Anonymous" : issue.reporterName.isEmpty ? "Unknown" : issue.reporterName}',
            ),
            if (issue.status == 'rejected')
              const Text(
                'This report was rejected. See the timeline for the reason.',
              ),
            if (context.read<AuthProvider>().user != null) ...[
              if (context
                      .watch<IssueProvider>()
                      .ownedIssueIds
                      .contains(issue.id) &&
                  issue.status == 'reported')
                Wrap(
                  children: [
                    TextButton(
                      onPressed: () =>
                          _run(context, () => _editIssue(context, issue)),
                      child: const Text('Edit report'),
                    ),
                    TextButton(
                      onPressed: () async {
                        final confirmed = await showDialog<bool>(
                          context: context,
                          builder: (dialogContext) => AlertDialog(
                            title: const Text('Delete report?'),
                            content: const Text('This cannot be undone.'),
                            actions: [
                              TextButton(
                                onPressed: () =>
                                    Navigator.pop(dialogContext, false),
                                child: const Text('Cancel'),
                              ),
                              FilledButton(
                                onPressed: () =>
                                    Navigator.pop(dialogContext, true),
                                child: const Text('Delete'),
                              ),
                            ],
                          ),
                        );
                        if (confirmed == true) {
                          try {
                            await context
                                .read<IssueProvider>()
                                .deleteIssue(issue);
                            if (context.mounted) Navigator.pop(context);
                          } catch (error) {
                            if (context.mounted)
                              _notice(context, error.toString());
                          }
                        }
                      },
                      child: const Text('Delete report'),
                    ),
                  ],
                ),
              const SizedBox(height: 16),
              _Timeline(issue: issue),
              _Comments(issue: issue),
            ],
            if (context.watch<AuthProvider>().isAdmin)
              _AdminIssueActions(issue: issue),
          ],
        ),
      );
}

Future<void> _editIssue(BuildContext context, Issue issue) async {
  final title = TextEditingController(text: issue.title);
  final description = TextEditingController(text: issue.description);
  final landmark = TextEditingController(text: issue.landmark);
  var location = issue.location;
  try {
    final save = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, setDialogState) => AlertDialog(
                title: const Text('Edit report'),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: title,
                        decoration: const InputDecoration(labelText: 'Title'),
                      ),
                      TextField(
                        controller: description,
                        minLines: 2,
                        maxLines: 5,
                        decoration:
                            const InputDecoration(labelText: 'Description'),
                      ),
                      TextField(
                        controller: landmark,
                        decoration:
                            const InputDecoration(labelText: 'Landmark'),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.map_outlined),
                        label: Text(location == null
                            ? 'Add map location'
                            : 'Change map location'),
                        onPressed: () async {
                          final selected =
                              await Navigator.of(dialogContext).push<GeoPoint>(
                            MaterialPageRoute(
                                builder: (_) => IssueLocationPicker(
                                    initialLocation: location)),
                          );
                          if (selected != null && dialogContext.mounted) {
                            setDialogState(() => location = selected);
                          }
                        },
                      ),
                      if (location != null)
                        TextButton(
                            onPressed: () =>
                                setDialogState(() => location = null),
                            child: const Text('Remove pin')),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext, false),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(dialogContext, true),
                    child: const Text('Save'),
                  ),
                ],
              )),
    );
    if (save == true) {
      if (title.text.trim().isEmpty || description.text.trim().isEmpty) {
        throw StateError('Title and description cannot be empty.');
      }
      await context.read<IssueProvider>().editIssue(issue, {
        'title': title.text.trim(),
        'description': description.text.trim(),
        'landmark': landmark.text.trim(),
        'location': location,
      });
    }
  } finally {
    title.dispose();
    description.dispose();
    landmark.dispose();
  }
}

class _Timeline extends StatelessWidget {
  const _Timeline({required this.issue});
  final Issue issue;

  @override
  Widget build(
    BuildContext context,
  ) =>
      StreamBuilder<List<Map<String, dynamic>>>(
        stream: context.read<CommentProvider>().timeline(issue.id),
        builder: (context, snapshot) {
          if (snapshot.hasError)
            return Text('Timeline unavailable: ${snapshot.error}');
          final events = snapshot.data ?? [];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Status timeline',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (events.isEmpty) const Text('No status updates yet.'),
              ...events.map((event) {
                final date = (event['createdAt'] as Timestamp?)?.toDate();
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.circle, size: 12),
                  title: Text(
                    statusLabel(event['status'] as String? ?? 'reported'),
                  ),
                  subtitle: Text(
                    '${event['note'] ?? ''} · ${date == null ? "Just now" : _age(date)}',
                  ),
                );
              }),
            ],
          );
        },
      );
}

class _Comments extends StatefulWidget {
  const _Comments({required this.issue});
  final Issue issue;
  @override
  State<_Comments> createState() => _CommentsState();
}

class _CommentsState extends State<_Comments> {
  final _text = TextEditingController();
  bool _reopen = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Comments', style: Theme.of(context).textTheme.titleLarge),
          StreamBuilder<List<IssueComment>>(
            stream: context.read<CommentProvider>().comments(widget.issue.id),
            builder: (_, snapshot) {
              if (snapshot.hasError)
                return Text('Comments unavailable: ${snapshot.error}');
              final comments = snapshot.data ?? [];
              if (comments.any((c) => c.reopenRequested) &&
                  context.read<AuthProvider>().isAdmin) {
                return Column(
                  children: [
                    const ListTile(
                      leading: Icon(Icons.flag, color: Colors.orange),
                      title: Text('Reopening request flagged'),
                    ),
                    ...comments.map((c) => _commentTile(c)),
                  ],
                );
              }
              return Column(children: comments.map(_commentTile).toList());
            },
          ),
          if (widget.issue.status == 'resolved')
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _reopen,
              onChanged: (v) => setState(() => _reopen = v ?? false),
              title: const Text('Request that this issue be reopened'),
            ),
          TextField(
            controller: _text,
            minLines: 1,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Add a comment',
              border: OutlineInputBorder(),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () async {
                if (_text.text.trim().isEmpty) return;
                try {
                  await context.read<CommentProvider>().addComment(
                        widget.issue,
                        _text.text,
                        reopenRequested: _reopen,
                        anonymousAuthor: widget.issue.isAnonymous &&
                            context
                                .read<IssueProvider>()
                                .ownedIssueIds
                                .contains(
                                  widget.issue.id,
                                ),
                      );
                  _text.clear();
                  setState(() => _reopen = false);
                } catch (error) {
                  if (context.mounted)
                    _notice(context, 'Could not comment: $error');
                }
              },
              child: const Text('Post'),
            ),
          ),
        ],
      );

  Widget _commentTile(IssueComment comment) => ListTile(
        contentPadding: EdgeInsets.zero,
        title:
            Text('${comment.authorName}${comment.isAdmin ? " · Admin" : ""}'),
        subtitle: Text(
          '${comment.text}${comment.reopenRequested ? "\nReopen requested" : ""}',
        ),
      );
}

class MyReportsScreen extends StatelessWidget {
  const MyReportsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final issues = context.watch<IssueProvider>().issues;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Issues you reported'),
        ...issues
            .where(
              (issue) => context.read<IssueProvider>().ownedIssueIds.contains(
                    issue.id,
                  ),
            )
            .map((issue) => IssueCard(issue: issue, showStatusUnread: true)),
        const SizedBox(height: 12),
        const Text('Issues you upvoted'),
        ...issues
            .where((issue) => context.watch<VoteProvider>().hasVoted(issue.id))
            .map((issue) => IssueCard(issue: issue, showStatusUnread: true)),
      ],
    );
  }
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        CircleAvatar(
          radius: 34,
          child: Text(auth.name.isEmpty ? '?' : auth.name[0].toUpperCase()),
        ),
        const SizedBox(height: 12),
        Center(
          child: Text(auth.name, style: Theme.of(context).textTheme.titleLarge),
        ),
        Center(child: Text(auth.user?.email ?? '')),
        Center(
          child: Text('Area: ${auth.area.isEmpty ? "Unknown" : auth.area}'),
        ),
        const SizedBox(height: 20),
        ListTile(
          leading: const Icon(Icons.assignment),
          title: const Text('Reports filed'),
          trailing: Text(
            '${context.watch<IssueProvider>().ownedIssueIds.length}',
          ),
        ),
        ListTile(
          leading: const Icon(Icons.thumb_up),
          title: const Text('Upvotes given'),
          trailing: Text('${context.watch<VoteProvider>().votedCount}'),
        ),
        FilledButton.tonal(
          onPressed: () => _logout(context),
          child: const Text('Log out'),
        ),
      ],
    );
  }
}

class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Issue>>(
        stream: context.read<AdminProvider>().queue,
        builder: (context, snapshot) {
          if (snapshot.hasError)
            return Center(child: Text('Admin queue error: ${snapshot.error}'));
          if (!snapshot.hasData)
            return const Center(child: CircularProgressIndicator());
          final queue = snapshot.data!;
          final allIssues = context.watch<IssueProvider>().issues;
          final openIssues = allIssues
              .where((i) => !['resolved', 'rejected'].contains(i.status))
              .toList()
            ..sort((a, b) => b.upvoteCount.compareTo(a.upvoteCount));
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Admin dashboard',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              Wrap(
                spacing: 8,
                children: issueStatuses.map((status) {
                  return FutureBuilder<int>(
                    future: context.read<AdminProvider>().countStatus(status),
                    builder: (_, result) => Chip(
                      label: Text(
                        result.hasError
                            ? '${statusLabel(status)}: Error'
                            : '${statusLabel(status)}: ${result.data ?? "…"}',
                      ),
                    ),
                  );
                }).toList(),
              ),
              FutureBuilder<double>(
                future: context.read<AdminProvider>().averageResolutionDays(),
                builder: (_, result) => ListTile(
                  title: const Text('Average days to resolve'),
                  trailing: Text(
                    result.hasError
                        ? 'Unavailable'
                        : (result.data ?? 0).toStringAsFixed(1),
                  ),
                ),
              ),
              const Text('Issues by category'),
              ...issueCategories.map((category) {
                final count = allIssues
                    .where((issue) => issue.category == category)
                    .length;
                final maximum = issueCategories
                    .map(
                      (name) => allIssues
                          .where((issue) => issue.category == name)
                          .length,
                    )
                    .fold<int>(0, (a, b) => a > b ? a : b);
                return ListTile(
                  title: Text(category),
                  subtitle: LinearProgressIndicator(
                    value: maximum == 0 ? 0 : count / maximum,
                  ),
                  trailing: Text('$count'),
                );
              }),
              const Text('New and active issues'),
              ...queue.map(
                (issue) => Column(
                  children: [
                    IssueCard(issue: issue),
                    _AdminIssueActions(issue: issue),
                    const SizedBox(height: 14),
                  ],
                ),
              ),
              const Text('Top open issues'),
              ...openIssues.take(5).map(
                    (issue) => ListTile(
                      title: Text(issue.title),
                      subtitle: Text(
                        '${issue.areaName} · ${issue.upvoteCount} upvotes',
                      ),
                    ),
                  ),
            ],
          );
        },
      );
}

class _AdminIssueActions extends StatelessWidget {
  const _AdminIssueActions({required this.issue});
  final Issue issue;

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: 8,
        children: [
          DropdownButton<String>(
            value: issue.priority,
            hint: const Text('Priority'),
            items: [
              'low',
              'medium',
              'high',
            ].map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
            onChanged: (value) {
              if (value != null) {
                _run(
                  context,
                  () => context.read<AdminProvider>().setPriority(issue, value),
                );
              }
            },
          ),
          TextButton(
            onPressed: () => _statusDialog(context),
            child: const Text('Change status'),
          ),
          TextButton(
            onPressed: () => _duplicateDialog(context),
            child: const Text('Mark duplicate'),
          ),
        ],
      );

  Future<void> _statusDialog(BuildContext context) async {
    final note = TextEditingController();
    var status = issue.status;
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (_, setState) => AlertDialog(
          title: const Text('Update issue status'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: status,
                items: issueStatuses
                    .map(
                      (v) => DropdownMenuItem(
                        value: v,
                        child: Text(statusLabel(v)),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => status = v ?? status),
              ),
              TextField(
                controller: note,
                decoration: const InputDecoration(labelText: 'Required note'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (result == true) {
      await _run(
        context,
        () => context.read<AdminProvider>().updateStatus(
              issue,
              status,
              note.text,
            ),
      );
    }
    note.dispose();
  }

  Future<void> _duplicateDialog(BuildContext context) async {
    final id = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Link duplicate to main issue'),
        content: TextField(
          controller: id,
          decoration: const InputDecoration(labelText: 'Main issue ID'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Link'),
          ),
        ],
      ),
    );
    if (result == true) {
      await _run(
        context,
        () => context.read<AdminProvider>().markDuplicate(issue, id.text),
      );
    }
    id.dispose();
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});
  final String status;
  @override
  Widget build(BuildContext context) => Chip(
        backgroundColor: switch (status) {
          'resolved' => Colors.green.shade100,
          'rejected' => Colors.red.shade100,
          'inProgress' => Colors.orange.shade100,
          'acknowledged' => Colors.purple.shade100,
          _ => Colors.blue.shade100,
        },
        side: BorderSide.none,
        visualDensity: VisualDensity.compact,
        label: Text(statusLabel(status)),
      );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.message,
    required this.action,
    required this.onPressed,
  });
  final String message, action;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message),
            TextButton(onPressed: onPressed, child: Text(action)),
          ],
        ),
      );
}

String _age(DateTime date) {
  final duration = DateTime.now().difference(date);
  if (duration.inDays > 0) return '${duration.inDays}d ago';
  if (duration.inHours > 0) return '${duration.inHours}h ago';
  if (duration.inMinutes > 0) return '${duration.inMinutes}m ago';
  return 'just now';
}

Future<void> _run(BuildContext context, Future<void> Function() action) async {
  try {
    await action();
  } catch (error) {
    if (context.mounted) _notice(context, error.toString());
  }
}

void _notice(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
