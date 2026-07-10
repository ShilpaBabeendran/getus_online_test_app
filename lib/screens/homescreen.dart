import 'dart:async';

import 'package:flutter/material.dart';
import 'package:getus_test/dashboard/dashboardscreen.dart';
import 'package:nfc_manager/ndef_record.dart';
import 'package:nfc_manager/nfc_manager.dart';
// import 'package:nfc_manager_ndef/nfc_manager_ndef.dart';

import '../auth/auth_prefer.dart';
import 'QRscann_screen.dart';
import 'webview_screen.dart';

class GetUsColors {
  // Primary Colors
  static const Color accent = Color(0xFF1D6FE0);
  static const Color accentSoft = Color(0xFFE9F1FD);
  static const Color background = Color(0xFF0A0E1A);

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

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  // --------------------------------------Variables

  bool nfcAvailable = false;
  bool scanning = false;
  bool isLoading = false;

  //--------------------------------------- Init

  @override
  void initState() {
    super.initState();
    _checkNfcAvailability();
  }

  // ----------------------------------Check NFC

  Future<void> _checkNfcAvailability() async {
    try {
      final available = await NfcManager.instance.isAvailable();
      if (!mounted) return;
      setState(() {
        nfcAvailable = available;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        nfcAvailable = false;
      });
    }
  }

  //------------------------------------- Snackbar

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  //----------------------------------------------------------
  // QR Scanner
  //----------------------------------------------------------

