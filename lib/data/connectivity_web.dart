import 'dart:js_interop';

import 'package:web/web.dart' as web;

bool get isOnlineImpl => web.window.navigator.onLine;

void Function() onOnlineImpl(void Function() callback) {
  void listener(web.Event event) => callback();
  final jsListener = listener.toJS;
  web.window.addEventListener('online', jsListener);
  return () => web.window.removeEventListener('online', jsListener);
}
