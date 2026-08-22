import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../data/local/app_database.dart';
import '../../data/repositories/sync_repository.dart';
import 'pos_cart_provider.dart';

class CheckoutModal extends ConsumerStatefulWidget {
  const CheckoutModal({super.key});

  @override
  ConsumerState<CheckoutModal> createState() => _CheckoutModalState();
}

class _CheckoutModalState extends ConsumerState<CheckoutModal> {
  String _paymentMethod = 'cash';
  bool _isLoading = false;

  // H1 Data controllers
  final _patientNameController = TextEditingController();
  final _doctorNameController = TextEditingController();
  final _prescriptionController = TextEditingController();

  Future<void> _processCheckout() async {
    final cart = ref.read(cartProvider);
    final hasH1 = cart.items.any((i) => i.product.scheduleClassification == 'h1' || i.product.scheduleClassification == 'x');

    if (hasH1) {
      if (_patientNameController.text.isEmpty || _doctorNameController.text.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Patient and Doctor name required for Schedule H1 items')));
        return;
      }
    }

    setState(() => _isLoading = true);

    try {
      final syncRepo = ref.read(syncRepositoryProvider);
      
      final payloadItems = cart.items.map((i) {
        return {
          'product_id': i.product.id,
          'quantity': i.quantity,
          'discount': i.discount,
          if (hasH1 && (i.product.scheduleClassification == 'h1' || i.product.scheduleClassification == 'x'))
            'h1_data': {
              'patient_name': _patientNameController.text,
              'doctor_name': _doctorNameController.text,
              'prescription_reference': _prescriptionController.text.isEmpty ? null : _prescriptionController.text,
            }
        };
      }).toList();

      final payload = {
        'customer_id': cart.selectedCustomer?.id,
        'items': payloadItems,
        'discount': cart.globalDiscount,
        'payment_method': _paymentMethod,
        'payment_details': null, // Split logic omitted for MVP brevity
      };

      await syncRepo.queueSale(payload);

      ref.read(cartProvider.notifier).clear();
      
      if (mounted) {
        Navigator.of(context).pop();
        context.go('/pos/invoice'); // Go to invoice/print screen
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: \$e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final hasH1 = cart.items.any((i) => i.product.scheduleClassification == 'h1' || i.product.scheduleClassification == 'x');

    return AlertDialog(
      title: const Text('Checkout'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Grand Total: ₹\${cart.grandTotal.toStringAsFixed(2)}', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            const Text('Payment Method'),
            DropdownButtonFormField<String>(
              value: _paymentMethod,
              items: ['cash', 'card', 'upi', 'split'].map((m) => DropdownMenuItem(value: m, child: Text(m.toUpperCase()))).toList(),
              onChanged: (v) => setState(() => _paymentMethod = v!),
            ),
            if (hasH1) ...[
              const SizedBox(height: 16),
              const Text('Schedule H1 Requirements', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
              TextField(controller: _patientNameController, decoration: const InputDecoration(labelText: 'Patient Name *')),
              TextField(controller: _doctorNameController, decoration: const InputDecoration(labelText: 'Doctor Name *')),
              TextField(controller: _prescriptionController, decoration: const InputDecoration(labelText: 'Prescription Ref')),
            ]
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        ElevatedButton(
          onPressed: _isLoading ? null : _processCheckout,
          child: _isLoading ? const CircularProgressIndicator() : const Text('Confirm Sale'),
        )
      ],
    );
  }
}
