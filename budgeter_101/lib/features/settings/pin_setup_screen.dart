import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:local_auth/local_auth.dart';

import '../../core/widgets/common_widgets.dart';
import '../../l10n/app_strings.dart';
import '../../providers/providers.dart';

class PinSetupScreen extends ConsumerStatefulWidget {
  const PinSetupScreen({super.key});

  @override
  ConsumerState<PinSetupScreen> createState() => _PinSetupScreenState();
}

class _PinSetupScreenState extends ConsumerState<PinSetupScreen> {
  final _pinController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _biometric = false;
  final _localAuth = LocalAuthentication();

  @override
  void dispose() {
    _pinController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final pin = _pinController.text;
    final confirm = _confirmController.text;
    if (pin != confirm) {
      showSnack(context, S.pinMismatch);
      return;
    }
    await ref.read(pinServiceProvider).setPin(pin);
    await ref.read(settingsRepositoryProvider).setPinEnabled(true);
    await ref.read(settingsRepositoryProvider).setBiometricEnabled(_biometric);
    if (mounted) {
      showSnack(context, 'PIN saved');
      context.pop();
    }
  }

  Future<void> _clear() async {
    await ref.read(pinServiceProvider).clearPin();
    await ref.read(settingsRepositoryProvider).setPinEnabled(false);
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(S.setPin)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _pinController,
            decoration: const InputDecoration(labelText: S.setPin),
            keyboardType: TextInputType.number,
            maxLength: 4,
            obscureText: true,
          ),
          TextField(
            controller: _confirmController,
            decoration: const InputDecoration(labelText: S.confirmPin),
            keyboardType: TextInputType.number,
            maxLength: 4,
            obscureText: true,
          ),
          FutureBuilder<bool>(
            future: _localAuth.canCheckBiometrics,
            builder: (context, snap) {
              if (snap.data != true) return const SizedBox.shrink();
              return SwitchListTile(
                title: const Text(S.biometricUnlock),
                value: _biometric,
                onChanged: (v) => setState(() => _biometric = v),
              );
            },
          ),
          const SizedBox(height: 16),
          FilledButton(onPressed: _save, child: const Text(S.save)),
          TextButton(onPressed: _clear, child: const Text('Remove PIN')),
        ],
      ),
    );
  }
}
