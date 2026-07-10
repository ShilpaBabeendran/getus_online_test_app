import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Represents the logged-in user's profile info, sourced from your
/// PHP website's existing HTML profile page (no JSON API required).
///
/// Since your PHP backend doesn't expose an API, this uses a hidden
/// WebView to load the real profile page (same session cookie the
/// visible WebViewScreen already uses), then runs a small snippet of
/// JavaScript inside that page to pull the pieces we need straight out
/// of the rendered HTML. This is the exact same technique your
/// SplashScreen already uses for check_session.php — just extended to
/// pull structured fields instead of a single LOGGED_IN/LOGGED_OUT flag.
class UserProfile {
  final String name;
  final String? imageUrl;

  const UserProfile({
    required this.name,
    this.imageUrl,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      name: json['name'] as String? ?? 'User',
      imageUrl: json['profile_image'] as String?,
    );
  }

  //----------------------------------------------------------
  // Fetch — loads the real profile page in a hidden WebView and
  // scrapes name + image straight out of the HTML via JS.
  //
  // IMPORTANT: the CSS selectors below ("#profile-name",
  // "#profile-photo") are PLACEHOLDERS. Open your profile page's
  // HTML source (e.g. view-source:https://getus.online/profile) and
  // replace them with whatever element actually contains the user's
  // name and photo on that page — e.g. a specific <span class="...">
  // or <img id="..."> tag.
  //----------------------------------------------------------

  static const String profileUrl = "https://getus.online/profile";

  static Future<UserProfile> fetch() async {
    final completer = Completer<UserProfile>();

    late final WebViewController controller;
    controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (url) async {
            if (completer.isCompleted) return;

            try {
              // Adjust these selectors ("#profile-name",
              // "#profile-photo") to match your actual profile
              // page's HTML structure.
              const script = r'''
                (function() {
                  function textOf(sel) {
                    var el = document.querySelector(sel);
                    return el ? el.innerText.trim() : "";
                  }
                  function srcOf(sel) {
                    var el = document.querySelector(sel);
                    return el ? el.src : "";
                  }
                  var name = textOf("#profile-name");
                  var image = srcOf("#profile-photo");
                  return JSON.stringify({ name: name, profile_image: image });
                })();
              ''';

              final result =
                  await controller.runJavaScriptReturningResult(script);

              // Some platforms wrap the returned JSON string in extra
              // quotes and escape inner quotes — normalize before
              // decoding.
              var raw = result.toString();
              if (raw.startsWith('"') && raw.endsWith('"')) {
                raw = raw.substring(1, raw.length - 1);
              }
              raw = raw.replaceAll(r'\"', '"');

              final data = jsonDecode(raw) as Map<String, dynamic>;

              final name = (data['name'] as String?)?.trim();
              final image = (data['profile_image'] as String?)?.trim();

              debugPrint("UserProfile.fetch() scraped: $data");

              completer.complete(
                UserProfile(
                  name: (name == null || name.isEmpty) ? 'User' : name,
                  imageUrl: (image == null || image.isEmpty) ? null : image,
                ),
              );
            } catch (e) {
              debugPrint("UserProfile.fetch() JS read failed: $e");
              completer.complete(
                const UserProfile(name: 'User', imageUrl: null),
              );
            }
          },
          onWebResourceError: (_) {
            // Network failure, not logged in, server down, etc. ->
            // fall back to a safe placeholder rather than throwing.
            if (!completer.isCompleted) {
              completer.complete(
                const UserProfile(name: 'User', imageUrl: null),
              );
            }
          },
        ),
      )
      ..loadRequest(Uri.parse(profileUrl));

    // Safety timeout in case the page hangs or never fires
    // onPageFinished (no internet, slow server, etc).
    return completer.future.timeout(
      const Duration(seconds: 8),
      onTimeout: () => const UserProfile(name: 'User', imageUrl: null),
    );
  }
}