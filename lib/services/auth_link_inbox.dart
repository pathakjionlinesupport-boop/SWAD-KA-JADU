import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';

/// Captures Firebase email sign-in links even when the login screen is not
/// mounted yet (for example, when Android cold-starts the app from an email).
class AuthLinkInbox {
  AuthLinkInbox._();

  static final instance = AuthLinkInbox._();

  final StreamController<Uri> _controller =
      StreamController<Uri>.broadcast();
  final AppLinks _appLinks = AppLinks();
  StreamSubscription<Uri>? _sourceSubscription;
  Uri? _pending;
  bool _initialized = false;

  Stream<Uri> get links => _controller.stream;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    _sourceSubscription = _appLinks.uriLinkStream.listen(
      _dispatch,
      onError: (Object error) =>
          debugPrint('App authentication link stream error: $error'),
    );

    try {
      final initialLink = await _appLinks.getInitialLink();
      if (initialLink != null) _dispatch(initialLink);
    } catch (error) {
      debugPrint('Initial app authentication link error: $error');
    }
  }

  void _dispatch(Uri uri) {
    if (_controller.hasListener) {
      _controller.add(uri);
    } else {
      _pending = uri;
    }
  }

  Uri? takePending() {
    final link = _pending;
    _pending = null;
    return link;
  }
}
