import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import '../utils/service_localization.dart';

/// Checks GitHub Releases and resumes interrupted APK downloads.
class AppUpdateService with WidgetsBindingObserver {
  AppUpdateService._();

  static final AppUpdateService instance = AppUpdateService._();
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  // Pick the highest numbered build, not GitHub's /releases/latest pointer.
  // Concurrent workflow runs can otherwise leave an older build marked latest.
  static const String _releasesUrl =
      'https://api.github.com/repos/pathakjionlinesupport-boop/SWAD-KA-JADU/releases?per_page=100';
  static const String _apkAssetName = 'app-release.apk';

  Timer? _pollTimer;
  bool _started = false;
  bool _checking = false;
  bool _downloading = false;
  int? _lastPromptedBuild;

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
      // A previous partial download is picked up by the normal update check.
      unawaited(checkForUpdate());
    }
  }

  Future<void> checkForUpdate({bool manual = false}) async {
    if (_isPlayStoreBuild) {
      if (manual) _showMessage('Play Store से ऐप अपडेट करें।');
      return;
    }
    if (_checking || _downloading) {
      if (manual) _showMessage('अपडेट की जाँच या डाउनलोड पहले से चल रहा है।');
      return;
    }
    _checking = true;
    try {
      final info = await PackageInfo.fromPlatform();
      final currentBuild = int.tryParse(info.buildNumber) ?? 0;
      final response = await http.get(
        Uri.parse(_releasesUrl),
        headers: const {
          'Accept': 'application/vnd.github+json',
          'X-GitHub-Api-Version': '2022-11-28',
          'User-Agent': 'SWAD-KA-JADU-Android-App',
        },
      ).timeout(const Duration(seconds: 20));

      if (response.statusCode != 200) {
        if (manual) _showMessage('अपडेट की जाँच अभी उपलब्ध नहीं है। बाद में प्रयास करें।');
        return;
      }
      final releases = jsonDecode(response.body) as List<dynamic>;
      Map<String, dynamic>? release;
      var latestBuild = 0;
      for (final item in releases) {
        if (item is! Map<String, dynamic> ||
            item['draft'] == true ||
            item['prerelease'] == true) {
          continue;
        }
        final tag = (item['tag_name'] ?? '').toString();
        final match = RegExp(r'^app-build-(\d+)$').firstMatch(tag);
        final build = int.tryParse(match?.group(1) ?? '') ?? 0;
        final assets = item['assets'] as List<dynamic>? ?? const [];
        final hasApk = assets.any((asset) =>
            asset is Map<String, dynamic> && asset['name'] == _apkAssetName);
        if (hasApk && build > latestBuild) {
          latestBuild = build;
          release = item;
        }
      }
      final selectedRelease = release;
      if (latestBuild <= 0 || selectedRelease == null) {
        if (manual) _showMessage('नए संस्करण की जानकारी नहीं मिली।');
        return;
      }
      if (latestBuild <= currentBuild) {
        if (manual) _showMessage('कोई नया अपडेट उपलब्ध नहीं है।');
        return;
      }
      if (!manual && latestBuild == _lastPromptedBuild) return;

      final assets = selectedRelease['assets'] as List<dynamic>? ?? const [];
      Map<String, dynamic>? apk;
      for (final item in assets) {
        if (item is Map<String, dynamic> && item['name'] == _apkAssetName) {
          apk = item;
          break;
        }
      }
      final downloadUrl = apk?['browser_download_url']?.toString();
      if (downloadUrl == null || downloadUrl.isEmpty) {
        if (manual) _showMessage('नए अपडेट की APK अभी उपलब्ध नहीं है।');
        return;
      }

      // If the app was closed during a previous download, continue it
      // automatically on the next launch without asking the user again.
      final updateDirectory = await _updateDirectory();
      final partialApk = File(
        '${updateDirectory.path}/swad-ka-jadu-update-$latestBuild.apk',
      );
      if (await partialApk.exists() && await partialApk.length() > 0) {
        await _downloadAndInstall(downloadUrl, latestBuild, apk?['size'] as int?);
        return;
      }

      final context = navigatorKey.currentContext;
      if (context == null || !context.mounted) return;
      _lastPromptedBuild = latestBuild;
      final shouldUpdate = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          title: Text(serviceText(context, 'नया अपडेट उपलब्ध है')),
          content: Text(
            '${serviceText(context, 'SEVA SANGAM का नया संस्करण उपलब्ध है।')}\n'
            '${serviceText(context, 'मौजूदा बिल्ड:')} $currentBuild\n'
            '${serviceText(context, 'नया बिल्ड:')} $latestBuild\n\n'
            '${serviceText(context, 'अपडेट डाउनलोड करके इंस्टॉल करें। आपका मौजूदा ऐप और डेटा बना रहेगा।')}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(serviceText(context, 'अभी नहीं')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(serviceText(context, 'अपडेट करें')),
            ),
          ],
        ),
      );

      if (shouldUpdate == true) {
        await _downloadAndInstall(downloadUrl, latestBuild, apk?['size'] as int?);
      }
    } catch (_) {
      // Automatic checks must never interrupt normal app use.
      if (manual) _showMessage('अपडेट की जाँच असफल हुई। इंटरनेट जाँचकर दोबारा प्रयास करें।');
    } finally {
      _checking = false;
    }
  }

  Future<Directory> _updateDirectory() async {
    final root = await getApplicationSupportDirectory();
    final directory = Directory('${root.path}/swad_updates');
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    return directory;
  }

  Future<void> _downloadAndInstall(String url, int buildNumber, [int? assetSize]) async {
    _downloading = true;
    final context = navigatorKey.currentContext;
    if (context == null || !context.mounted) {
      _downloading = false;
      return;
    }

    final progressBytes = ValueNotifier<int>(0);
    var expectedBytes = 0;
    var progressDialogOpen = true;
    unawaited(showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: AlertDialog(
          title: Text(serviceText(context, 'अपडेट डाउनलोड हो रहा है')),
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
                  Text(serviceText(context, 'नेट बंद होने पर डाउनलोड सुरक्षित रहेगा और दोबारा यहीं से शुरू होगा।')),
                ],
              );
            },
          ),
        ),
      ),
    ));

    try {
      final directory = await _updateDirectory();
      final file = File('${directory.path}/swad-ka-jadu-update-$buildNumber.apk');
      final client = http.Client();
      try {
        var existingBytes = await file.exists() ? await file.length() : 0;
        progressBytes.value = existingBytes;

        // A complete cached APK must not be requested with an invalid Range.
        if (assetSize != null && assetSize > 0 && existingBytes > assetSize) {
          await file.writeAsBytes(const <int>[], flush: true);
          existingBytes = 0;
        }
        if (assetSize != null && assetSize >= 1024 * 1024 && existingBytes == assetSize) {
          expectedBytes = assetSize;
        } else {
        final request = http.Request('GET', Uri.parse(url));
        request.headers['User-Agent'] = 'SWAD-KA-JADU-Android-App';
        if (existingBytes > 0) {
          request.headers['Range'] = 'bytes=$existingBytes-';
        }

        final response = await client.send(request).timeout(
          const Duration(seconds: 60),
        );

        // A 206 response confirms the server resumed at the requested offset.
        // If the server ignores Range and returns 200, safely restart this file.
        if (response.statusCode == 206) {
          final range = response.headers['content-range'];
          final match = range == null
              ? null
              : RegExp(r'bytes\s+\d+-\d+/(\d+|\*)').firstMatch(range);
          expectedBytes = int.tryParse(match?.group(1) ?? '') ?? 0;
        } else if (response.statusCode == 200) {
          existingBytes = 0;
          expectedBytes = response.contentLength ?? 0;
          await file.writeAsBytes(const <int>[], flush: true);
        } else {
          throw HttpException('Download server is currently unavailable.');
        }

        final sink = file.openWrite(mode: FileMode.append);
        try {
          await for (final chunk in response.stream.timeout(
            const Duration(seconds: 90),
          )) {
            sink.add(chunk);
            existingBytes += chunk.length;
            progressBytes.value = existingBytes;
          }
          await sink.flush();
        } finally {
          await sink.close();
        }

        }
        if (expectedBytes == 0) {
          expectedBytes = existingBytes;
        }
        if (existingBytes < 1024 * 1024 || existingBytes != expectedBytes) {
          throw const HttpException(
            'डाउनलोड अभी पूरा नहीं हुआ। इंटरनेट आने पर दोबारा प्रयास करें।',
          );
        }
      } finally {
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
        _showMessage(
          'The download is complete, but the Android installer did not open. Check the phone permissions.',
        );
      }
    } catch (_) {
      // Never delete the .part APK: the next attempt resumes using HTTP Range.
      if (progressDialogOpen) {
        final activeContext = navigatorKey.currentContext;
        if (activeContext != null && activeContext.mounted) {
          Navigator.of(activeContext, rootNavigator: true).pop();
        }
      }
      _showMessage(
        'A network or server interruption occurred. The download is saved and can resume when the connection returns.',
      );
    } finally {
      progressBytes.dispose();
      _downloading = false;
    }
  }

  void _showMessage(String message) {
    final context = navigatorKey.currentContext;
    if (context == null || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(serviceText(context, message)), duration: const Duration(seconds: 6)),
    );
  }

  void dispose() {
    _pollTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
  }
}
