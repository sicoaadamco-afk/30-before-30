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
  Future<void> sendSignIn(String email) =>
      _client.auth.signInWithOtp(email: email.trim(), emailRedirectTo: kIsWeb ? _siteAddress : null);

  /// Creates an account with email and password. Returns true when the
  /// person is signed in straight away, false when Supabase first asks them
  /// to confirm their email (the link in that email works in any browser).
  Future<bool> createAccount(String email, String password) async {
    final res = await _client.auth.signUp(
      email: email.trim(),
      password: password,
      emailRedirectTo: kIsWeb ? _siteAddress : null,
    );
    return res.session != null;
  }

  Future<void> signInWithPassword(String email, String password) =>
      _client.auth.signInWithPassword(email: email.trim(), password: password);

  Future<void> resetPassword(String email) =>
      _client.auth.resetPasswordForEmail(email.trim(), redirectTo: kIsWeb ? _siteAddress : null);

  String get _siteAddress => Uri.base.replace(fragment: '', query: '').toString().replaceAll(RegExp(r'[?#]+$'), '');

  /// A friendly message for a failed sign-in.
  static String describe(Object e) {
    final text = e is AuthException ? e.message : e.toString();
    final lower = text.toLowerCase();
    if (lower.contains('invalid login credentials')) return 'That email and password do not match.';
    if (lower.contains('email not confirmed')) return 'Please open the confirmation email first, then sign in.';
    if (lower.contains('already registered')) return 'This email already has an account. Use Sign in instead.';
    if (lower.contains('password should be')) return 'Please use a password with at least 6 characters.';
    if (lower.contains('rate limit')) return 'Too many emails were sent. Please wait a few minutes and try again.';
    if (lower.contains('failed to fetch') || lower.contains('socketexception')) {
      return 'Could not reach the sync service. Check your internet connection.';
    }
    return text;
  }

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
