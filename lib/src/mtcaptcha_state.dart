/// Captcha lifecycle status mirrored from the MTCaptcha widget.
class MTCaptchaState {
  const MTCaptchaState({
    this.statusCode = 0,
    this.verifiedToken,
    this.isVerified = false,
    this.isVisible = true,
    this.statusDesc = '',
    this.domID,
  });

  final int statusCode;
  final String? verifiedToken;
  final bool isVerified;
  final bool isVisible;
  final String statusDesc;
  final String? domID;

  factory MTCaptchaState.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const MTCaptchaState();
    return MTCaptchaState(
      statusCode: _asInt(json['statusCode']),
      verifiedToken: _text(json['verifiedToken']),
      isVerified: json['isVerified'] == true,
      isVisible: json['isVisible'] != false,
      statusDesc: json['statusDesc']?.toString() ?? '',
      domID: _text(json['domID']),
    );
  }

  static int _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static String? _text(Object? value) {
    final text = value?.toString();
    if (text == null || text.isEmpty || text == 'null') return null;
    return text;
  }
}
