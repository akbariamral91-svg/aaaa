import 'package:flutter/widgets.dart';

import '../utils/secure_screen.dart';

/// Mixin for States of sensitive screens: enables FLAG_SECURE while visible.
mixin SecureScreenMixin<T extends StatefulWidget> on State<T> {
  @override
  void initState() {
    super.initState();
    SecureScreen.enable();
  }

  @override
  void dispose() {
    SecureScreen.disable();
    super.dispose();
  }
}
