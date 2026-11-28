import 'package:flutter/material.dart';

/// Visual styling adapted from the Academix reference project.
ThemeData referenceTheme() => ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: Colors.blue.shade50,
      ),
      scaffoldBackgroundColor: Colors.blue.shade50,
      appBarTheme: AppBarTheme(
        centerTitle: true,
        backgroundColor: Colors.blue.shade200,
        foregroundColor: Colors.black,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        hintStyle: const TextStyle(color: Colors.grey),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Colors.blue, width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: Colors.blue.shade300,
          foregroundColor: Colors.black,
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.blue.shade200,
          foregroundColor: Colors.black,
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 3,
        margin: const EdgeInsets.only(bottom: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      textTheme: const TextTheme(
        titleLarge: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w600,
          color: Colors.black,
        ),
        labelMedium: TextStyle(fontSize: 15, color: Colors.black54),
      ),
    );

class MenuCard extends StatelessWidget {
  const MenuCard({
    required this.icon,
    required this.title,
    required this.color,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String title;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 8)],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 38, color: color),
              const SizedBox(height: 10),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.grey.shade800,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      );
}

/// Keep the reference grid on desktop, with readable cards on small phones.
class CommunityMenuGrid extends StatelessWidget {
  const CommunityMenuGrid({required this.children, super.key});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final textScale = MediaQuery.textScalerOf(context).scale(15) / 15;
          final columns = constraints.maxWidth / textScale < 370 ? 2 : 3;
          return GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: columns,
            crossAxisSpacing: 15,
            mainAxisSpacing: 15,
            childAspectRatio: textScale > 1.3 ? .85 : 1,
            children: children,
          );
        },
      );
}

class FeaturePage extends StatelessWidget {
  const FeaturePage({
    required this.title,
    required this.child,
    required this.onLogout,
    super.key,
  });

  final String title;
  final Widget child;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(title),
          actions: [
            IconButton(
              tooltip: 'Logout',
              color: Colors.red,
              onPressed: onLogout,
              icon: const Icon(Icons.logout),
            ),
          ],
        ),
        body: child,
      );
}

class AboutContent extends StatelessWidget {
  const AboutContent({super.key});

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(24),
        children: [
          CircleAvatar(
            radius: 55,
            backgroundColor: Colors.blue.shade100,
            child:
                const Icon(Icons.location_city, size: 55, color: Colors.blue),
          ),
          const SizedBox(height: 15),
          const Text(
            'FixMyArea',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 5),
          const Text(
            'Report · Support · Resolve',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 25),
          Text('About App', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 10),
          const Text(
            'FixMyArea connects residents to a better neighborhood. Report local '
            'problems, support issues with upvotes, and follow progress through '
            'comments and status updates.',
            style: TextStyle(height: 1.5),
          ),
          const SizedBox(height: 25),
          Text('Features', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 10),
          for (final feature in [
            'Community issue reporting',
            'Anonymous reports and private ownership',
            'Upvotes and community discussions',
            'Status history and reopen requests',
            'Administrator dashboard and priorities',
          ])
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.check_circle, color: Colors.blue),
              title: Text(feature),
            ),
          const Divider(),
          const Text(
            'UI adapted from Academix by Shishir707 and contributors.\n'
            'Reference: Flutter_CSC464_Flutter_Final_Project-Group10-Section2-P005\n'
            'Built with Flutter and Firebase.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey, height: 1.5),
          ),
        ],
      );
}
