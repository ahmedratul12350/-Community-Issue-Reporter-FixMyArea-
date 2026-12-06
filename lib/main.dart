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
import 'presentation.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AppStartup());
}

class AppStartup extends StatefulWidget {
  const AppStartup({
    this.initializeFirebase,
    this.readyApp = const FixMyAreaApp(),
    super.key,
  });
  final Future<FirebaseApp> Function()? initializeFirebase;
  final Widget readyApp;
  @override
  State<AppStartup> createState() => _AppStartupState();
}

class _AppStartupState extends State<AppStartup> {
  late Future<FirebaseApp> _initialization = _initialize();
  Future<FirebaseApp> _initialize() => Future<FirebaseApp>.sync(() =>
      widget.initializeFirebase?.call() ??
      Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform));
  @override
  Widget build(BuildContext context) => FutureBuilder<FirebaseApp>(
        future: _initialization,
        builder: (context, snapshot) {
          if (snapshot.hasData) return widget.readyApp;
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: referenceTheme(),
            home: Scaffold(
                body: SafeArea(
                    child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: snapshot.hasError
                    ? StateCard(
                        title: 'A small detour',
                        message: friendlyFailure(snapshot.error),
                        icon: Icons.cloud_off_rounded,
                        error: true,
                        action: 'Try again',
                        onAction: () => setState(() {
                          _initialization = _initialize();
                        }),
                      )
                    : const CityLoader(
                        size: 90, label: 'Getting your neighborhood ready…'),
              ),
            ))),
          );
        },
      );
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
          return AnimatedSwitcher(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 280),
            child: auth.user == null
                ? const AuthScreen(key: ValueKey('signed-out'))
                : HomeScreen(key: ValueKey(auth.user!.uid)),
          );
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
                constraints: const BoxConstraints(maxWidth: 620),
                child: AppPanel(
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
                          child: NoticePanel(
                              title: 'A little help signing in',
                              message: _error!,
                              tone: NoticeTone.error,
                              onDismiss: () => setState(() => _error = null)),
                        ),
                      const SizedBox(height: 25),
                      AppActionButton(
                        label: _register ? 'Sign Up' : 'Login',
                        icon: _register
                            ? Icons.person_add_alt_1_rounded
                            : Icons.login_rounded,
                        busy: context.watch<AuthProvider>().busy,
                        onPressed: _submit,
                      ),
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
                                      color: Color(0xFF1B775A),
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
                )),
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
      if (mounted)
        _notice(context, 'Password reset email sent.',
            tone: NoticeTone.success);
    });
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) {
      setState(() => _error = 'Check the highlighted fields, then try again.');
      return;
    }
    setState(() => _error = null);
    try {
      final auth = context.read<AuthProvider>();
      if (_register) {
        await auth.register(_name.text, _email.text, _password.text, _area);
      } else {
        await auth.signIn(_email.text.trim(), _password.text);
      }
    } on FirebaseAuthException catch (error) {
      if (mounted) setState(() => _error = friendlyFailure(error));
    } catch (error) {
      if (mounted) setState(() => _error = friendlyFailure(error));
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
      if (!mounted) return;
      _run(context, () async {
        await Future.wait([
          context.read<AuthProvider>().loadProfile(),
          context.read<VoteProvider>().loadVotes(),
          context.read<IssueProvider>().loadOwnedIssueIds(),
        ]);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      appBar: AppBar(
        title: const AppBrand(),
        actions: [
          AppIconButton(
            tooltip: 'Logout',
            color: Colors.red,
            onPressed: () => _logout(context),
            icon: Icons.logout,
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
                const SizedBox(height: 8),
                const Text('Your next small action can make a big difference.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Color(0xFF64748B), height: 1.5)),
                const Divider(color: Color(0xFFCCDBF5), height: 30),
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
                        icon: Icons.thumb_up,
                        title: 'Supported Issues',
                        color: Colors.pink,
                        onTap: () => _open(
                            'Supported Issues', const SupportedIssuesScreen())),
                    if (auth.isAdmin)
                      MenuCard(
                        icon: Icons.admin_panel_settings,
                        title: 'Admin Dashboard',
                        color: Colors.deepPurpleAccent,
                        onTap: () =>
                            _open('Admin Dashboard', const AdminScreen()),
                      ),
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
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(16),
        children: _supportedIssueCards(context),
      );
}

List<Widget> _supportedIssueCards(BuildContext context) {
  final votes = context.watch<VoteProvider>();
  final feed = context.watch<IssueProvider>();
  final supported = feed.visibleIssues
      .where((issue) => votes.hasVoted(issue.id))
      .toList()
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  final error = votes.loadError ?? feed.error;
  return [
    if (votes.loading || feed.loading)
      const CityLoader(label: 'Loading your supported issues…')
    else if (error != null)
      StateCard(
        title: 'Could not load supported issues',
        message: friendlyFailure(error),
        error: true,
        icon: Icons.cloud_off_rounded,
        action: 'Try again',
        onAction: () async {
          if (feed.error != null) await feed.refresh();
          if (context.mounted) await votes.loadVotes();
        },
      )
    else if (supported.isEmpty)
      const StateCard(
        title: 'Your support starts here',
        message: 'Upvote a neighborhood issue and it will appear here.',
        icon: Icons.favorite_outline_rounded,
      ),
    for (final issue in supported)
      IssueCard(key: ValueKey(issue.id), issue: issue, showStatusUnread: true),
  ];
}

class FeedScreen extends StatelessWidget {
  const FeedScreen({super.key});

  @override
  Widget build(BuildContext context) => Consumer<IssueProvider>(
        builder: (context, provider, _) {
          final issues = provider.issues;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                child: Row(children: [
                  const Expanded(
                      child: SectionHeading(
                          title: 'Around your area',
                          icon: Icons.public_rounded,
                          subtitle: 'Small reports. Real community impact.')),
                  AppIconButton(
                      icon: Icons.refresh_rounded,
                      tooltip: 'Refresh issues',
                      onPressed: provider.refresh),
                ]),
              ),
              _Filters(provider: provider),
              Expanded(
                child: provider.loading
                    ? const Center(
                        child:
                            CityLoader(label: 'Finding neighborhood reports…'))
                    : provider.error != null
                        ? SingleChildScrollView(
                            padding: const EdgeInsets.all(16),
                            child: StateCard(
                                title: 'The feed needs a moment',
                                message: friendlyFailure(provider.error),
                                icon: Icons.cloud_off_rounded,
                                error: true,
                                action: 'Try again',
                                onAction: provider.refresh),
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
              borderRadius: BorderRadius.circular(16),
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
          borderRadius: BorderRadius.circular(16),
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
                      style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink),
                    ),
                    const SizedBox(height: 8),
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
                Text(issue.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style:
                        const TextStyle(color: Color(0xFF64748B), height: 1.5)),
                const SizedBox(height: 10),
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
                    AppIconButton(
                      tooltip: 'Toggle upvote',
                      onPressed: () => _run(
                        context,
                        () => context.read<VoteProvider>().toggle(issue.id),
                      ),
                      icon: context.watch<VoteProvider>().hasVoted(issue.id)
                          ? Icons.thumb_up
                          : Icons.thumb_up_outlined,
                    ),
                    AnimatedSwitcher(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 180),
                      child: Text('${issue.upvoteCount}',
                          key: ValueKey(issue.upvoteCount)),
                    ),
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
        const SectionHeading(
            title: 'Report a local issue',
            icon: Icons.add_location_alt_rounded,
            subtitle: 'Tell the story. Add a pin. Help your area improve.'),
        const SizedBox(height: 12),
        AppPanel(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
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
                        final point =
                            await Navigator.of(context).push<GeoPoint>(
                          MaterialPageRoute(
                              builder: (_) => IssueLocationPicker(
                                  initialLocation: _location)),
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
                    trailing: AppIconButton(
                      tooltip: 'Support similar issue',
                      icon: Icons.thumb_up_outlined,
                      onPressed: () => _run(
                        context,
                        () => context.read<VoteProvider>().toggle(issue.id),
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              AppActionButton(
                  label: _saving ? 'Submitting…' : 'Submit report',
                  icon: Icons.send_rounded,
                  busy: _saving,
                  onPressed: () => _submit(context, area)),
            ])),
      ],
    );
  }

  Future<void> _submit(BuildContext context, Area area) async {
    if (_title.text.trim().isEmpty || _description.text.trim().isEmpty) {
      _notice(context, 'Add a title and description first.',
          tone: NoticeTone.warning);
      return;
    }
    if (!_checkedSimilar) {
      _notice(context, 'Check for similar issues before submitting.',
          tone: NoticeTone.warning);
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
        _notice(context,
            'Your report was submitted. Thanks for looking out for your area.',
            tone: NoticeTone.success);
      }
    } catch (error) {
      if (mounted)
        _notice(context, friendlyFailure(error), tone: NoticeTone.error);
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
        appBar: AppBar(title: const ClashLabel('Issue details', fontSize: 24)),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            AppPanel(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(issue.title,
                      style: Theme.of(context).textTheme.headlineSmall),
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
                      child: Text(
                          'No map location was attached to this report.',
                          style: TextStyle(color: Colors.black54)),
                    ),
                  const SizedBox(height: 12),
                  Text(issue.description),
                  Text(
                    'Reported by ${issue.isAnonymous ? "Anonymous" : issue.reporterName.isEmpty ? "Unknown" : issue.reporterName}',
                  ),
                  if (issue.status == 'rejected')
                    const NoticePanel(
                        tone: NoticeTone.warning,
                        message:
                            'This report was rejected. See the timeline for the reason.'),
                ])),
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
                    _DeleteReportButton(issue: issue, closeDetails: true),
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
                scrollable: true,
                title: const SectionHeading(
                    title: 'Edit report', icon: Icons.edit_note_rounded),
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
                  AppActionButton(
                      label: 'Save',
                      icon: Icons.check_rounded,
                      onPressed: () async =>
                          Navigator.pop(dialogContext, true)),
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
      if (context.mounted)
        _notice(context, 'Your report is up to date.',
            tone: NoticeTone.success);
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
          if (snapshot.hasError) {
            return NoticePanel(
                title: 'Updates are taking a moment',
                message: friendlyFailure(snapshot.error),
                tone: NoticeTone.error);
          }
          if (!snapshot.hasData)
            return const CityLoader(size: 44, label: 'Loading the story…');
          final events = snapshot.data ?? [];
          return Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: AppPanel(
                  child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionHeading(
                      title: 'Status timeline',
                      icon: Icons.route_rounded,
                      subtitle: 'Every step, all in one place.'),
                  if (events.isEmpty)
                    const NoticePanel(
                        message:
                            'No status updates yet. New updates will appear here.'),
                  ...events.map((event) {
                    final date = (event['createdAt'] as Timestamp?)?.toDate();
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                              color: AppColors.blue.withValues(alpha: .10),
                              borderRadius: BorderRadius.circular(12)),
                          child: const Icon(Icons.check_rounded,
                              size: 18, color: AppColors.blue)),
                      title: Text(
                        statusLabel(event['status'] as String? ?? 'reported'),
                      ),
                      subtitle: Text(
                        '${event['note'] ?? ''} · ${date == null ? "Just now" : _age(date)}',
                      ),
                    );
                  }),
                ],
              )));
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
  late final Stream<List<IssueComment>> _comments;

  @override
  void initState() {
    super.initState();
    _comments = context.read<CommentProvider>().comments(widget.issue.id);
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppPanel(
          child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeading(
              title: 'Community conversation',
              icon: Icons.forum_rounded,
              subtitle: 'Be helpful. Keep it neighborly.'),
          StreamBuilder<List<IssueComment>>(
            stream: _comments,
            builder: (_, snapshot) {
              if (snapshot.hasError) {
                return NoticePanel(
                    title: 'Conversation unavailable',
                    message: friendlyFailure(snapshot.error),
                    tone: NoticeTone.error);
              }
              if (!snapshot.hasData)
                return const CityLoader(
                    size: 40, label: 'Opening the conversation…');
              final comments = snapshot.data ?? [];
              if (comments.isEmpty)
                return const Padding(
                  padding: EdgeInsets.only(bottom: 16),
                  child: NoticePanel(
                      message: 'Be the first to share a helpful update.'),
                );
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
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: AppActionButton(
              label: 'Post',
              icon: Icons.send_rounded,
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
                  if (mounted) {
                    _text.clear();
                    setState(() => _reopen = false);
                    _notice(context, 'Your update is part of the conversation.',
                        tone: NoticeTone.success);
                  }
                } catch (error) {
                  if (context.mounted)
                    _notice(context, friendlyFailure(error),
                        tone: NoticeTone.error);
                }
              },
            ),
          ),
        ],
      ));

  Widget _commentTile(IssueComment comment) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
              color: AppColors.canvas, borderRadius: BorderRadius.circular(16)),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            CircleAvatar(
                radius: 17,
                backgroundColor: const Color(0xFFDDE9FF),
                child: Text(
                    comment.authorName.isEmpty
                        ? '?'
                        : comment.authorName.characters.first,
                    style: const TextStyle(
                        color: AppColors.blue, fontWeight: FontWeight.w800))),
            const SizedBox(width: 10),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(
                      '${comment.authorName}${comment.isAdmin ? " · Admin" : ""}',
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, color: AppColors.ink)),
                  const SizedBox(height: 4),
                  Text(comment.text, style: const TextStyle(height: 1.5)),
                  if (comment.reopenRequested)
                    const Text('Reopen requested',
                        style: TextStyle(
                            color: AppColors.coral,
                            fontWeight: FontWeight.w700)),
                ])),
          ]),
        ),
      );
}

