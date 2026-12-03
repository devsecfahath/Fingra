import 'package:flutter/services.dart';

class HapticService {
  static void tick() {
    // Subtle physical tick for each second during hold
    HapticFeedback.selectionClick();
  }

  static void holdTick() {
    HapticFeedback.lightImpact();
  }

  static void success() {
    // Firm, satisfying physical pulse when 5 seconds complete
    HapticFeedback.heavyImpact();
  }

  static void cancel() {
    // Quick double feedback if released prematurely
    HapticFeedback.mediumImpact();
  }
}

