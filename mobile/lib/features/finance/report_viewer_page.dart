import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/remote/api_client.dart';
import '../../data/models/finance.dart';

class ReportViewerPage extends ConsumerWidget {
  final String reportType; // 'pl' or 'cf'

  const ReportViewerPage({super.key, required this.reportType});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Future<dynamic> reportFuture = reportType == 'pl' 
        ? ref.read(apiClientProvider).getProfitLossReport(null, null)
        : ref.read(apiClientProvider).getCashFlowReport(null, null);

    return Scaffold(
      appBar: AppBar(title: Text(reportType == 'pl' ? 'Profit & Loss' : 'Cash Flow')),
      body: FutureBuilder(
        future: reportFuture,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(child: Text('Error: ${snap.error}'));
          }

          final data = snap.data;
          if (reportType == 'pl') {
            final pl = ProfitLossReport.fromJson(data);
            return _buildPL(pl);
          } else {
            final cf = CashFlowReport.fromJson(data);
            return _buildCF(cf);
          }
        },
      ),
    );
  }

  Widget _buildPL(ProfitLossReport pl) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ListTile(title: const Text('Total Revenue'), trailing: Text('₹${pl.totalRevenue.toStringAsFixed(2)}')),
        ListTile(title: const Text('COGS'), trailing: Text('₹${pl.cogs.toStringAsFixed(2)}')),
        const Divider(),
        ListTile(title: const Text('Gross Profit'), trailing: Text('₹${pl.grossProfit.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold))),
        ListTile(title: const Text('Total Expenses'), trailing: Text('₹${pl.totalExpenses.toStringAsFixed(2)}')),
        const Divider(),
        ListTile(title: const Text('Net Profit'), trailing: Text('₹${pl.netProfit.toStringAsFixed(2)}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
      ],
    );
  }

  Widget _buildCF(CashFlowReport cf) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ListTile(title: const Text('Cash Inflows'), trailing: Text('₹${cf.cashInflows.toStringAsFixed(2)}')),
        ListTile(title: const Text('Cash Outflows'), trailing: Text('₹${cf.cashOutflows.toStringAsFixed(2)}')),
        const Divider(),
        ListTile(title: const Text('Net Cash Flow'), trailing: Text('₹${cf.netCashFlow.toStringAsFixed(2)}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
      ],
    );
  }
}
