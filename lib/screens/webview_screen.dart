import 'dart:async';
import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../auth/auth_prefer.dart';
import '../dashboard/dashboardscreen.dart';
import '../screens/homescreen.dart';

class WebViewScreen extends StatefulWidget {
  final String initialUrl;
  final bool checkDashboardRedirect;

  const WebViewScreen({
    super.key,
    required this.initialUrl,
    this.checkDashboardRedirect = false,
  });

  @override
  State<WebViewScreen> createState() => _WebViewScreenState();
}

class _WebViewScreenState extends State<WebViewScreen> {
  // WebView

  late final WebViewController controller;

  // Deep Link

  final AppLinks _appLinks = AppLinks();

  StreamSubscription<Uri>? _linkSubscription;

  // UI

  bool isLoading = true;
  int progress = 0;

  // Prevent double-navigation if onNavigationRequest fires
  // more than once for the same successful redirect.

  bool _handledDashboardRedirect = false;
  bool _handledLogout = false;

  // Init

  @override
  void initState() {
    super.initState();
    _initializeWebView();
    _initializeDeepLinks();
  }

  // Helpers — tolerant host/path matching

  // Matches "getus.online" and "www.getus.online".
  bool _isGetUsHost(String host) {
    return host == "getus.online" || host == "www.getus.online";
  }

  // Matches "/dashboard", "/dashboard/", "/dashboard.php",
  // ignores any query string (e.g. "?welcome=1").

  bool _isDashboardPath(String path) {
    final normalized = path.endsWith("/") && path.length > 1
        ? path.substring(0, path.length - 1)
        : path;
    return normalized == "/dashboard" || normalized == "/dashboard.php";
  }

  // Matches "/logout", "/logout/", "/logout.php",
  // ignores any query string.
  bool _isLogoutPath(String path) {
    final normalized = path.endsWith("/") && path.length > 1
        ? path.substring(0, path.length - 1)
        : path;
    return normalized == "/logout" || normalized == "/logout.php";
  }

  //----------------------------------------------------
  // WebView
  //----------------------------------------------------

  void _initializeWebView() {
    controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..setNavigationDelegate(
        NavigationDelegate(
          //------------------------------------------------
          // Page Started
          //------------------------------------------------

          onPageStarted: (url) {
            if (!mounted) return;
            setState(() {
              isLoading = true;
              progress = 0;
            });
          },

          //------------------------------------------------
          // Loading Progress
          //------------------------------------------------

          onProgress: (value) {
            if (!mounted) return;
            setState(() {
              progress = value;
            });
          },

          //---------------------------- Page Finished
        

          onPageFinished: (url) async {
            if (!mounted) return;

            setState(() {
              isLoading = false;
            });

            debugPrint("Loaded : $url");

            final uri = Uri.tryParse(url);
            if (uri == null) return;

            //------------------------------------------------
            // LOGOUT PAGE
            // Tolerant matching — avoids false positives from URLs
            // like "/admin/logout-history".
            //------------------------------------------------

            final isLogoutPage =
                _isGetUsHost(uri.host) && _isLogoutPath(uri.path);

            if (isLogoutPage && !_handledLogout) {
              _handledLogout = true;

              await AuthPrefs.logout();

              if (!mounted) return;

              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(
                  builder: (_) => const OnboardingScreen(),
                ),
                (_) => false,
              );
            }
          },

          //---------------------- Navigation Request
          

          onNavigationRequest: (request) {
            debugPrint(request.url);

            final uri = Uri.tryParse(request.url);

            final isDashboardRequest = uri != null &&
                _isGetUsHost(uri.host) &&
                _isDashboardPath(uri.path);

            if (isDashboardRequest) {
              if (widget.checkDashboardRedirect &&
                  !_handledDashboardRedirect) {
                _handledDashboardRedirect = true;
                _goToFlutterDashboard();
              }

              // Whether it's the Sign In flow (handled above) or the
              // Get Started flow (checkDashboardRedirect == false),
              // the PHP dashboard page itself must never load.
              return NavigationDecision.prevent;
            }

            return NavigationDecision.navigate;
          },

          //------------------------------------------------
          // Error
          //------------------------------------------------

          onWebResourceError: (error) {
            if (!mounted) return;

            // Only surface errors for the main page itself failing to
            // load. Sub-resource failures (blocked trackers, ads,
            // analytics scripts, ORB-blocked cross-origin resources,
            // etc.) are common and harmless — don't alarm the user
            // with a snackbar for those.
            if (error.isForMainFrame == false) {
              debugPrint(
                "Ignored sub-resource error: ${error.description}",
              );
              return;
            }

            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(error.description)),
            );
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.initialUrl));
  }

  //----------------------------------------------------
  // Blocks the PHP dashboard from ever loading and instead
  // navigates straight to the native Flutter DashboardScreen.
  // Only called from the Sign In flow (checkDashboardRedirect ==
  // true) — see onNavigationRequest above.
  //----------------------------------------------------

  Future<void> _goToFlutterDashboard() async {
    // AuthPrefs.setLoggedIn only stores a bool flag — no dashboard
    // URL is stored, by design (see AuthGate/AuthPrefs discussion).
    await AuthPrefs.setLoggedIn(true);

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => const DashboardApp(),
      ),
      (_) => false,
    );
  }

  //----------------------------------------------------
  // Deep Links
  //----------------------------------------------------

  Future<void> _initializeDeepLinks() async {
    try {
      final initialUri = await _appLinks.getInitialLink();

      if (initialUri != null) {
        controller.loadRequest(initialUri);
      }
    } catch (_) {}

    _linkSubscription = _appLinks.uriLinkStream.listen(
      (uri) {
        controller.loadRequest(uri);
      },
      onError: (_) {},
    );
  }

  //----------------------------------------------------
  // Handle Back Button
  //----------------------------------------------------

  Future<bool> _handleBackPressed() async {
    // If the website itself has history (e.g. user navigated a few
    // pages deep on getus.online), go back within the site first.
    if (await controller.canGoBack()) {
      await controller.goBack();
      return false; // stay on this WebViewScreen
    }

    // No more website history left -> this WebViewScreen has nothing
    // more to show. Pop it and reveal whatever native Flutter screen
    // (OnboardingScreen, DashboardScreen, etc.) was underneath it.
    // No double-tap confirmation here, since WebViewScreen is never
    // the app's root screen.
    return true;
  }

  //----------------------------------------------------
  // Dispose
  //----------------------------------------------------

  @override
  void dispose() {
    _linkSubscription?.cancel();
    super.dispose();
  }

  //----------------------------------------------------
  // UI
  //----------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Stack(
          children: [
            //------------------------------------------------
            // WebView
            //------------------------------------------------

            Positioned.fill(
              child: WebViewWidget(controller: controller),
            ),

            //------------------------------------------------
            // Progress Bar
            //------------------------------------------------

            if (isLoading)
              const Center(
                child: CircularProgressIndicator(),
              ),

            if (progress < 100)
              Align(
                alignment: Alignment.topCenter,
                child: LinearProgressIndicator(
                  value: progress / 100,
                  minHeight: 3,
                ),
              ),
          ],
        ),
      ),
    );
  }
}