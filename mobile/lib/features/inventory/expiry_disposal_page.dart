import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:go_router/go_router.dart';
import '../../data/remote/api_client.dart';
import '../../data/models/expiry.dart';

class ExpiryDisposalPage extends ConsumerStatefulWidget {
  final BatchAlertResponse batch;

  const ExpiryDisposalPage({super.key, required this.batch});

  @override
  ConsumerState<ExpiryDisposalPage> createState() => _ExpiryDisposalPageState();
}

class _ExpiryDisposalPageState extends ConsumerState<ExpiryDisposalPage> {
  final _quantityController = TextEditingController();
  final _witnessController = TextEditingController();
  final _picker = ImagePicker();
  File? _imageFile;
  bool _isLoading = false;

  @override
  void dispose() {
    _quantityController.dispose();
    _witnessController.dispose();
    super.dispose();
  }

  Future<void> _takePicture() async {
    final picked = await _picker.pickImage(source: ImageSource.camera);
    if (picked != null) {
      setState(() {
        _imageFile = File(picked.path);
      });
    }
  }

  Future<void> _submitDisposal() async {
    if (_imageFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please capture a photo as proof.')),
      );
      return;
    }
    final quantity = int.tryParse(_quantityController.text);
    if (quantity == null || quantity <= 0 || quantity > widget.batch.currentStock) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid quantity.')),
      );
      return;
    }
    if (_witnessController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Witness name is required.')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final client = ref.read(apiClientProvider);
      await client.recordDisposal(
        batchId: widget.batch.batchId,
        quantity: quantity,
        witnessName: _witnessController.text.trim(),
        photoPath: _imageFile!.path,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Disposal recorded successfully!')),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed: $e')),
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
      appBar: AppBar(title: const Text('Record Disposal')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Product: ${widget.batch.productName}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text('Batch: ${widget.batch.batchNumber} | Stock: ${widget.batch.currentStock}'),
            const SizedBox(height: 24),
            TextField(
              controller: _quantityController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Quantity to Dispose',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _witnessController,
              decoration: const InputDecoration(
                labelText: 'Witness Name / Supervisor',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            if (_imageFile != null)
              Image.file(_imageFile!, height: 200, fit: BoxFit.cover)
            else
              Container(
                height: 200,
                color: Colors.grey.shade200,
                child: const Center(child: Text('No photo captured')),
              ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              icon: const Icon(Icons.camera_alt),
              label: const Text('Capture Proof Photo'),
              onPressed: _takePicture,
            ),
            const SizedBox(height: 32),
            _isLoading
                ? const Center(child: CircularProgressIndicator())
                : FilledButton(
                    onPressed: _submitDisposal,
                    child: const Text('Submit Disposal'),
                  ),
          ],
        ),
      ),
    );
  }
}
