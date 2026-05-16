import 'package:flutter_riverpod/flutter_riverpod.dart';

class AdsEnabledNotifier extends Notifier<bool> {
  @override
  bool build() {
    return true;
  }

  void setEnabled(bool enabled) {
    state = enabled;
  }
}

final adsEnabledProvider = NotifierProvider<AdsEnabledNotifier, bool>(AdsEnabledNotifier.new);
