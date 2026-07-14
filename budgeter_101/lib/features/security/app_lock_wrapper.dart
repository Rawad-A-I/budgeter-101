import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:local_auth/local_auth.dart';

import '../../providers/providers.dart';
import '../../routing/app_router.dart';

class AppLockWrapper extends ConsumerStatefulWidget {
  const AppLockWrapper({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AppLockWrapper> createState() => _AppLockWrapperState();
}

class _AppLockWrapperState extends ConsumerState<AppLockWrapper>
    with WidgetsBindingObserver {
  bool _locked = false;
  bool _initialized = false;
  final _localAuth = LocalAuthentication();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkLockOnStart();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _checkLockOnStart() async {
    final pinEnabled = await ref.read(settingsRepositoryProvider).isPinEnabled();
    final hasPin = await ref.read(pinServiceProvider).hasPin();
    if (mounted) {
      setState(() {
        _locked = pinEnabled && hasPin;
        _initialized = true;
      });
      if (_locked) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) context.go('/unlock');
        });
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _maybeLock();
    }
  }

  Future<void> _maybeLock() async {
    final pinEnabled = await ref.read(settingsRepositoryProvider).isPinEnabled();
    final hasPin = await ref.read(pinServiceProvider).hasPin();
    if (pinEnabled && hasPin && mounted) {
      setState(() => _locked = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_initialized) {
      return const Material(
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return widget.child;
  }
}
