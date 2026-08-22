import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/remote/api_client.dart';
import 'product_provider.dart';

class AddBatchDialog extends ConsumerStatefulWidget {
  final String productId;

  const AddBatchDialog({super.key, required this.productId});

  @override
  ConsumerState<AddBatchDialog> createState() => _AddBatchDialogState();
}

class _AddBatchDialogState extends ConsumerState<AddBatchDialog> {
  final _formKey = GlobalKey<FormState>();
  String _batchNumber = '';
  DateTime? _manufacturingDate;
  DateTime? _expiryDate;
  int _currentStock = 0;
  double? _purchasePrice;

  bool _isLoading = false;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();

    if (_expiryDate != null && _manufacturingDate != null && _expiryDate!.isBefore(_manufacturingDate!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Expiry date must be after manufacturing date')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final client = ref.read(apiClientProvider);
      await client.createBatch(widget.productId, {
        'batch_number': _batchNumber,
        'manufacturing_date': _manufacturingDate?.toIso8601String().split('T')[0],
        'expiry_date': _expiryDate?.toIso8601String().split('T')[0],
        'current_stock': _currentStock,
        'purchase_price_at_batch': _purchasePrice,
      });
      if (mounted) {
        ref.invalidate(productDetailProvider(widget.productId));
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to add batch: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Batch'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                decoration: const InputDecoration(labelText: 'Batch Number'),
                validator: (v) => v == null || v.isEmpty ? 'Required' : null,
                onSaved: (v) => _batchNumber = v!,
              ),
              TextFormField(
                decoration: const InputDecoration(labelText: 'Current Stock'),
                keyboardType: TextInputType.number,
                validator: (v) => v == null || int.tryParse(v) == null ? 'Invalid integer' : null,
                onSaved: (v) => _currentStock = int.parse(v!),
              ),
              TextFormField(
                decoration: const InputDecoration(labelText: 'Purchase Price (Optional)'),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                onSaved: (v) => _purchasePrice = v != null && v.isNotEmpty ? double.tryParse(v) : null,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextButton.icon(
                      icon: const Icon(Icons.calendar_today),
                      label: Text(_manufacturingDate == null ? 'Mfg Date' : _manufacturingDate!.toString().split(' ')[0]),
                      onPressed: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: DateTime.now(),
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                        );
                        if (date != null) setState(() => _manufacturingDate = date);
                      },
                    ),
                  ),
                  Expanded(
                    child: TextButton.icon(
                      icon: const Icon(Icons.calendar_today),
                      label: Text(_expiryDate == null ? 'Exp Date' : _expiryDate!.toString().split(' ')[0]),
                      onPressed: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: DateTime.now().add(const Duration(days: 30)),
                          firstDate: DateTime.now(),
                          lastDate: DateTime(2100),
                        );
                        if (date != null) setState(() => _expiryDate = date);
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _submit,
          child: _isLoading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator()) : const Text('Add'),
        ),
      ],
    );
  }
}
