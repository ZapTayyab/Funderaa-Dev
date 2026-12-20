import 'package:web/web.dart' as web;

bool isAppBannerHidden() =>
    web.window.localStorage.getItem('funderaa_hide_app_banner') == 'true';

bool shouldShowAppBanner() {
  final ua = web.window.navigator.userAgent.toLowerCase();
  final standalone = web.window.matchMedia('(display-mode: standalone)').matches;
  final embedded = ua.contains('wv') || ua.contains('webview') || ua.contains('funderaaapp');
  final androidOrMobile = ua.contains('android') || web.window.innerWidth <= 768;
  return androidOrMobile && !standalone && !embedded;
}

void hideAppBanner() =>
    web.window.localStorage.setItem('funderaa_hide_app_banner', 'true');

void openPlayStore() {
  final ua = web.window.navigator.userAgent.toLowerCase();
  const httpsUrl = 'https://play.google.com/store/apps/details?id=com.funderaa.app';
  if (!ua.contains('android')) {
    web.window.open(httpsUrl, '_blank');
    return;
  }
  web.window.open(httpsUrl, '_blank');
  web.window.location.href = 'market://details?id=com.funderaa.app';
}
