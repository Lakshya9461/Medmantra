import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

class InvoiceScreen extends StatelessWidget {
  const InvoiceScreen({super.key});

  Future<void> _printInvoice(BuildContext context) async {
    try {
      final doc = pw.Document();
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.roll80,
          build: (pw.Context context) {
            return pw.Center(
              child: pw.Column(
                mainAxisSize: pw.MainAxisSize.min,
                children: [
                  pw.Text('MEDMANTRA PHARMACY', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 18)),
                  pw.SizedBox(height: 10),
                  pw.Text('Thank you for your purchase!'),
                  pw.Divider(),
                  // In a real app, pass the invoice details here
                  pw.Text('Total: Rs XXX.XX'),
                  pw.Divider(),
                  pw.Text('Please visit again.'),
                ],
              ),
            );
          },
        ),
      );

      await Printing.layoutPdf(onLayout: (PdfPageFormat format) async => doc.save());
    } catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Print Error: \$e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Invoice Generated'),
        automaticallyImplyLeading: false,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.check_circle, color: Colors.green, size: 80),
            const SizedBox(height: 16),
            const Text('Sale Completed!', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const Text('The sale has been queued for sync.'),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              icon: const Icon(Icons.print),
              label: const Text('Print Receipt (Thermal)'),
              style: ElevatedButton.styleFrom(minimumSize: const Size(200, 50)),
              onPressed: () => _printInvoice(context),
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () => context.go('/inventory'),
              style: OutlinedButton.styleFrom(minimumSize: const Size(200, 50)),
              child: const Text('New Sale'),
            )
          ],
        ),
      ),
    );
  }
}
