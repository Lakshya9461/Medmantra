import 'package:flutter/material.dart';
import '../../core/routing/scaffold_with_nav_bar.dart';

class ReportsPage extends StatelessWidget {
  const ReportsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.menu),
          onPressed: () => rootScaffoldKey.currentState?.openDrawer(),
        ),
        title: const Text('Reports'),
      ),
      body: const Center(child: Text('Reports Page')),
    );
  }
}
