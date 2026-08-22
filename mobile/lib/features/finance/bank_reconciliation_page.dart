import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:dio/dio.dart';
import '../../data/remote/api_client.dart';
import '../../core/network/dio_client.dart';
import '../../data/models/finance.dart';

class BankReconciliationPage extends ConsumerStatefulWidget {
  const BankReconciliationPage({super.key});

  @override
  ConsumerState<BankReconciliationPage> createState() => _BankReconciliationPageState();
}

class _BankReconciliationPageState extends ConsumerState<BankReconciliationPage> {
  bool _isLoading = false;
  ReconciliationResult? _result;

  Future<void> _uploadCSV() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv'],
    );

    if (result != null && result.files.single.path != null) {
      setState(() => _isLoading = true);
      try {
        final file = File(result.files.single.path!);
        final formData = FormData.fromMap({
          'file': await MultipartFile.fromFile(file.path, filename: result.files.single.name),
        });
        
        final dio = DioClient.instance.dio;
        final response = await dio.post(
          '/api/v1/finance/bank-statement/import',
          data: formData,
        );
        
        setState(() {
          _result = ReconciliationResult.fromJson(response.data);
        });
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Upload failed: $e')));
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bank Reconciliation')),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : _result == null
          ? Center(
              child: ElevatedButton.icon(
                onPressed: _uploadCSV,
                icon: const Icon(Icons.upload_file),
                label: const Text('Upload Bank Statement (CSV)'),
              ),
            )
          : _buildResults(),
    );
  }

  Widget _buildResults() {
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          const TabBar(
            labelColor: Colors.blue,
            tabs: [
              Tab(text: 'Matched'),
              Tab(text: 'Unmatched'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                _buildMatchedTab(),
                _buildUnmatchedTab(),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildMatchedTab() {
    if (_result!.matched.isEmpty) return const Center(child: Text('No matched transactions'));
    return ListView.builder(
      itemCount: _result!.matched.length,
      itemBuilder: (c, i) {
        final m = _result!.matched[i];
        return ListTile(
          leading: const Icon(Icons.check_circle, color: Colors.green),
          title: Text('Sale: ${m.invoiceNumber}'),
          subtitle: Text('Bank: ${m.bankDate} | ₹${m.bankAmount}'),
          trailing: Text('₹${m.saleAmount}'),
        );
      },
    );
  }

  Widget _buildUnmatchedTab() {
    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            itemCount: _result!.unmatchedBankRows.length,
            itemBuilder: (c, i) {
              final b = _result!.unmatchedBankRows[i];
              return ListTile(
                leading: const Icon(Icons.warning, color: Colors.orange),
                title: Text(b.description),
                subtitle: Text(b.date),
                trailing: Text('₹${b.amount}'),
              );
            },
          ),
        ),
        const Divider(),
        const Padding(
          padding: EdgeInsets.all(8.0),
          child: Text('Unmatched Sales (Potential Matches)', style: TextStyle(fontWeight: FontWeight.bold)),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: _result!.unmatchedSales.length,
            itemBuilder: (c, i) {
              final s = _result!.unmatchedSales[i];
              return ListTile(
                leading: const Icon(Icons.receipt),
                title: Text(s.invoiceNumber),
                subtitle: Text(s.paymentMethod),
                trailing: Text('₹${s.amount}'),
              );
            },
          ),
        ),
      ],
    );
  }
}