  Future<void> _openQrScanner() async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const QrScannerScreen()),
    );

    if (!mounted) return;
    if (result == null || result.isEmpty) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => WebViewScreen(initialUrl: result),
      ),
    );
  }

  // -------------------------------NFC Scan

  Future<void> _startNfcScan() async {
    if (!nfcAvailable) {
      _showMessage("NFC is not available on this device.");
      return;
    }

    if (scanning) return;

    setState(() {
      scanning = true;
    });

    try {
      await NfcManager.instance.startSession(
        pollingOptions: {
          NfcPollingOption.iso14443,
        },
        onDiscovered: (NfcTag tag) async {
          // ...
        },
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          scanning = false;
        });
      }
      _showMessage("Failed to start NFC scanning.");
    }
  }

  //----------------------------------------------------------
  // Extract URL from NFC Record
  //----------------------------------------------------------

  String? _extractUrl(NdefRecord record) {
    if (record.typeNameFormat != TypeNameFormat.wellKnown) {
      return null;
    }

    if (record.type.isEmpty || record.type.first != 0x55) {
      return null;
    }

    const prefixes = [
      "",
      "http://www.",
      "https://www.",
      "http://",
      "https://",
      "tel:",
      "mailto:",
      "ftp://anonymous:anonymous@",
      "ftp://ftp.",
      "ftps://",
      "sftp://",
      "smb://",
      "nfs://",
      "ftp://",
      "dav://",
      "news:",
      "telnet://",
      "imap:",
      "rtsp://",
      "urn:",
      "pop:",
      "sip:",
      "sips:",
      "tftp:",
      "btspp://",
      "btl2cap://",
      "btgoep://",
      "tcpobex://",
      "irdaobex://",
      "file://",
      "urn:epc:id:",
      "urn:epc:tag:",
      "urn:epc:pat:",
      "urn:epc:raw:",
      "urn:epc:",
      "urn:nfc:",
    ];

    final payload = record.payload;
    if (payload.isEmpty) return null;

    final prefixIndex = payload.first;
    final prefix = prefixIndex < prefixes.length ? prefixes[prefixIndex] : "";
    final text = String.fromCharCodes(payload.sublist(1));

    return "$prefix$text";
  }

  // -----------------------------Open URL (from QR / NFC)

  void _openUrl(String url) {
    final uri = Uri.tryParse(url);

    if (uri == null || !uri.hasScheme) {
      _showMessage("Invalid URL");
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => WebViewScreen(initialUrl: uri.toString()),
      ),
    );
  }

  //----------------------------------------------------------
  // Handle QR Result
  //----------------------------------------------------------

  void _handleQrResult(String url) {
    if (url.trim().isEmpty) {
      _showMessage("QR code is empty.");
      return;
    }
    _openUrl(url.trim());
  }

  //----------------------------------------------------------
  // Get Started — always opens the PHP register page only.
  // Never checks login state, never auto-redirects to the
  // dashboard, even if a session cookie already exists.
  // (Left exactly as-is, per instructions — no changes here.)
  //----------------------------------------------------------

  void _openGetStarted() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const WebViewScreen(
          initialUrl: "https://getus.online/register",
          // Deliberately omitted (defaults to false): registering
          // should never auto-jump to the native dashboard even if
          // the PHP side already has a session cookie set.
        ),
      ),
    );
  }

  //----------------------------------------------------------
  // Sign In — checks local login flag first.
  //  - Already logged in (AuthPrefs.isLoggedIn() == true) -> skip
  //    the WebView entirely, go straight to the native dashboard.
  //  - Not logged in / new user -> open the PHP login page in the
  //    WebView. checkDashboardRedirect: true means WebViewScreen
  //    will catch the post-login redirect to /dashboard and jump
  //    to DashboardApp itself (see webview_screen.dart), instead
  //    of letting the PHP dashboard page render.
  //----------------------------------------------------------

  Future<void> _handleSignIn() async {
    if (isLoading) return;

    setState(() {
      isLoading = true;
    });

    bool alreadyLoggedIn = false;
    try {
      alreadyLoggedIn = await AuthPrefs.isLoggedIn();
    } catch (e) {
      debugPrint("AuthPrefs.isLoggedIn() check failed: $e");
      alreadyLoggedIn = false;
    }

    if (!mounted) return;

    setState(() {
      isLoading = false;
    });

    if (alreadyLoggedIn) {
      // Remembered from before -> native dashboard directly.
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const DashboardApp()),
      );
    } else {
      // Not logged in -> open PHP login page. checkDashboardRedirect
      // catches a successful login and jumps to DashboardApp.
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const WebViewScreen(
            initialUrl: "https://getus.online/login",
            checkDashboardRedirect: true,
          ),
        ),
      );
    }
  }

  //----------------------------------------------------------
  // UI
  //----------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    // back navigation

    return PopScope(
      canPop: true,
      child: Scaffold(
        floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
        floatingActionButton: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            FloatingActionButton(
              heroTag: "qr",
              onPressed: _openQrScanner,
              backgroundColor: Colors.transparent,
              child: const Icon(Icons.qr_code_scanner, color: Colors.white),
            ),
            const SizedBox(height: 15),
            FloatingActionButton(
              heroTag: "nfc",
              onPressed: scanning ? null : _startNfcScan,
              backgroundColor: Colors.transparent,
              child: scanning
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Icon(Icons.nfc, color: Colors.white),
            ),
          ],
        ),

        body: Stack(
          fit: StackFit.expand,
          children: [
            //------------------------------------------
            // Background hero image
            //------------------------------------------

            Image.asset(
              'assets/images/hero_hands.png',
              fit: BoxFit.cover,
            ),

            //------------------------------------------
            // Background gradient overlay
            //------------------------------------------

            Container(
              decoration: const BoxDecoration(
                gradient: GetUsColors.backgroundGradient,
              ),
            ),

            //------------------------------------------
            // Foreground content
            //------------------------------------------

            SafeArea(
              child: Stack(
                children: [
                  //------------------------------------------
                  // Main Content
                  //------------------------------------------

                  SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 25,
                      vertical: 20,
                    ),
                    child: Column(
                      children: [
                        const SizedBox(height: 40),

                        //--------------------------------------
                        // Logo
                        //--------------------------------------

                        Image.asset(
                          "assets/images/logo.png",
                          height: 120,
                        ),

                        const SizedBox(height: 50),

                        //--------------------------------------
                        // getus text
                        //--------------------------------------

                        Align(
                          alignment: Alignment.center,
                          child: RichText(
                            text: const TextSpan(
                              style: TextStyle(
                                fontSize: 42,
                                fontWeight: FontWeight.w800,
                                height: 1.1,
                              ),
                              children: [
                                TextSpan(
                                  text: 'get',
                                  style: TextStyle(color: Color(0xFF2E9BF0)),
                                ),
                                TextSpan(
                                  text: 'us',
                                  style: TextStyle(color: Colors.white),
                                ),
                                TextSpan(
                                  text: '.online',
                                  style: TextStyle(color: Color(0xFF9BB6CC)),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 28),

                        //--------------------------------------
                        // Get Started — opens register.php only
                        // (unchanged, per instructions)
                        //--------------------------------------

                        ElevatedButton(
                          onPressed: _openGetStarted,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1E6FE0),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(28),
                            ),
                            elevation: 0,
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Get Started',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              SizedBox(width: 8),
                              Icon(Icons.arrow_forward, size: 18),
                            ],
                          ),
                        ),

                        const SizedBox(height: 20),

                        //--------------------------------------
                        // Sign In — now actually wired to
                        // _handleSignIn(), which checks
                        // AuthPrefs.isLoggedIn() first. Previously
                        // this button skipped that check entirely
                        // and went straight to DashboardApp() no
                        // matter what — that's why PHP was never
                        // even being consulted.
                        //--------------------------------------

                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            onPressed: isLoading ? null : _handleSignIn,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: const BorderSide(color: Colors.white38),
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(28),
                              ),
                            ),
                            child: isLoading
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text(
                                    'Sign In',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                          ),
                        ),

                        const SizedBox(height: 40),

                        const Text(
                          "Powered by Cloutechs",
                          style: TextStyle(color: Color(0xFF9BB6CC)),
                        ),

                        const SizedBox(height: 30),
                      ],
                    ),
                  ),

                  //------------------------------------------
                  // Loading
                  //------------------------------------------

                  if (isLoading)
                    Container(
                      color: Colors.black26,
                      child: const Center(
                        child: CircularProgressIndicator(),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}