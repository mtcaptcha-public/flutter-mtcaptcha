import 'dart:convert';

import 'mtcaptcha_configuration.dart';

const _reservedKeys = {
  'sitekey',
  'verified-callback',
  'verifyexpired-callback',
  'error-callback',
};

/// Builds the HTML document that hosts the MTCaptcha widget inside a WebView.
String buildMtcaptchaHtml(MTCaptchaConfiguration configuration) {
  final config = <String, Object?>{
    'sitekey': configuration.siteKey,
    'lowFrictionInvisible': 'force-visible',
    'verified-callback': 'mt_verifiedcb',
    'verifyexpired-callback': 'mt_verifyexpiredcb',
    'error-callback': 'mt_errorcb',
  };

  _putText(config, 'lang', configuration.lang);
  _putText(config, 'theme', configuration.theme);
  _putText(config, 'action', configuration.action);
  _putText(config, 'widgetSize', configuration.widgetSize);
  _putText(config, 'challengeType', configuration.challengeType);
  _putText(config, 'enableTestMode', configuration.enableTestMode);
  _putJson(config, 'customLangText', configuration.customLangText);
  _putJson(config, 'customStyle', configuration.customStyle);

  configuration.widgetOptions.forEach((key, value) {
    if (_reservedKeys.contains(key) || value == null) return;
    final decoded = decodeJsonConfigValue(value);
    if (decoded == null) return;
    config[key] = decoded;
  });

  final configBody = _scriptSafe(jsonEncode(config));

  return '''
<!DOCTYPE html>
<html>
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1"/>
  <style>
    html, body {
      margin: 0;
      padding: 0;
      width: 100%;
      background-color: transparent;
    }
    a { pointer-events: none; }
  </style>
  <script type="text/javascript">
    function send(type, status) {
      try {
        if (window.MTCaptchaFlutter && window.MTCaptchaFlutter.postMessage) {
          window.MTCaptchaFlutter.postMessage(JSON.stringify({
            event: type,
            status: status || {}
          }));
        }
      } catch (e) {}
    }

    function mt_verifiedcb(state) { send("verified", state); }
    function mt_verifyexpiredcb(state) { send("expired", state); }
    function mt_errorcb(state) { send("error", state); }

    var mtcaptchaConfig = $configBody;

    (function () {
      var head = document.getElementsByTagName("head")[0] || document.getElementsByTagName("body")[0];
      var service = document.createElement("script");
      service.async = true;
      service.src = "https://service.mtcaptcha.com/mtcv1/client/mtcaptcha.min.js";
      head.appendChild(service);
      var service2 = document.createElement("script");
      service2.async = true;
      service2.src = "https://service2.mtcaptcha.com/mtcv1/client/mtcaptcha2.min.js";
      head.appendChild(service2);
    })();
  </script>
</head>
<body>
  <div class="mtcaptcha"></div>
</body>
</html>
''';
}

void _putText(Map<String, Object?> config, String key, String? value) {
  final text = value?.trim() ?? '';
  if (text.isNotEmpty) config[key] = text;
}

void _putJson(Map<String, Object?> config, String key, Object? value) {
  if (value == null) return;
  final decoded = decodeJsonConfigValue(value);
  if (decoded == null) return;
  config[key] = decoded;
}

/// Parses map/list values for `mtcaptchaConfig`.
///
/// JSON-looking strings are parsed and re-encoded later via [jsonEncode], so
/// raw script text cannot be injected. Malformed JSON-looking strings are
/// dropped (returns null) instead of being pasted into the page.
Object? decodeJsonConfigValue(Object? value) {
  if (value is! String) return value;
  final text = value.trim();
  if (text.startsWith('{') || text.startsWith('[')) {
    try {
      return jsonDecode(text);
    } catch (_) {
      return null;
    }
  }
  return value;
}

String _scriptSafe(String json) {
  return json
      .replaceAll('<', r'\u003c')
      .replaceAll('>', r'\u003e')
      .replaceAll('&', r'\u0026');
}
