import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
// material_ui is the announced replacement, and it is not in this SDK yet.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'mtcaptcha_configuration.dart';
import 'mtcaptcha_html.dart';
import 'mtcaptcha_state.dart';

/// Reads the token and reloads the widget created by [MTCaptcha].
class MTCaptchaController {
  _MTCaptchaWidgetState? _widget;

  /// Current verified token, or null when the user is not verified.
  String? get verifiedToken => _widget?._token;

  /// Latest captcha state received from the widget.
  MTCaptchaState get status => _widget?._lastState ?? const MTCaptchaState();

  /// Reloads the widget and clears the current token.
  void reset() => _widget?._reset();
}

/// MTCaptcha widget. Place it in a form, then send [MTCaptchaController.verifiedToken]
/// to your server. Do not put the private key in the app.
class MTCaptcha extends StatefulWidget {
  const MTCaptcha({
    super.key,
    required this.configuration,
    this.controller,
    this.onVerified,
    this.onExpired,
    this.onError,
  });

  /// Shown when the captcha cannot load because the device is offline.
  static const String connectionErrorMessage = 'Turn on your network to load the captcha.';

  final MTCaptchaConfiguration configuration;
  final MTCaptchaController? controller;
  final ValueChanged<MTCaptchaState>? onVerified;
  final ValueChanged<MTCaptchaState>? onExpired;
  final ValueChanged<MTCaptchaState>? onError;

  @override
  State<MTCaptcha> createState() => _MTCaptchaWidgetState();
}

class _MTCaptchaWidgetState extends State<MTCaptcha> {
  late final WebViewController _webView;
  final Connectivity _connectivity = Connectivity();
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  String? _token;
  MTCaptchaState _lastState = const MTCaptchaState();
  bool _connectionErrorReported = false;

  @override
  void initState() {
    super.initState();
    widget.controller?._widget = this;
    _webView = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0x00000000))
      ..addJavaScriptChannel(
        'MTCaptchaFlutter',
        onMessageReceived: (message) => _handleMessage(message.message),
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: _onNavigation,
          onWebResourceError: _onResourceError,
        ),
      );
    _connectivitySubscription = _connectivity.onConnectivityChanged.listen((results) {
      if (!mounted) return;
      if (_isOnline(results)) {
        final reload = _connectionErrorReported;
        _connectionErrorReported = false;
        if (reload) _load();
        return;
      }
      _reportConnectionError();
    });
    _load();
  }

  @override
  void didUpdateWidget(MTCaptcha oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      if (oldWidget.controller?._widget == this) {
        oldWidget.controller?._widget = null;
      }
      widget.controller?._widget = this;
    }
  }

  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    if (widget.controller?._widget == this) {
      widget.controller?._widget = null;
    }
    super.dispose();
  }

  void _reset() {
    _token = null;
    _lastState = const MTCaptchaState();
    _connectionErrorReported = false;
    _load();
  }

  Future<void> _load() async {
    if (!await _hasNetwork()) {
      if (!mounted) return;
      _reportConnectionError();
      return;
    }
    if (!mounted) return;
    _connectionErrorReported = false;
    await _webView.loadHtmlString(
      buildMtcaptchaHtml(widget.configuration),
      baseUrl: widget.configuration.domainName,
    );
  }

  bool _isOnline(List<ConnectivityResult> results) {
    return results.any((result) => result != ConnectivityResult.none);
  }

  Future<bool> _hasNetwork() async {
    try {
      return _isOnline(await _connectivity.checkConnectivity());
    } catch (_) {
      return true;
    }
  }

  NavigationDecision _onNavigation(NavigationRequest request) {
    if (!request.isMainFrame) return NavigationDecision.navigate;
    final uri = Uri.tryParse(request.url);
    if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
      return NavigationDecision.navigate;
    }
    final base = Uri.tryParse(widget.configuration.domainName);
    if (base != null && uri.host == base.host && uri.path == base.path) {
      return NavigationDecision.navigate;
    }
    launchUrl(uri, mode: LaunchMode.externalApplication);
    return NavigationDecision.prevent;
  }

  void _onResourceError(WebResourceError error) {
    final url = error.url ?? '';
    final description = error.description.toLowerCase();
    final offline = description.contains('err_internet_disconnected') ||
        description.contains('err_name_not_resolved') ||
        description.contains('err_connection') ||
        description.contains('offline') ||
        description.contains('timed out') ||
        description.contains('hostname could not be found');
    if (url.contains('mtcaptcha.com') || offline) {
      _reportConnectionError();
    }
  }

  void _reportConnectionError() {
    if (!mounted || _connectionErrorReported) return;
    _connectionErrorReported = true;
    final state = const MTCaptchaState(statusDesc: MTCaptcha.connectionErrorMessage);
    _lastState = state;
    widget.onError?.call(state);
  }

  void _handleMessage(String raw) {
    Map<String, dynamic> payload;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return;
      payload = Map<String, dynamic>.from(decoded);
    } catch (_) {
      return;
    }

    final event = payload['event']?.toString() ?? '';
    final status = payload['status'];
    final state = MTCaptchaState.fromJson(
      status is Map ? Map<String, dynamic>.from(status) : null,
    );
    _lastState = state;

    switch (event) {
      case 'verified':
        _token = state.verifiedToken;
        _connectionErrorReported = false;
        widget.onVerified?.call(state);
        break;
      case 'expired':
        _token = null;
        widget.onExpired?.call(state);
        break;
      case 'error':
        final desc = state.statusDesc.toLowerCase();
        final connection = desc.contains('internet') ||
            desc.contains('network') ||
            desc.contains('connection') ||
            desc.contains('web service');
        if (connection) {
          _reportConnectionError();
        } else {
          widget.onError?.call(state);
        }
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.configuration.resolvedHeight,
      child: WebViewWidget(controller: _webView),
    );
  }
}
