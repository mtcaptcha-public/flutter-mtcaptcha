<p align="left">
  <a href="https://www.mtcaptcha.com/">
    <img src="https://www.mtcaptcha.com/brand/logo.svg" alt="MTCaptcha" height="40" />
  </a>
</p>

# flutter-mtcaptcha

Official Flutter plugin for [MTCaptcha](https://www.mtcaptcha.com/). Embeds the MTCaptcha widget in a WebView on Android, iOS, and web, with verified / expired / error callbacks. Token checks stay on your backend.

A sign-in demo lives in [mtcaptcha-flutter-example](https://github.com/mtcaptcha-public/mtcaptcha-flutter-example), next to this repository.

## Why MTCaptcha

- GDPR compliance
- Enterprise friendly
- Accessibility compliance
- Adaptive risk engine
- High availability around the world

Learn more at [mtcaptcha.com](https://www.mtcaptcha.com/). Integration details are in the [developer guide](https://docs.mtcaptcha.com/dev-guide-quickstart).

## Requirements

- Flutter 3.16 or later
- Dart 3.3 or later

## Installation

### pub.dev

```yaml
dependencies:
  flutter_mtcaptcha: ^1.0.0
```

### Local checkout (sibling repo)

```yaml
dependencies:
  flutter_mtcaptcha:
    path: ../flutter-mtcaptcha
```

Create a site key in the [MTCaptcha Admin Console](https://admin.mtcaptcha.com/) and allow the domain you pass as `domainName`.

## Basic usage

```dart
import 'package:flutter_mtcaptcha/flutter_mtcaptcha.dart';

final controller = MTCaptchaController();

MTCaptcha(
  controller: controller,
  configuration: const MTCaptchaConfiguration(
    siteKey: 'YOUR_SITE_KEY',
    domainName: 'https://www.example.com',
    action: 'login',
    lang: 'en',
  ),
  onVerified: (state) { /* state.verifiedToken */ },
  onExpired: (_) {},
  onError: (state) {},
)
```

`controller.verifiedToken` is the token to send to your server. `controller.reset()` reloads the widget.

## Props

| Name | Config key | Type | Required | Default | Description |
| --- | --- | --- | --- | --- | --- |
| `siteKey` | `sitekey` | `String` | Yes | — | Site key from the MTCaptcha Admin Console. |
| `domainName` | — | `String` | Yes | — | Fully qualified domain configured for the site. WebView base URL. |
| `lang` | `lang` | `String` | No | — | Language code, for example `en`, `fr`, or `ta`. |
| `theme` | `theme` | `String` | No | — | Preset widget theme. |
| `action` | `action` | `String` | No | — | Action tag stored with the token. |
| `widgetSize` | `widgetSize` | `String` | No | `standard` | `mini` or `standard`. |
| `challengeType` | `challengeType` | `String` | No | — | `imageonly` or `standard`. Pass in `widgetOptions` or this field. |
| `enableTestMode` | `enableTestMode` | `String` | No | — | Test key from the Admin Console. |
| `customLangText` | `customLangText` | `Map` or JSON `String` | No | — | Label overrides. |
| `customStyle` | `customStyle` | `Map` or JSON `String` | No | — | Color, font, and border overrides. |
| `widgetOptions` | — | `Map<String, Object?>` | No | empty | Extra widget settings copied into `mtcaptchaConfig`. |
| `preferredHeight` | — | `double` | No | `280`, or `55` when `widgetSize` is `mini` | Widget height in logical pixels. |
| `onVerified` | `verified-callback` | callback | No | — | The user is verified. `state.verifiedToken` is set. |
| `onExpired` | `verifyexpired-callback` | callback | No | — | The last verified token expired. |
| `onError` | `error-callback` | callback | No | — | A widget, site key, or connection error occurred. |

`theme` accepts `basic`, `overcast`, `neowhite`, `goldbezel`, `blackmoon`, `darkruby`, `touchoforange`, `caribbean`, `woodyallen`, `chrome`, or `highcontrast`.

`sitekey` and the callback names are set by the plugin. Those keys inside `widgetOptions` are ignored.

When the widget cannot reach MTCaptcha, `onError` is called with:

`Turn on your network to load the captcha.`

## Server verification

Keep the private key on the server. Do not embed it in the app.

Send `controller.verifiedToken` to your backend and validate with CheckToken:

[Validate Token (With Private Key)](https://docs.mtcaptcha.com/dev-guide-validate-token)

## Example

```bash
cd ../mtcaptcha-flutter-example
flutter pub get
flutter run
```

## Other MTCaptcha plugins

- Android: [`android-mtcaptcha`](https://github.com/mtcaptcha-public/android-mtcaptcha)
- iOS: [`ios-mtcaptcha`](https://github.com/mtcaptcha-public/ios-mtcaptcha)
- Kotlin: [`kotlin-mtcaptcha`](https://github.com/mtcaptcha-public/kotlin-mtcaptcha)
- React: [`react-mtcaptcha`](https://github.com/mtcaptcha-public/react-mtcaptcha)

## License

MIT. See [LICENSE](LICENSE).

## Support

Issues and feature requests: [GitHub issue tracker](https://github.com/mtcaptcha-public/flutter-mtcaptcha/issues).
