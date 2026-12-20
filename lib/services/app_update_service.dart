import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Checks GitHub Releases and opens Android's installer for a signed update.
/// Android always asks the user to confirm the installation.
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

  // The existing GitHub APK updater remains active for direct APK builds.
  // Google Play builds disable only this sideload-update entry point because
  // Play-distributed apps must receive updates through Google Play.
  static const bool _isPlayStoreBuild =
      String.fromEnvironment('APP_DISTRIBUTION', defaultValue: 'apk') == 'play';

  void start() {
    if (_isPlayStoreBuild || _started) return;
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

      final assets = release['assets'] as List<dynamic>? ?? const [];
      Map<String, dynamic>? apk;
      for (final item in assets) {
        if (item is Map<String, dynamic> && item['name'] == _apkAssetName) {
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
      // Update checks must never block normal app use.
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

    final progressBytes = ValueNotifier<int>(0);
    var expectedBytes = 0;
    unawaited(
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => AlertDialog(
          title: const Text('अपडेट डाउनलोड हो रहा है'),
          content: ValueListenableBuilder<int>(
            valueListenable: progressBytes,
            builder: (context, received, _) {
              final hasLength = expectedBytes > 0;
              final progress = hasLength
                  ? (received / expectedBytes).clamp(0.0, 1.0)
                  : null;
              final receivedMb = (received / (1024 * 1024)).toStringAsFixed(1);
              final totalMb = hasLength
                  ? (expectedBytes / (1024 * 1024)).toStringAsFixed(1)
                  : '...';
              final percent = hasLength
                  ? '\n${(progress! * 100).toStringAsFixed(0)}%'
                  : '';
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LinearProgressIndicator(value: progress),
                  const SizedBox(height: 12),
                  Text('$receivedMb MB / $totalMb MB$percent'),
                  const SizedBox(height: 6),
                  const Text('कृपया इंटरनेट चालू रखें और ऐप बंद न करें।'),
                ],
              );
            },
          ),
        ),
      ),
    );
    var progressDialogOpen = true;

    try {
      final client = http.Client();
      final file = File('${Directory.systemTemp.path}/swad-ka-jadu-update-$buildNumber.apk');
      IOSink? sink;
      var receivedBytes = 0;
      try {
        final request = http.Request('GET', Uri.parse(url));
        request.headers['User-Agent'] = 'SWAD-KA-JADU-Android-App';
        final streamedResponse = await client.send(request).timeout(
          const Duration(seconds: 60),
        );
        if (streamedResponse.statusCode != 200) {
          throw HttpException('APK सर्वर से डाउनलोड नहीं हो पाया। स्थिति: ${streamedResponse.statusCode}');
        }
        expectedBytes = streamedResponse.contentLength ?? 0;
        sink = file.openWrite();
        await for (final chunk in streamedResponse.stream.timeout(
          const Duration(seconds: 90),
        )) {
          sink.add(chunk);
          receivedBytes += chunk.length;
          progressBytes.value = receivedBytes;
        }
        await sink.flush();
        await sink.close();
        sink = null;
        if (receivedBytes < 1024 * 1024 ||
            (expectedBytes > 0 && receivedBytes != expectedBytes)) {
          throw const HttpException('डाउनलोड अधूरा है। कृपया इंटरनेट जाँचकर दोबारा प्रयास करें।');
        }
      } finally {
        await sink?.close();
        client.close();
      }

      final activeContext = navigatorKey.currentContext;
      if (activeContext != null && activeContext.mounted) {
        Navigator.of(activeContext, rootNavigator: true).pop();
        progressDialogOpen = false;
      }

      final result = await OpenFilex.open(
        file.path,
        type: 'application/vnd.android.package-archive',
      );
      if (result.type != ResultType.done) {
        final openMessage = result.message;
        _showMessage(
          'Android इंस्टॉलर नहीं खुला: $openMessage. '
          'फोन की सेटिंग में इस ऐप के लिए “Install unknown apps” अनुमति चालू करें।',
        );
      }
    } catch (error) {
      final partialFile = File('${Directory.systemTemp.path}/swad-ka-jadu-update-$buildNumber.apk');
      if (await partialFile.exists()) {
        await partialFile.delete();
      }
      if (progressDialogOpen) {
        final activeContext = navigatorKey.currentContext;
        if (activeContext != null && activeContext.mounted) {
          Navigator.of(activeContext, rootNavigator: true).pop();
        }
      }
      _showMessage('अपडेट नहीं हो पाया: $error');
    } finally {
      progressBytes.dispose();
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
