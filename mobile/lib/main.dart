import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/network/dio_client.dart';
import 'data/remote/api_client.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Test API Connectivity
  try {
    final client = ApiClient(dio: DioClient.instance.dio);
    final productsResponse = await client.getProducts();
    debugPrint('Successfully fetched ${productsResponse.items.length} products from backend!');
    for (var p in productsResponse.items.take(3)) {
      debugPrint('- ${p.name} (MRP: ${p.mrp})');
    }
  } catch (e) {
    debugPrint('Failed to fetch from backend: $e');
  }

  runApp(
    // ProviderScope is the root widget required by Riverpod.
    // All providers declared in the app are scoped under this widget.
    const ProviderScope(
      child: MedMantraApp(),
    ),
  );
}
