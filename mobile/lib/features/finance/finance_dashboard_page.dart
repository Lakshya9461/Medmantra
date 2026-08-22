import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../data/remote/api_client.dart';
import '../../data/models/finance.dart';
import '../../core/routing/scaffold_with_nav_bar.dart';

final profitLossProvider = FutureProvider<ProfitLossReport>((ref) async {
  final client = ref.watch(apiClientProvider);
  final data = await client.getProfitLossReport(null, null); // all-time MVP
  return ProfitLossReport.fromJson(data);
});

class FinanceDashboardPage extends ConsumerWidget {
  const FinanceDashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plAsync = ref.watch(profitLossProvider);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.menu),
          onPressed: () => rootScaffoldKey.currentState?.openDrawer(),
        ),
        title: const Text('Finance Dashboard'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // P&L Summary Card
            plAsync.when(
              data: (pl) => Card(
                color: Colors.blue.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Net Profit (All Time)', style: TextStyle(fontSize: 18, color: Colors.blueGrey)),
                      const SizedBox(height: 8),
                      Text(
                        '₹${pl.netProfit.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: pl.netProfit >= 0 ? Colors.green.shade700 : Colors.red.shade700,
                        ),
                      ),
                      const Divider(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Revenue'),
                              Text('₹${pl.totalRevenue.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('COGS'),
                              Text('₹${pl.cogs.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.orange)),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Expenses'),
                              Text('₹${pl.totalExpenses.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
                            ],
                          ),
                        ],
                      )
                    ],
                  ),
                ),
              ),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, st) => Text('Error loading P&L: $e', style: const TextStyle(color: Colors.red)),
            ),
            const SizedBox(height: 24),
            const Text('Tools & Reports', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 1.5,
              children: [
                _ActionCard(
                  title: 'Log Expense',
                  icon: Icons.money_off,
                  color: Colors.red.shade100,
                  onTap: () => context.go('/billing/expenses/new'),
                ),
                _ActionCard(
                  title: 'Bank Reconciliation',
                  icon: Icons.account_balance,
                  color: Colors.green.shade100,
                  onTap: () => context.go('/billing/reconciliation'),
                ),
                _ActionCard(
                  title: 'P&L Report',
                  icon: Icons.analytics,
                  color: Colors.purple.shade100,
                  onTap: () => context.go('/billing/reports/pl'),
                ),
                _ActionCard(
                  title: 'Cash Flow',
                  icon: Icons.waves,
                  color: Colors.cyan.shade100,
                  onTap: () => context.go('/billing/reports/cf'),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ActionCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 40, color: Colors.black54),
            const SizedBox(height: 8),
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black87)),
          ],
        ),
      ),
    );
  }
}
