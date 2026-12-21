import 'connectivity_stub.dart'
    if (dart.library.js_interop) 'connectivity_web.dart';

export 'connectivity_stub.dart'
    if (dart.library.js_interop) 'connectivity_web.dart';

/// True when the browser reports a network connection. Always true on native
/// where this app currently runs local-only in tests.
bool get isOnline => isOnlineImpl;

/// Registers a callback for the browser `online` event. Returns a disposer.
void Function() onOnline(void Function() callback) => onOnlineImpl(callback);
