import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/currency.dart';
import '../../core/widgets/currency_picker.dart';
import '../../data/database/app_database.dart';
import '../../providers/providers.dart';

class ExchangeRatesScreen extends ConsumerWidget {
  const ExchangeRatesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rates = ref.watch(exchangeRatesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Exchange rates'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _showRateDialog(context, ref),
          ),
        ],
      ),
      body: rates.when(
        data: (list) {
          if (list.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No rates yet. Add a rate to convert between currencies '
                  '(e.g. 1 USD = 89500 LBP).',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ListView.builder(
            itemCount: list.length,
            itemBuilder: (_, i) {
              final rate = list[i];
              return ListTile(
                title: Text(
                  '1 ${rate.fromCurrencyCode} = ${rate.rate} ${rate.toCurrencyCode}',
                ),
                subtitle: Text(
                  'Effective ${rate.effectiveDate.toString().split(' ').first}',
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () async {
                    await ref
                        .read(exchangeRateRepositoryProvider)
                        .deleteRate(rate.id);
                    ref.invalidate(exchangeRatesProvider);
                    ref.invalidate(currencyConverterProvider);
                  },
                ),
                onTap: () => _showRateDialog(context, ref, existing: rate),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }

  Future<void> _showRateDialog(
    BuildContext context,
    WidgetRef ref, {
    ExchangeRate? existing,
  }) async {
    var from = existing?.fromCurrencyCode ?? Currencies.defaultCode;
    var to = 'EUR';
    final rateController = TextEditingController(
      text: existing?.rate.toString() ?? '',
    );
    var effectiveDate = existing?.effectiveDate ?? DateTime.now();

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(existing == null ? 'Add rate' : 'Edit rate'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CurrencyPicker(
                  value: from,
                  label: 'From',
                  onChanged: (v) => setLocal(() => from = v),
                ),
                const SizedBox(height: 12),
                CurrencyPicker(
                  value: to,
                  label: 'To',
                  onChanged: (v) => setLocal(() => to = v),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: rateController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Rate',
                    hintText: 'Units of "to" per 1 "from"',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Effective date'),
                  subtitle: Text(effectiveDate.toString().split(' ').first),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: effectiveDate,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) {
                      setLocal(() => effectiveDate = picked);
                    }
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final rate = double.tryParse(rateController.text.trim());
                if (rate == null || rate <= 0) return;
                try {
                  await ref.read(exchangeRateRepositoryProvider).upsertRate(
                        id: existing?.id,
                        fromCode: from,
                        toCode: to,
                        rate: rate,
                        effectiveDate: effectiveDate,
                      );
                  ref.invalidate(exchangeRatesProvider);
                  ref.invalidate(currencyConverterProvider);
                  ref.invalidate(netWorthProvider);
                  if (ctx.mounted) Navigator.pop(ctx);
                } on ArgumentError catch (e) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    SnackBar(content: Text(e.message ?? 'Invalid rate')),
                  );
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    rateController.dispose();
  }
}