class _DeleteReportButton extends StatelessWidget {
  const _DeleteReportButton({required this.issue, this.closeDetails = false});

  final Issue issue;
  final bool closeDetails;

  @override
  Widget build(BuildContext context) => AppActionButton(
        label: 'Delete report',
        icon: Icons.delete_outline_rounded,
        destructive: true,
        onPressed: () async {
          final provider = context.read<IssueProvider>();
          final navigator = Navigator.of(context);
          final initialUser = provider.auth.userId;
          final confirmed = await showDialog<bool>(
            context: context,
            builder: (dialogContext) => AlertDialog(
              scrollable: true,
              title: const Text('Delete report?'),
              content: Text('“${issue.title}” will be removed from My Reports '
                  'and the community feed. This cannot be undone.'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('Cancel'),
                ),
                AppActionButton(
                  label: 'Delete',
                  icon: Icons.delete_outline_rounded,
                  destructive: true,
                  onPressed: () async => Navigator.pop(dialogContext, true),
                ),
              ],
            ),
          );
          if (confirmed != true ||
              !context.mounted ||
              provider.auth.userId != initialUser) return;
          await provider.deleteIssue(issue);
          if (!context.mounted || provider.auth.userId != initialUser) return;
          _notice(context, 'Your report was deleted.',
              tone: NoticeTone.success);
          if (closeDetails && navigator.canPop()) {
            navigator.pop();
          }
        },
      );
}

