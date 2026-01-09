import 'package:flutter/foundation.dart';

/// Platform-aware service mixin.
/// Supabase toimii samalla tavalla kaikilla alustoilla.
mixin PlatformAwareService {
  /// Onko Windows-alusta
  bool get isWindows => defaultTargetPlatform == TargetPlatform.windows;
  
  /// Onko Web-alusta
  bool get isWeb => kIsWeb;
}

/// Palvelun valitsin - Supabase toimii kaikilla alustoilla.
class ServiceSelector {
  /// Palauttaa Supabase-asiakkaan (toimii kaikilla alustoilla)
  static dynamic getSupabase() {
    return SupabaseService.instance;
  }
}
