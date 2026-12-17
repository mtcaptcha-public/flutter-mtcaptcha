import 'dart:async';
import 'dart:convert';

import 'package:connectivity_plus/connectivity_plus.dart';
// material_ui is the announced replacement, and it is not in this SDK yet.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'mtcaptcha_configuration.dart';
import 'mtcaptcha_hosts.dart';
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
  static const _primaryScriptHost = 'service.mtcaptcha.com';
  static const _backupScriptHost = 'service2.mtcaptcha.com';

  WebViewController? _webView;
  final Connectivity _connectivity = Connectivity();
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  String? _token;
  MTCaptchaState _lastState = const MTCaptchaState();
  bool _connectionErrorReported = false;
  final Set<String> _failedScriptHosts = <String>{};

  @override
  void initState() {
    super.initState();
    widget.controller?._widget = this;
    _initWebView();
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

  void _initWebView() {
    try {
      final controller = WebViewController()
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
      _webView = controller;
    } catch (error) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _emitError(MTCaptchaState(statusDesc: error.toString()));
      });
    }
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
    _failedScriptHosts.clear();
    _load();
  }

  Future<void> _load() async {
    final webView = _webView;
    if (webView == null) return;
    if (!await _hasNetwork()) {
      if (!mounted) return;
      _reportConnectionError();
      return;
    }
    if (!mounted) return;
    _connectionErrorReported = false;
    _failedScriptHosts.clear();
    try {
      await webView.loadHtmlString(
        buildMtcaptchaHtml(widget.configuration),
        baseUrl: widget.configuration.domainName,
      );
    } catch (error) {
      if (!mounted) return;
      _emitError(MTCaptchaState(statusDesc: error.toString()));
    }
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
    _openExternalUrl(uri);
    return NavigationDecision.prevent;
  }

  void _openExternalUrl(Uri uri) {
    // Devices without a browser (kiosks, work profiles) must not crash the host app.
    unawaited(() async {
      try {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (_) {}
    }());
  }

  void _onResourceError(WebResourceError error) {
    if (error.errorType == WebResourceErrorType.webContentProcessTerminated ||
        error.errorType == WebResourceErrorType.webViewInvalidated) {
      _failedScriptHosts.clear();
      _emitError(
        MTCaptchaState(
          statusCode: error.errorCode,
          statusDesc: error.description,
        ),
      );
      _load();
      return;
    }

    if (!_isNetworkResourceError(error)) return;

    final uri = Uri.tryParse(error.url ?? '');
    if (error.isForMainFrame == true) {
      _reportConnectionError();
      return;
    }

    if (uri == null || !isMtcaptchaHost(uri.host)) return;

    if (uri.host == _primaryScriptHost || uri.host == _backupScriptHost) {
      _failedScriptHosts.add(uri.host);
      // Redundant scripts: only treat as offline when both fail.
      if (_failedScriptHosts.contains(_primaryScriptHost) &&
          _failedScriptHosts.contains(_backupScriptHost)) {
        _reportConnectionError();
      }
      return;
    }

    // Other MTCaptcha subresources: ignore so a single asset failure does not
    // surface a false "no internet" while the widget still works.
  }

  void _reportConnectionError() {
    if (!mounted || _connectionErrorReported) return;
    _connectionErrorReported = true;
    _token = null;
    final state = const MTCaptchaState(statusDesc: MTCaptcha.connectionErrorMessage);
    _lastState = state;
    widget.onError?.call(state);
  }

  void _emitError(MTCaptchaState state) {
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
    if (event != 'verified' && event != 'expired' && event != 'error') return;

    final status = payload['status'];
    if (status != null && status is! Map) return;

    final state = MTCaptchaState.fromJson(
      status is Map ? Map<String, dynamic>.from(status) : null,
    );
    _lastState = state;

    switch (event) {
      case 'verified':
        _token = state.verifiedToken;
        _connectionErrorReported = false;
        _failedScriptHosts.clear();
        widget.onVerified?.call(state);
        break;
      case 'expired':
        _token = null;
        widget.onExpired?.call(state);
        break;
      case 'error':
        // Pass the original widget state through; do not rewrite from English text.
        widget.onError?.call(state);
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final webView = _webView;
    return SizedBox(
      height: widget.configuration.resolvedHeight,
      child: webView == null ? const SizedBox.shrink() : WebViewWidget(controller: webView),
    );
  }
}

bool _isNetworkResourceError(WebResourceError error) {
  switch (error.errorType) {
    case WebResourceErrorType.hostLookup:
    case WebResourceErrorType.connect:
    case WebResourceErrorType.timeout:
    case WebResourceErrorType.io:
      return true;
    case WebResourceErrorType.authentication:
    case WebResourceErrorType.badUrl:
    case WebResourceErrorType.failedSslHandshake:
    case WebResourceErrorType.file:
    case WebResourceErrorType.fileNotFound:
    case WebResourceErrorType.proxyAuthentication:
    case WebResourceErrorType.redirectLoop:
    case WebResourceErrorType.tooManyRequests:
    case WebResourceErrorType.unknown:
    case WebResourceErrorType.unsafeResource:
    case WebResourceErrorType.unsupportedAuthScheme:
    case WebResourceErrorType.unsupportedScheme:
    case WebResourceErrorType.webContentProcessTerminated:
    case WebResourceErrorType.webViewInvalidated:
    case WebResourceErrorType.javaScriptExceptionOccurred:
    case WebResourceErrorType.javaScriptResultTypeIsUnsupported:
      return false;
    case null:
      final description = error.description.toLowerCase();
      return description.contains('err_internet_disconnected') ||
          description.contains('err_name_not_resolved') ||
          description.contains('err_connection') ||
          description.contains('offline') ||
          description.contains('timed out') ||
          description.contains('hostname could not be found');
  }
}