class MyReportsScreen extends StatelessWidget {
  const MyReportsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final provider = context.watch<IssueProvider>();
    final ownedIds = provider.ownedIssueIds;
    final owned = provider.visibleIssues
        .where((issue) => ownedIds.contains(issue.id))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final error = provider.ownershipError ?? provider.error;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const SectionHeading(
            title: 'Your reports',
            icon: Icons.assignment_rounded,
            subtitle: 'Follow the changes you helped start.'),
        if (provider.ownershipLoading || provider.loading)
          const CityLoader(label: 'Loading your reports…')
        else if (error != null)
          StateCard(
            title: 'Could not load your reports',
            message: friendlyFailure(error),
            error: true,
            action: 'Try again',
            onAction: () async {
              if (provider.error != null) await provider.refresh();
              if (context.mounted) await provider.loadOwnedIssueIds();
            },
          )
        else if (owned.isEmpty)
          const StateCard(
              title: 'A fresh start',
              message: 'Your submitted reports will appear here.',
              icon: Icons.add_location_alt_rounded),
        for (final issue in owned)
          Padding(
            key: ValueKey(issue.id),
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                IssueCard(issue: issue, showStatusUnread: true),
                if (issue.status == 'reported')
                  _DeleteReportButton(issue: issue),
              ],
            ),
          ),
        const SizedBox(height: 12),
        const SectionHeading(
            title: 'Issues you upvoted',
            icon: Icons.favorite_rounded,
            subtitle: 'Your voice helps good things move forward.'),
        ..._supportedIssueCards(context),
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
        AppPanel(
            accent: AppColors.violet,
            child: Column(children: [
              CircleAvatar(
                radius: 42,
                backgroundColor: const Color(0xFFE9E4FF),
                child: Text(
                    auth.name.isEmpty
                        ? '?'
                        : auth.name.characters.first.toUpperCase(),
                    style: const TextStyle(
                        fontFamily: 'LilitaOne',
                        fontSize: 32,
                        color: AppColors.violet)),
              ),
              const SizedBox(height: 12),
              Center(
                child: Text(auth.name,
                    style: Theme.of(context).textTheme.titleLarge),
              ),
              Center(child: Text(auth.user?.email ?? '')),
              Center(
                child:
                    Text('Area: ${auth.area.isEmpty ? "Unknown" : auth.area}'),
              ),
              const SizedBox(height: 16),
              const Chip(
                  avatar: Icon(Icons.verified_user_rounded, size: 16),
                  label: Text('Neighborhood resident')),
            ])),
        const SizedBox(height: 20),
        AppPanel(
            child: ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.assignment),
          title: const Text('Reports filed'),
          trailing: Text(
            '${context.watch<IssueProvider>().ownedIssueIds.length}',
          ),
        )),
        const SizedBox(height: 12),
        AppPanel(
            accent: AppColors.violet,
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.thumb_up),
              title: const Text('Upvotes given'),
              trailing: Text('${context.watch<VoteProvider>().votedCount}'),
            )),
        const SizedBox(height: 20),
        AppActionButton(
          onPressed: () => _logout(context),
          label: 'Log out',
          icon: Icons.logout_rounded,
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
            return SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: StateCard(
                    title: 'Dashboard unavailable',
                    message: friendlyFailure(snapshot.error),
                    icon: Icons.cloud_off_rounded,
                    error: true));
          if (!snapshot.hasData)
            return const Center(
                child: CityLoader(label: 'Preparing your dashboard…'));
          final queue = snapshot.data!;
          final allIssues = context.watch<IssueProvider>().issues;
          final openIssues = allIssues
              .where((i) => !['resolved', 'rejected'].contains(i.status))
              .toList()
            ..sort((a, b) => b.upvoteCount.compareTo(a.upvoteCount));
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const SectionHeading(
                  title: 'Admin dashboard',
                  icon: Icons.space_dashboard_rounded,
                  subtitle: 'Turn community reports into meaningful progress.'),
              Wrap(
                spacing: 8,
                children: issueStatuses.map((status) {
                  return FutureBuilder<int>(
                    future: context.read<AdminProvider>().countStatus(status),
                    builder: (_, result) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Chip(
                        avatar: result.connectionState != ConnectionState.done
                            ? const CityLoader(size: 22)
                            : Icon(
                                result.hasError
                                    ? Icons.cloud_off_rounded
                                    : Icons.circle,
                                size: 12,
                                color: AppColors.blue),
                        label: Text(
                            '${statusLabel(status)}: ${result.hasError ? "Unavailable" : result.data ?? "Loading"}'),
                      ),
                    ),
                  );
                }).toList(),
              ),
              FutureBuilder<double>(
                future: context.read<AdminProvider>().averageResolutionDays(),
                builder: (_, result) => ListTile(
                  title: const Text('Average days to resolve'),
                  trailing: result.connectionState != ConnectionState.done
                      ? const CityLoader(size: 28)
                      : Text(
                          result.hasError
                              ? 'Unavailable'
                              : (result.data ?? 0).toStringAsFixed(1),
                        ),
                ),
              ),
              const SectionHeading(
                  title: 'Issues by category', icon: Icons.category_rounded),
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
                  subtitle: AnimatedMeter(
                    value: maximum == 0 ? 0 : count / maximum,
                  ),
                  trailing: Text('$count'),
                );
              }),
              const SectionHeading(
                  title: 'New and active issues', icon: Icons.bolt_rounded),
              if (queue.isEmpty)
                const StateCard(
                    title: 'All caught up',
                    message:
                        'There are no reports waiting in the active queue.',
                    icon: Icons.task_alt_rounded),
              ...queue.map(
                (issue) => Column(
                  children: [
                    IssueCard(issue: issue),
                    _AdminIssueActions(issue: issue),
                    const SizedBox(height: 14),
                  ],
                ),
              ),
              const SectionHeading(
                  title: 'Top open issues', icon: Icons.trending_up_rounded),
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
          scrollable: true,
          title: const SectionHeading(
              title: 'Update issue status', icon: Icons.route_rounded),
          content: SingleChildScrollView(
              child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                isExpanded: true,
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
          )),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            AppActionButton(
                label: 'Save',
                icon: Icons.check_rounded,
                onPressed: () async => Navigator.pop(dialogContext, true)),
          ],
        ),
      ),
    );
    if (result == true) {
      await _run(
        context,
        () async {
          await context.read<AdminProvider>().updateStatus(
                issue,
                status,
                note.text,
              );
          if (context.mounted)
            _notice(context, 'The status update was saved.',
                tone: NoticeTone.success);
        },
      );
    }
    note.dispose();
  }

  Future<void> _duplicateDialog(BuildContext context) async {
    final id = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        title: const SectionHeading(
            title: 'Link duplicate to main issue', icon: Icons.link_rounded),
        content: TextField(
          controller: id,
          decoration: const InputDecoration(labelText: 'Main issue ID'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          AppActionButton(
              label: 'Link',
              icon: Icons.link_rounded,
              onPressed: () async => Navigator.pop(dialogContext, true)),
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
        avatar: Icon(
            switch (status) {
              'resolved' => Icons.check_circle_rounded,
              'rejected' => Icons.block_rounded,
              'inProgress' => Icons.handyman_rounded,
              _ => Icons.flag_rounded,
            },
            size: 16,
            color: AppColors.ink),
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
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: StateCard(
            title: message,
            message:
                'Try another filter or be the first to report something in your neighborhood.',
            action: action,
            onAction: onPressed),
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
    if (context.mounted)
      _notice(context, friendlyFailure(error), tone: NoticeTone.error);
  }
}

void _notice(BuildContext context, String message,
        {NoticeTone tone = NoticeTone.info}) =>
    showAppNotice(context, message, tone: tone);
