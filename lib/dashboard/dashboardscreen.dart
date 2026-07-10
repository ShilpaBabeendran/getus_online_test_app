import 'package:flutter/material.dart';
import 'package:getus_test/auth/auth_prefer.dart';
import 'package:getus_test/dashboard/userprofile.dart';
import 'package:getus_test/screens/homescreen.dart';
import 'package:getus_test/screens/webview_screen.dart';

// void main() {
//   runApp(const DashboardApp());
// }

// class DashboardApp extends StatelessWidget {
//   const DashboardApp({super.key});

//   @override
//   Widget build(BuildContext context) {
//     return MaterialApp(
//       debugShowCheckedModeBanner: false,
//       title: 'GetUs',
//       home: const DashboardApp(),
//     );
//   }
// }

class GetUsColors {
  static const Color accent = Color(0xFF1D6FE0);
  static const Color accentSoft = Color(0xFFE9F1FD);
  static const Color accentDark = Color(0xFF0A0E1A);

  // Background Gradient
  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xCC0A0E1A),
      Color(0x990A0E1A),
      Color(0xCC0A0E1A),
      Color(0xFF0A0E1A),
    ],
    stops: [0.0, 0.35, 0.75, 1.0],
  );
}


//------------------------- PHP page URLs for each tappable dashboard tile/card.

class DashboardLinks {
  static const String vCard = "https://getus.online/admin/vcards";
  static const String miniWeb = "https://getus.online/register"; 
  static const String analytics = "https://getus.online/register";
  static const String settings = "https://getus.online/admin/user-settings";
  static const String nfcOffer = "https://getus.online/register";
  static const String appointments = "https://getus.online/admin/appointments";
  static const String enquiry = "https://getus.online/admin/inquiries";
  static const String referAndEarn = "https://getus.online/register";
}

class DashboardApp extends StatefulWidget {
  const DashboardApp({super.key});

  @override
  State<DashboardApp> createState() => _DashboardAppState();
}

