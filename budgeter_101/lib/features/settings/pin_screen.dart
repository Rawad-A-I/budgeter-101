import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/services/security_service.dart';

final securityServiceProvider = Provider((ref) => SecurityService());

class PinScreen extends ConsumerStatefulWidget {
  const PinScreen({super.key, this.setup = false});

  final bool setup;

  @override
  ConsumerState<PinScreen> createState() => _PinScreenState();
}

class _PinScreenState extends ConsumerState<PinScreen> {
  String _entered = '';
  String? _confirm;
  String? _error;

  Future<void> _submit() async {
    final security = ref.read(securityServiceProvider);

    if (widget.setup) {
      if (_confirm == null) {
        setState(() {
          _confirm = _entered;
          _entered = '';
          _error = null;
        });
        return;
      }
      if (_confirm != _entered) {
        setState(() {
          _error = 'PINs do not match';
          _confirm = null;
          _entered = '';
        });
        return;
      }
      await security.setPin(_entered);
      if (mounted) context.pop();
      return;
    }

    final ok = await security.verifyPin(_entered);
    if (ok && mounted) {
      context.pop(true);
    } else {
      setState(() {
        _error = 'Incorrect PIN';
        _entered = '';
      });
    }
  }

  void _tap(String digit) {
    if (_entered.length >= 4) return;
    setState(() => _entered += digit);
    if (_entered.length == 4) _submit();
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.setup
        ? (_confirm == null ? 'Create PIN' : 'Confirm PIN')
        : 'Enter PIN';

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(4, (i) {
              return Padding(
                padding: const EdgeInsets.all(8),
                child: Icon(
                  i < _entered.length ? Icons.circle : Icons.circle_outlined,
                  size: 16,
                ),
              );
            }),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(_error!, style: const TextStyle(color: Colors.red)),
            ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 16,
            runSpacing: 16,
            alignment: WrapAlignment.center,
            children: [
              for (final d in ['1', '2', '3', '4', '5', '6', '7', '8', '9', '0'])
                SizedBox(
                  width: 72,
                  height: 72,
                  child: FilledButton(
                    onPressed: () => _tap(d),
                    child: Text(d, style: const TextStyle(fontSize: 24)),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
