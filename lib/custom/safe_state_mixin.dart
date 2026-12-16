import 'package:flutter/widgets.dart';

/// Guards [State.setState] so callbacks firing after disposal (e.g. awaited
/// network calls, timers, scroll listeners, or WebView callbacks) never throw
/// `setState() called after dispose()`.
mixin SafeSetStateMixin<T extends StatefulWidget> on State<T> {
  @override
  void setState(VoidCallback fn) {
    if (!mounted) return;
    super.setState(fn);
  }
}
