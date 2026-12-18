import 'dart:html' as html;

bool isAppBannerHidden() => html.window.localStorage['funderaa_hide_app_banner'] == 'true';

bool shouldShowAppBanner() {
  final ua = html.window.navigator.userAgent.toLowerCase();
  final standalone = html.window.matchMedia('(display-mode: standalone)').matches;
  final embedded = ua.contains('wv') || ua.contains('webview') || ua.contains('funderaaapp');
  final androidOrMobile = ua.contains('android') || (html.window.innerWidth ?? 0) <= 768;
  return androidOrMobile && !standalone && !embedded;
}

void hideAppBanner() => html.window.localStorage['funderaa_hide_app_banner'] = 'true';

void openPlayStore() {
  final ua = html.window.navigator.userAgent.toLowerCase();
  const httpsUrl = 'https://play.google.com/store/apps/details?id=com.funderaa.app';
  if (!ua.contains('android')) {
    html.window.open(httpsUrl, '_blank');
    return;
  }
  final fallback = html.window.open(httpsUrl, '_blank');
  html.window.location.href = 'market://details?id=com.funderaa.app';
  // The new tab keeps the fallback available when the market scheme is blocked.
  fallback;
}
