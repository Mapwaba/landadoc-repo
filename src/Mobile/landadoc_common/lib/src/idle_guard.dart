import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'l10n.dart';
import 'session.dart';

// "Are you still there?" — like the websites (IdleSessionGuard): after [idleLimit] without a touch
// on the screen, a signed-in user is asked to continue; with no answer within [countdown] they're
// logged out, so a phone left unlocked doesn't keep someone's medical data open.
// Time spent with the app in the background or closed counts too: the last touch is saved when the
// app leaves the screen, and someone coming back after more than [idleLimit] + [countdown] is
// logged out straight away (also on the next launch).
// Put it in MaterialApp.builder and give MaterialApp [navigatorKey] and [messengerKey]:
//   navigatorKey: IdleGuard.navigatorKey, scaffoldMessengerKey: IdleGuard.messengerKey,
//   builder: (context, child) => IdleGuard(child: child!),
class IdleGuard extends StatefulWidget {
  const IdleGuard({super.key, required this.child});

  final Widget child;

  static const idleLimit = Duration(minutes: 5);
  static const countdown = Duration(seconds: 60);

  // On any logout the screens opened on top of home are closed, so the login screen shows
  static final navigatorKey = GlobalKey<NavigatorState>();
  static final messengerKey = GlobalKey<ScaffoldMessengerState>();

  @override
  State<IdleGuard> createState() => _IdleGuardState();
}

class _IdleGuardState extends State<IdleGuard> with WidgetsBindingObserver {
  late final Session _session;
  bool _wasSignedIn = false;
  bool _restored = false; // the session saved on the phone has been looked at (first launch check)
  DateTime _lastActive = clock.now();
  Timer? _timer;
  DateTime? _deadline; // when the countdown ends; null while no question is showing
  bool _loggingOut = false;

  String get _storageKey => 'landadoc_last_active_${_session.role.toLowerCase()}';

  int get _secondsLeft =>
      _deadline == null ? 0 : (_deadline!.difference(clock.now()).inMilliseconds / 1000).ceil().clamp(0, 9999);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _session = context.read<Session>();
    _session.addListener(_onSession);
    _onSession();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _session.removeListener(_onSession);
    _timer?.cancel();
    super.dispose();
  }

  // Signed in (from the phone at launch, or by logging in) or signed out (any reason)
  Future<void> _onSession() async {
    if (_session.loading) return;
    final signedIn = _session.signedIn;
    if (signedIn == _wasSignedIn && _restored) return;
    final fromLaunch = !_restored;
    _restored = true;
    _wasSignedIn = signedIn;

    if (!signedIn) {
      _stop();
      _loggingOut = false;
      (await SharedPreferences.getInstance()).remove(_storageKey);
      WidgetsBinding.instance.addPostFrameCallback((_) => IdleGuard.navigatorKey.currentState?.popUntil((r) => r.isFirst));
      if (mounted) setState(() {});
      return;
    }

    _lastActive = clock.now();
    if (fromLaunch) {
      // Still signed in from last time: count from the last touch before the app was left
      final saved = (await SharedPreferences.getInstance()).getInt(_storageKey);
      if (saved != null) _lastActive = DateTime.fromMillisecondsSinceEpoch(saved);
    }
    _check();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_session.signedIn) return;
    if (state == AppLifecycleState.resumed) {
      _check();
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      // Timers don't run reliably in the background: remember the last touch and decide on return
      _timer?.cancel();
      SharedPreferences.getInstance().then((p) => p.setInt(_storageKey, _lastActive.millisecondsSinceEpoch));
    }
  }

  // A touch anywhere. While the question shows, only its buttons count.
  void _onTouch(PointerDownEvent _) {
    if (_deadline != null || !_session.signedIn) return;
    _lastActive = clock.now();
  }

  // Ask when the idle limit is reached, otherwise wait until it would be
  void _check() {
    _timer?.cancel();
    if (!_session.signedIn || _loggingOut) return;
    if (_deadline != null) {
      _tick();
      return;
    }
    final idle = clock.now().difference(_lastActive);
    if (idle < IdleGuard.idleLimit) {
      _timer = Timer(IdleGuard.idleLimit - idle, _check);
      return;
    }
    // Measured from when the limit was reached: someone away for an hour is logged out at once
    _deadline = _lastActive.add(IdleGuard.idleLimit + IdleGuard.countdown);
    _tick();
  }

  void _tick() {
    _timer?.cancel();
    if (_secondsLeft == 0) {
      _signOut(expired: true);
      return;
    }
    setState(() {});
    _timer = Timer(const Duration(seconds: 1), _tick);
  }

  void _continue() {
    _deadline = null;
    _lastActive = clock.now();
    setState(() {});
    _check();
  }

  Future<void> _signOut({required bool expired}) async {
    if (_loggingOut) return;
    _loggingOut = true;
    _stop();
    setState(() {});
    final l = context.read<L10n>();
    // Recorded server-side so support can tell an inactivity logout from a crash (needs the token)
    await _session.api.sessionEnded(expired ? 'inactive' : 'inactive-prompt-logout');
    await _session.logout();
    if (expired) {
      IdleGuard.messengerKey.currentState?.showSnackBar(SnackBar(content: Text(l.t('loggedOutInactive'))));
    }
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
    _deadline = null;
  }

  @override
  Widget build(BuildContext context) {
    final asking = _deadline != null && _session.signedIn;
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _onTouch,
      child: Stack(children: [
        widget.child,
        if (asking) ...[
          const ModalBarrier(dismissible: false, color: Colors.black54),
          Center(child: _question(context)),
        ],
      ]),
    );
  }

  Widget _question(BuildContext context) {
    final l = context.watch<L10n>();
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(Icons.timer_outlined, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 10),
              Expanded(child: Text(l.t('idleTitle'), style: Theme.of(context).textTheme.titleLarge)),
            ]),
            const SizedBox(height: 12),
            Text(l.f('idleCountdown', [_secondsLeft])),
            const SizedBox(height: 12),
            Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              TextButton(onPressed: () => _signOut(expired: false), child: Text(l.t('logOut'))),
              const SizedBox(width: 8),
              FilledButton(onPressed: _continue, child: Text(l.t('continue'))),
            ]),
          ]),
        ),
      ),
    );
  }
}
