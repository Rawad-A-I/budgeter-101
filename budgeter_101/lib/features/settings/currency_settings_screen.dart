import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/currency_picker.dart';
import '../../providers/providers.dart';

class CurrencySettingsScreen extends ConsumerStatefulWidget {
  const CurrencySettingsScreen({super.key});

  @override
  ConsumerState<CurrencySettingsScreen> createState() =>
      _CurrencySettingsScreenState();
}

class _CurrencySettingsScreenState extends ConsumerState<CurrencySettingsScreen> {
  String? _baseCurrency;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final code = await ref.read(settingsRepositoryProvider).getBaseCurrency();
    setState(() {
      _baseCurrency = code;
      _loading = false;
    });
  }

  Future<void> _save(String code) async {
    await ref.read(settingsRepositoryProvider).setBaseCurrency(code);
    ref.invalidate(baseCurrencyProvider);
    ref.invalidate(currencyConverterProvider);
    ref.invalidate(netWorthProvider);
    ref.invalidate(monthSummariesProvider);
    setState(() => _baseCurrency = code);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Base currency updated')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading || _baseCurrency == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Currency')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          CurrencyPicker(
            value: _baseCurrency!,
            label: 'Base / reporting currency',
            onChanged: _save,
          ),
          const SizedBox(height: 8),
          Text(
            'Dashboard totals, reports, and budgets use this currency. '
            'Account balances stay in each account\'s currency.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 24),
          ListTile(
            leading: const Icon(Icons.currency_exchange),
            title: const Text('Exchange rates'),
            subtitle: const Text('Set manual rates for conversions'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/settings/exchange-rates'),
          ),
        ],
      ),
    );
  }
}
