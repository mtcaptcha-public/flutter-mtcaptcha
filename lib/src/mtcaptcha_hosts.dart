/// True for `mtcaptcha.com` and its subdomains only (not `evilmtcaptcha.com`).
bool isMtcaptchaHost(String host) {
  final normalized = host.trim().toLowerCase();
  return normalized == 'mtcaptcha.com' || normalized.endsWith('.mtcaptcha.com');
}
