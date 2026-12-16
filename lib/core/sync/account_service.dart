import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_cloud_store.dart';
import 'sync_engine.dart';

/// Optional email sign-in for the website build, so one person's journal
/// syncs between their phone, tablet and computer.
///
/// It is switched on by building with
/// `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_KEY=...`;
/// without them the app works exactly as before, on the device only.
class AccountService {
  static const url = String.fromEnvironment('SUPABASE_URL');
  static const key = String.fromEnvironment('SUPABASE_KEY');
  static bool get configured => url.isNotEmpty && key.isNotEmpty;

  bool _ready = false;
  final signedIn = ValueNotifier<String?>(null); // the signed-in email

  bool get available => _ready;
  SupabaseClient get _client => Supabase.instance.client;

  /// Starts the client and picks up a sign-in link the page was opened with.
  Future<void> init() async {
    if (!configured || _ready) return;
    try {
      await Supabase.initialize(url: url, publishableKey: key);
      _ready = true;
      signedIn.value = _client.auth.currentUser?.email;
      _client.auth.onAuthStateChange.listen((state) => signedIn.value = state.session?.user.email);
    } catch (e) {
      debugPrint('account: $e');
    }
  }

  /// The store for the signed-in person, or null.
  SupabaseCloudStore? store() {
    final user = _ready ? _client.auth.currentUser : null;
    return user == null ? null : SupabaseCloudStore(_client, user.id);
  }

  /// Emails a sign-in link. Creates the account on first use.
  Future<void> sendSignIn(String email) => _client.auth.signInWithOtp(
    email: email.trim(),
    emailRedirectTo: kIsWeb ? Uri.base.replace(fragment: '', query: '').toString() : null,
  );

  Future<void> signOut() => _client.auth.signOut();

  /// Starts or stops [engine] as the person signs in or out.
  void linkTo(SyncEngine engine) {
    if (!_ready) return;
    signedIn.addListener(() async {
      final current = engine.store;
      if (signedIn.value != null && current == null) {
        final s = store();
        if (s != null) await engine.attach(s);
      } else if (signedIn.value == null && current is SupabaseCloudStore) {
        await engine.detach();
        await current.close();
      }
    });
  }
}
