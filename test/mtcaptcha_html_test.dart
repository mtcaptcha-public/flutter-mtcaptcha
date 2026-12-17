import 'package:flutter_mtcaptcha/flutter_mtcaptcha.dart';
import 'package:flutter_mtcaptcha/src/mtcaptcha_hosts.dart';
import 'package:flutter_mtcaptcha/src/mtcaptcha_html.dart' show decodeJsonConfigValue;
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('html includes the site key, action, and bridge', () {
    final html = buildMtcaptchaHtml(
      const MTCaptchaConfiguration(
        siteKey: 'MTPublic-DemoKey9M',
        domainName: 'https://www.example.com',
        action: 'login',
      ),
    );

    expect(html.contains('MTPublic-DemoKey9M'), isTrue);
    expect(html.contains('"action":"login"'), isTrue);
    expect(html.contains('service.mtcaptcha.com'), isTrue);
    expect(html.contains('MTCaptchaFlutter'), isTrue);
    expect(html.contains('<div class="mtcaptcha"></div>'), isTrue);
  });

  test('widgetOptions are copied and cannot replace the site key', () {
    final html = buildMtcaptchaHtml(
      const MTCaptchaConfiguration(
        siteKey: 'MTPublic-DemoKey9M',
        domainName: 'https://www.example.com',
        widgetOptions: {
          'customAccessibilityText': {
            'en': {
              'default': {'iframeTitle': 'Custom Security Verification Frame'},
            },
          },
          'sitekey': 'should-not-override',
        },
      ),
    );

    expect(html.contains('customAccessibilityText'), isTrue);
    expect(html.contains('Custom Security Verification Frame'), isTrue);
    expect(html.contains('MTPublic-DemoKey9M'), isTrue);
    expect(html.contains('should-not-override'), isFalse);
  });

  test('script breaking characters are escaped', () {
    final html = buildMtcaptchaHtml(
      const MTCaptchaConfiguration(
        siteKey: 'MTPublic-</script>',
        domainName: 'https://www.example.com',
      ),
    );

    expect(html.contains('</script><script>'), isFalse);
    expect(html.contains(r'\u003c'), isTrue);
  });

  test('height follows the widget size', () {
    const standard = MTCaptchaConfiguration(
      siteKey: 'MTPublic-DemoKey9M',
      domainName: 'https://www.example.com',
    );
    const mini = MTCaptchaConfiguration(
      siteKey: 'MTPublic-DemoKey9M',
      domainName: 'https://www.example.com',
      widgetSize: 'mini',
    );

    expect(standard.resolvedHeight, 280);
    expect(mini.resolvedHeight, 55);
  });

  test('malformed JSON-looking strings are not injected into config', () {
    final html = buildMtcaptchaHtml(
      const MTCaptchaConfiguration(
        siteKey: 'MTPublic-DemoKey9M',
        domainName: 'https://www.example.com',
        customStyle: '{}; fetch("https://evil.example"); //',
        widgetOptions: {
          'customLangText': '[{"oops": true]',
        },
      ),
    );

    expect(html.contains('fetch('), isFalse);
    expect(html.contains('customStyle'), isFalse);
    expect(html.contains('"customLangText"'), isFalse);
  });

  test('valid JSON strings are parsed into objects', () {
    expect(
      decodeJsonConfigValue('{"primaryColor":"#111111"}'),
      {'primaryColor': '#111111'},
    );
    expect(decodeJsonConfigValue('{not-json'), isNull);
    expect(decodeJsonConfigValue('plain-text'), 'plain-text');
  });

  test('mtcaptcha host matching rejects lookalike domains', () {
    expect(isMtcaptchaHost('mtcaptcha.com'), isTrue);
    expect(isMtcaptchaHost('service.mtcaptcha.com'), isTrue);
    expect(isMtcaptchaHost('service2.mtcaptcha.com'), isTrue);
    expect(isMtcaptchaHost('evilmtcaptcha.com'), isFalse);
    expect(isMtcaptchaHost('mtcaptcha.com.evil.com'), isFalse);
  });
}
