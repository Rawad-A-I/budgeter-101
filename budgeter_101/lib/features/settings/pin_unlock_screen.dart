import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:local_auth/local_auth.dart';

import '../../core/widgets/common_widgets.dart';
import '../../l10n/app_strings.dart';
import '../../providers/providers.dart';

class PinUnlockScreen extends ConsumerStatefulWidget {
  const PinUnlockScreen({super.key});

  @override
  ConsumerState<PinUnlockScreen> createState() => _PinUnlockScreenState();
}

class _PinUnlockScreenState extends ConsumerState<PinUnlockScreen> {
  final _pinController = TextEditingController();
  final _localAuth = LocalAuthentication();

  @override
  void initState() {
    super.initState();
    _tryBiometric();
  }

  Future<void> _tryBiometric() async {
    final enabled =
        await ref.read(settingsRepositoryProvider).isBiometricEnabled();
    if (!enabled) return;
    final can = await _localAuth.canCheckBiometrics;
    if (!can) return;
    final ok = await _localAuth.authenticate(
      localizedReason: S.biometricUnlock,
      options: const AuthenticationOptions(biometricOnly: true),
    );
    if (ok && mounted) context.go('/home');
  }

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _unlock() async {
    final ok = await ref.read(pinServiceProvider).verifyPin(_pinController.text);
    if (ok && mounted) {
      context.go('/home');
    } else {
      showSnack(context, 'Incorrect PIN');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(S.enterPin)),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            TextField(
              controller: _pinController,
              decoration: const InputDecoration(labelText: S.enterPin),
              keyboardType: TextInputType.number,
              maxLength: 4,
              obscureText: true,
              autofocus: true,
              onSubmitted: (_) => _unlock(),
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: _unlock, child: const Text(S.unlock)),
            TextButton(
              onPressed: _tryBiometric,
              child: const Text(S.biometricUnlock),
            ),
          ],
        ),
      ),
    );
  }
}
