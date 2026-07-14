import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/date_utils.dart';
import '../../core/money.dart';
import '../../domain/models/transaction_filter.dart';
import '../../providers/providers.dart';

class ActivityScreen extends ConsumerStatefulWidget {
  const ActivityScreen({super.key});

  @override
  ConsumerState<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends ConsumerState<ActivityScreen> {
  int? _accountFilter;
  String _search = '';
  final _items = <dynamic>[];
  int _page = 0;
  bool _loading = false;
  bool _hasMore = true;

  @override
  void initState() {
    super.initState();
    _loadMore();
  }

  Future<void> _loadMore() async {
    if (_loading || !_hasMore) return;
    setState(() => _loading = true);
    final repo = ref.read(transactionRepositoryProvider);
    final page = await repo.getPage(
      page: _page,
      filter: TransactionFilter(
        accountId: _accountFilter,
        searchNote: _search.isEmpty ? null : _search,
      ),
    );
    setState(() {
      _items.addAll(page);
      _page++;
      _hasMore = page.length == AppConstants.transactionPageSize;
      _loading = false;
    });
  }

  Future<void> _refresh() async {
    setState(() {
      _items.clear();
      _page = 0;
      _hasMore = true;
    });
    await _loadMore();
  }

  @override
  Widget build(BuildContext context) {
    final accounts = ref.watch(activeAccountsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Activity'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => context.push('/transaction/new'),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search notes',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onSubmitted: (v) {
                _search = v;
                _refresh();
              },
            ),
          ),
          SizedBox(
            height: 48,
            child: accounts.when(
              data: (list) => ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  FilterChip(
                    label: const Text('All'),
                    selected: _accountFilter == null,
                    onSelected: (_) {
                      _accountFilter = null;
                      _refresh();
                    },
                  ),
                  ...list.map((a) => Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: FilterChip(
                          label: Text(a.name),
                          selected: _accountFilter == a.id,
                          onSelected: (_) {
                            _accountFilter = a.id;
                            _refresh();
                          },
                        ),
                      )),
                ],
              ),
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: _items.isEmpty && !_loading
                  ? ListView(
                      children: const [
                        SizedBox(height: 120),
                        Center(child: Text('No transactions yet')),
                      ],
                    )
                  : ListView.builder(
                      itemCount: _items.length + (_hasMore ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index == _items.length) {
                          _loadMore();
                          return const Center(
                            child: Padding(
                              padding: EdgeInsets.all(16),
                              child: CircularProgressIndicator(),
                            ),
                          );
                        }
                        final row = _items[index];
                        final t = row.transaction;
                        final isExpense = t.type == 'expense';
                        return ListTile(
                          title: Text(
                            t.note.isEmpty
                                ? (row.categoryName ?? t.type)
                                : t.note,
                          ),
                          subtitle: Text(AppDateUtils.formatBeirutDateTime(t.date)),
                          trailing: Text(
                            Money.formatSigned(t.amountCents,
                                expense: isExpense),
                          ),
                          onTap: () =>
                              context.push('/transaction/${t.id}'),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
