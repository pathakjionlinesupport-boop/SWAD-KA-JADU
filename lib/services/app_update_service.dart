import 'dart:async';
import 'dart:io';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Checks GitHub Releases for a newer signed APK and hands it to Android's
/// package installer. Android still requires the user to confirm installation.
class AppUpdateService with WidgetsBindingObserver {
  AppUpdateService._();

  static final AppUpdateService instance = AppUpdateService._();
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  static const String _latestReleaseUrl =
      'https://api.github.com/repos/pathakjionlinesupport-boop/SWAD-KA-JADU/releases/latest';
  static const String _apkAssetName = 'app-release.apk';

  Timer? _pollTimer;
  bool _started = false;
  bool _checking = false;
  bool _downloading = false;
  int? _lastPromptedBuild;

  void start() {
    if (_started) return;
    _started = true;
    WidgetsBinding.instance.addObserver(this);
    unawaited(checkForUpdate());
    _pollTimer = Timer.periodic(
      const Duration(minutes: 5),
      (_) => unawaited(checkForUpdate()),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(checkForUpdate());
    }
  }

  Future<void> checkForUpdate() async {
    if (_checking || _downloading) return;
    _checking = true;
    try {
      final info = await PackageInfo.fromPlatform();
      final currentBuild = int.tryParse(info.buildNumber) ?? 0;
      final response = await http.get(
        Uri.parse(_latestReleaseUrl),
        headers: const {
          'Accept': 'application/vnd.github+json',
          'X-GitHub-Api-Version': '2022-11-28',
          'User-Agent': 'SWAD-KA-JADU-Android-App',
        },
      ).timeout(const Duration(seconds: 20));

      if (response.statusCode != 200) return;
      final release = jsonDecode(response.body) as Map<String, dynamic>;
      final tag = (release['tag_name'] ?? '').toString();
      final match = RegExp(r'(\d+)$').firstMatch(tag);
      final latestBuild = int.tryParse(match?.group(1) ?? '') ?? 0;
      if (latestBuild <= currentBuild || latestBuild == _lastPromptedBuild) {
        return;
      }

      final assets = (release['assets'] as List<dynamic>? ?? const []);
      Map<String, dynamic>? apk;
      for (final item in assets) {
        if (item is Map<String, dynamic> &&
            item['name'] == _apkAssetName) {
          apk = item;
          break;
        }
      }
      final downloadUrl = apk?['browser_download_url']?.toString();
      if (downloadUrl == null || downloadUrl.isEmpty) return;

      final context = navigatorKey.currentContext;
      if (context == null || !context.mounted) return;
      _lastPromptedBuild = latestBuild;
      final shouldUpdate = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          title: const Text('नया अपडेट उपलब्ध है'),
          content: Text(
            'SWAD KA JADU का नया संस्करण उपलब्ध है।\n'
            'मौजूदा बिल्ड: $currentBuild\n'
            'नया बिल्ड: $latestBuild\n\n'
            'अपडेट डाउनलोड करके इंस्टॉल करें। आपका मौजूदा ऐप और डेटा बना रहेगा।',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('अभी नहीं'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('अपडेट करें'),
            ),
          ],
        ),
      );