class _DashboardAppState extends State<DashboardApp> {
  int _bottomNavIndex = 1; // Dashboard tab selected by default
  UserProfile? _profile;

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final profile = await UserProfile.fetch();
    if (mounted) setState(() => _profile = profile);
  }

  // Back button handling


  Future<bool> _onWillPop() async {
    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
      Navigator.of(context).pop(); // closes the drawer only
      return false;
    }

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const OnboardingScreen()),
      (route) => false,
    );
    return false; // we handled navigation ourselves
  }

  
  //------------ Opens a PHP web page inside WebViewScreen. checkDashboardRedirect
  

  void _openWebPage(String url) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => WebViewScreen(initialUrl: url),
      ),
    );
  }

  void _onOfferTap() {
    _openWebPage(DashboardLinks.nfcOffer);
  }

  void _onBottomNavTap(int index) {
    setState(() => _bottomNavIndex = index);
    // TODO: swap body content or navigate based on index.
  }

  Future<void> _logout() async {
    await AuthPrefs.logout();
    if (context.mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const OnboardingScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final userName = _profile?.name ?? 'Loading...';
    final userImage = _profile?.imageUrl;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        await _onWillPop();
      },
      child: Scaffold(
        key: _scaffoldKey,
        appBar: AppBar(
          backgroundColor: GetUsColors.accent,
          foregroundColor: Colors.white,
          titleSpacing: 0,
          title: Row(
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor: Colors.white24,
                backgroundImage:
                    userImage != null ? NetworkImage(userImage) : null,
                child: userImage == null
                    ? const Icon(Icons.person, size: 18, color: Colors.white)
                    : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  userName,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),

        // ---------------- Side drawer ----------------
        drawer: Drawer(
          child: SafeArea(
            child: Column(
              children: [
                UserAccountsDrawerHeader(
                  decoration: const BoxDecoration(color: Color(0xFF1D6FE0)),
                  currentAccountPicture: CircleAvatar(
                    backgroundColor: Colors.white,
                    backgroundImage:
                        userImage != null ? NetworkImage(userImage) : null,
                    child: userImage == null
                        ? const Icon(Icons.person,
                            size: 36, color: Color(0xFF1D6FE0))
                        : null,
                  ),
                  accountName: Text(
                    userName,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  accountEmail: null,
                ),
                ListTile(
                  leading: const Icon(Icons.dashboard_outlined),
                  title: const Text('Dashboard'),
                  onTap: () => Navigator.of(context).pop(),
                ),
                ListTile(
                  leading: const Icon(Icons.event_available_outlined),
                  title: const Text('Appointments'),
                  onTap: () {
                    Navigator.of(context).pop();
                    _openWebPage(DashboardLinks.appointments);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.help_outline),
                  title: const Text('Enquiry'),
                  onTap: () {
                    Navigator.of(context).pop();
                    _openWebPage(DashboardLinks.enquiry);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.person_outline),
                  title: const Text('Profile'),
                  onTap: () => Navigator.of(context).pop(),
                ),
                const Spacer(),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.logout, color: Colors.red),
                  title: const Text('Logout', style: TextStyle(color: Colors.red)),
                  onTap: _logout,
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),

        // ---------------- Body (includes the bottom nav) ----------------

        body: Container(
          decoration: const BoxDecoration(
            gradient: GetUsColors.backgroundGradient,
          ),
          child: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Row 1: 4 quick-action icons — each opens its
                        // PHP page via WebViewScreen.
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _QuickActionIcon(
                              icon: Icons.card_membership,
                              label: 'V card',
                              onPress: () =>
                                  _openWebPage(DashboardLinks.vCard),
                            ),
                            _QuickActionIcon(
                              icon: Icons.public,
                              label: 'Mini Web',
                              onPress: () =>
                                  _openWebPage(DashboardLinks.miniWeb),
                            ),
                            _QuickActionIcon(
                              icon: Icons.analytics,
                              label: 'Analytics',
                              onPress: () =>
                                  _openWebPage(DashboardLinks.analytics),
                            ),
                            _QuickActionIcon(
                              icon: Icons.settings_outlined,
                              label: 'Settings',
                              onPress: () =>
                                  _openWebPage(DashboardLinks.settings),
                            ),
                          ],
                        ),

                        const SizedBox(height: 60),

                        // Column 2: NFC offer ad card
                        _AdCard(
                          icon: Icons.nfc,
                          title: 'NFC members offer',
                          subtitle: "Tap to view",
                          background: GetUsColors.accent,
                          foreground: Colors.white,
                          onPress: _onOfferTap,
                        ),

                        const SizedBox(height: 16),

                        // Column 3: 2 icons in a row — each opens its
                        // PHP page via WebViewScreen.
                        Row(
                          children: [
                            Expanded(
                              child: _FeatureTile(
                                icon: Icons.event_available_outlined,
                                label: 'Appointments',
                                onPress: () => _openWebPage(
                                    DashboardLinks.appointments),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _FeatureTile(
                                icon: Icons.help_outline,
                                label: 'Enquiry',
                                onPress: () =>
                                    _openWebPage(DashboardLinks.enquiry),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 16),

                        // Column 4: second ad card
                        _AdCard(
                          icon: Icons.card_giftcard_outlined,
                          title: 'Tap and earn',
                          subtitle: 'Tap to earn rewards',
                          background: GetUsColors.accentSoft,
                          foreground: GetUsColors.accentDark,
                          onPress: () =>
                              _openWebPage(DashboardLinks.referAndEarn),
                        ),
                      ],
                    ),
                  ),
                ),

                // ---------------- Bottom navigation ----------------
                // Left as local tab-switching (not web navigation) —
                // only the icons and cards above were requested to open
                // PHP pages.
                BottomNavigationBar(
                  currentIndex: _bottomNavIndex,
                  onTap: _onBottomNavTap,
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  selectedItemColor: GetUsColors.accent,
                  unselectedItemColor: Colors.grey,
                  type: BottomNavigationBarType.fixed,
                  items: const [
                    BottomNavigationBarItem(
                      icon: Icon(Icons.help_outline),
                      label: 'Enquiry',
                    ),
                    BottomNavigationBarItem(
                      icon: Icon(Icons.dashboard_outlined),
                      label: 'Dashboard',
                    ),
                    BottomNavigationBarItem(
                      icon: Icon(Icons.event_available_outlined),
                      label: 'Appointments',
                    ),
                    BottomNavigationBarItem(
                      icon: Icon(Icons.person_outline),
                      label: 'Profile',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Small icon + label used in the top 4-icon quick-action row.
class _QuickActionIcon extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPress;

  const _QuickActionIcon({
    required this.icon,
    required this.label,
    required this.onPress,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPress,
      borderRadius: BorderRadius.circular(14),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: GetUsColors.accentSoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, size: 24, color: GetUsColors.accent),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: Colors.grey),
          ),
        ],
      ),
    );
  }
}

/// Full-width tappable ad/promo card used for the NFC offer and
/// "Refer and earn" sections.
class _AdCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color background;
  final Color foreground;
  final VoidCallback onPress;

  const _AdCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.background,
    required this.foreground,
    required this.onPress,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPress,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(icon, size: 28, color: foreground),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: foreground,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: foreground.withOpacity(0.85),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: foreground),
          ],
        ),
      ),
    );
  }
}

/// Two-up feature tile used for Appointments / Enquiry row.
class _FeatureTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPress;

  const _FeatureTile({
    required this.icon,
    required this.label,
    required this.onPress,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPress,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: GetUsColors.accentSoft,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Icon(icon, size: 26, color: GetUsColors.accent),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: GetUsColors.accentDark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}