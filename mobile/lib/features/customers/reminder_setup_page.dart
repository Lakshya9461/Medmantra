import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../data/remote/api_client.dart';
import '../../data/models/customer.dart';
import '../../data/models/sales.dart';

class ReminderSetupPage extends ConsumerStatefulWidget {
  final String customerId;
  final Sale sale;

  const ReminderSetupPage({
    super.key,
    required this.customerId,
    required this.sale,
  });

  @override
  ConsumerState<ReminderSetupPage> createState() => _ReminderSetupPageState();
}

class _ReminderSetupPageState extends ConsumerState<ReminderSetupPage> {
  final _formKey = GlobalKey<FormState>();
  final _medicineController = TextEditingController();
  final _frequencyController = TextEditingController(text: '30');
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // Default to the first item from the sale if available
    if (widget.sale.items.isNotEmpty) {
      _medicineController.text = widget.sale.items.first.productBatchId; // Ideally we fetch product name
      // Note: for MVP we just pre-fill something, user can edit
    }
  }

  @override
  void dispose() {
    _medicineController.dispose();
    _frequencyController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final client = ref.read(apiClientProvider);
      final req = ReminderCreate(
        medicineName: _medicineController.text.trim(),
        frequencyDays: int.parse(_frequencyController.text.trim()),
      );
      
      await client.createReminder(widget.customerId, req);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Reminder set successfully!')),
        );
        context.pop(); // Go back
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to set reminder: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Setup Reorder Reminder'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Based on Invoice:', style: TextStyle(fontWeight: FontWeight.bold)),
              Text(widget.sale.invoiceNumber ?? 'Unknown'),
              const SizedBox(height: 16),
              
              TextFormField(
                controller: _medicineController,
                decoration: const InputDecoration(
                  labelText: 'Medicine Name',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a medicine name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              
              TextFormField(
                controller: _frequencyController,
                decoration: const InputDecoration(
                  labelText: 'Remind me in (Days)',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter frequency';
                  }
                  if (int.tryParse(value) == null || int.parse(value) <= 0) {
                    return 'Enter a valid number greater than 0';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),
              
              ElevatedButton(
                onPressed: _isLoading ? null : _submit,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _isLoading
                    ? const CircularProgressIndicator()
                    : const Text('Set Reminder'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