      if (shouldUpdate == true) {
        await _downloadAndInstall(downloadUrl, latestBuild);
      }
    } catch (_) {
      // Update checks are best-effort and must never block normal app use.
    } finally {
      _checking = false;
    }
  }

  Future<void> _downloadAndInstall(String url, int buildNumber) async {
    _downloading = true;
    final context = navigatorKey.currentContext;
    if (context == null || !context.mounted) {
      _downloading = false;
      return;
    }

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 20),
            Expanded(child: Text('अपडेट डाउनलोड हो रहा है...')),
          ],
        ),
      ),
    );

    try {
      final response = await http.get(Uri.parse(url)).timeout(
            const Duration(minutes: 3),
          );
      if (response.statusCode != 200 || response.bodyBytes.isEmpty) {
        throw HttpException('APK डाउनलोड नहीं हो पाया।');
      }

      final file = File(
        '${Directory.systemTemp.path}/swad-ka-jadu-update-$buildNumber.apk',
      );
      await file.writeAsBytes(response.bodyBytes, flush: true);

      final activeContext = navigatorKey.currentContext;
      if (activeContext != null && activeContext.mounted) {
        Navigator.of(activeContext, rootNavigator: true).pop();
      }

      final result = await OpenFilex.open(
        file.path,
        type: 'application/vnd.android.package-archive',
      );
      if (result.type != ResultType.done) {
        _showMessage(
          'Android इंस्टॉलर नहीं खुला: ${result.message}. '
          'फोन की सेटिंग में इस ऐप के लिए “Install unknown apps” अनुमति चालू करें।',
        );
      }
    } catch (error) {
      final activeContext = navigatorKey.currentContext;
      if (activeContext != null && activeContext.mounted) {
        Navigator.of(activeContext, rootNavigator: true).pop();
      }
      _showMessage('अपडेट नहीं हो पाया: $error');
    } finally {
      _downloading = false;
    }
  }

  void _showMessage(String message) {
    final context = navigatorKey.currentContext;
    if (context == null || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 6)),
    );
  }

  void dispose() {
    _pollTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
  }
}
).firstMatch(tag);
      final latestBuild = int.tryParse(match?.group(1) ?? '') ?? 0;
      if (latestBuild <= currentBuild || latestBuild == _lastPromptedBuild) {
        return;
      }

      final assets = (release['assets'] as List<dynamic>? ?? const []);
      Map<String, dynamic>? apk;
      for (final item in assets) {
        if (item is Map<String, dynamic> &&
            item['name'] == _apkAssetName) {
          apk = item;
          break;
        }
      }
      final downloadUrl = apk?['browser_download_url']?.toString();
      if (downloadUrl == null || downloadUrl.isEmpty) return;

      final context = navigatorKey.currentContext;
      if (context == null || !context.mounted) return;
      _lastPromptedBuild = latestBuild;
      final shouldUpdate = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          title: const Text('नया अपडेट उपलब्ध है'),
          content: Text(
            'SWAD KA JADU का नया संस्करण उपलब्ध है।\\n'
            'मौजूदा बिल्ड: $currentBuild\\n'
            'नया बिल्ड: $latestBuild\\n\\n'
            'अपडेट डाउनलोड करके इंस्टॉल करें। आपका मौजूदा ऐप और डेटा बना रहेगा।',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('अभी नहीं'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('अपडेट करें'),
            ),
          ],
        ),
      );

      if (shouldUpdate == true) {
        await _downloadAndInstall(downloadUrl, latestBuild);
      }
    } catch (_) {
      // Update checks are best-effort and must never block normal app use.
    } finally {
      _checking = false;
    }
  }

  Future<void> _downloadAndInstall(String url, int buildNumber) async {
    _downloading = true;
    final context = navigatorKey.currentContext;
    if (context == null || !context.mounted) {
      _downloading = false;
      return;
    }

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 20),
            Expanded(child: Text('अपडेट डाउनलोड हो रहा है...')),
          ],
        ),
      ),
    );

    try {
      final response = await http.get(Uri.parse(url)).timeout(
            const Duration(minutes: 3),
          );
      if (response.statusCode != 200 || response.bodyBytes.isEmpty) {
        throw HttpException('APK डाउनलोड नहीं हो पाया।');
      }

      final file = File(
        '${Directory.systemTemp.path}/swad-ka-jadu-update-$buildNumber.apk',
      );
      await file.writeAsBytes(response.bodyBytes, flush: true);

      final activeContext = navigatorKey.currentContext;
      if (activeContext != null && activeContext.mounted) {
        Navigator.of(activeContext, rootNavigator: true).pop();
      }

      final result = await OpenFilex.open(
        file.path,
        type: 'application/vnd.android.package-archive',
      );
      if (result.type != ResultType.done) {
        _showMessage(
          'Android इंस्टॉलर नहीं खुला: ${result.message}. '
          'फोन की सेटिंग में इस ऐप के लिए “Install unknown apps” अनुमति चालू करें।',
        );
      }
    } catch (error) {
      final activeContext = navigatorKey.currentContext;
      if (activeContext != null && activeContext.mounted) {
        Navigator.of(activeContext, rootNavigator: true).pop();
      }
      _showMessage('अपडेट नहीं हो पाया: $error');
    } finally {
      _downloading = false;
    }
  }

  void _showMessage(String message) {
    final context = navigatorKey.currentContext;
    if (context == null || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 6)),
    );
  }

  void dispose() {
    _pollTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
  }
}
