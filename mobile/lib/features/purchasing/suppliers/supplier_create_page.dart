import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../data/remote/api_client.dart';
import 'supplier_list_page.dart';

class SupplierCreatePage extends ConsumerStatefulWidget {
  const SupplierCreatePage({super.key});

  @override
  ConsumerState<SupplierCreatePage> createState() => _SupplierCreatePageState();
}

class _SupplierCreatePageState extends ConsumerState<SupplierCreatePage> {
  final _formKey = GlobalKey<FormState>();
  
  final _nameController = TextEditingController();
  final _contactController = TextEditingController();
  final _gstController = TextEditingController();
  final _addressController = TextEditingController();
  final _drugLicenseController = TextEditingController();
  final _paymentTermsController = TextEditingController();

  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _contactController.dispose();
    _gstController.dispose();
    _addressController.dispose();
    _drugLicenseController.dispose();
    _paymentTermsController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final client = ref.read(apiClientProvider);
      await client.createSupplier({
        'name': _nameController.text,
        'contact_details': _contactController.text.isEmpty ? null : _contactController.text,
        'gst_number': _gstController.text.isEmpty ? null : _gstController.text,
        'address': _addressController.text.isEmpty ? null : _addressController.text,
        'drug_license_number': _drugLicenseController.text.isEmpty ? null : _drugLicenseController.text,
        'payment_terms': _paymentTermsController.text.isEmpty ? null : _paymentTermsController.text,
        // The backend uses the current user's pharmacy_id automatically
      });

      if (mounted) {
        ref.invalidate(supplierListProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Supplier created successfully')),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to create supplier: $e')),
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Supplier'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Supplier Name *'),
                validator: (val) => (val == null || val.isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _contactController,
                decoration: const InputDecoration(labelText: 'Contact Details (Phone/Email)'),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _gstController,
                decoration: const InputDecoration(labelText: 'GST Number'),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _addressController,
                decoration: const InputDecoration(labelText: 'Address'),
                maxLines: 2,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _drugLicenseController,
                decoration: const InputDecoration(labelText: 'Drug License Number'),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _paymentTermsController,
                decoration: const InputDecoration(labelText: 'Payment Terms (e.g., Net 30, Cash)'),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _isLoading ? null : _submit,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _isLoading
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Save Supplier'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
