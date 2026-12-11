/// Settings for an [MTCaptcha] widget.
///
/// [siteKey] is public. [domainName] is the site origin allowed in the MTCaptcha
/// admin console, and it is used as the WebView base URL. The private key never
/// belongs in the app.
class MTCaptchaConfiguration {
  const MTCaptchaConfiguration({
    required this.siteKey,
    required this.domainName,
    this.lang,
    this.theme,
    this.action,
    this.widgetSize,
    this.challengeType,
    this.enableTestMode,
    this.customLangText,
    this.customStyle,
    this.widgetOptions = const {},
    this.preferredHeight,
  });

  /// Site key from the MTCaptcha Admin Console. Maps to `sitekey`.
  final String siteKey;

  /// Fully qualified domain configured for the site, for example
  /// `https://www.example.com`. Used as the WebView base URL.
  final String domainName;

  /// Language code, for example `en`, `fr`, or `ta`.
  final String? lang;

  /// Preset theme. One of [themes].
  final String? theme;

  /// Action tag stored with the token.
  final String? action;

  /// `standard` or `mini`.
  final String? widgetSize;

  /// `standard` or `imageonly`.
  final String? challengeType;

  /// Test key from the Admin Console. Automated tests only.
  final String? enableTestMode;

  /// Label overrides. A map, or a JSON object string.
  final Object? customLangText;

  /// Color, font, and border overrides. A map, or a JSON object string.
  final Object? customStyle;

  /// Extra `mtcaptchaConfig` keys. Nested maps become objects and lists become arrays.
  /// `sitekey` and the callback names are ignored.
  final Map<String, Object?> widgetOptions;

  /// Widget height in logical pixels. Defaults to 55 for `mini`, otherwise 280.
  final double? preferredHeight;

  /// Themes the widget accepts.
  static const List<String> themes = [
    'basic',
    'overcast',
    'neowhite',
    'goldbezel',
    'blackmoon',
    'darkruby',
    'touchoforange',
    'caribbean',
    'woodyallen',
    'chrome',
    'highcontrast',
  ];

  double get resolvedHeight => preferredHeight ?? (widgetSize == 'mini' ? 55 : 280);
}
