import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

final GlobalKey<ScaffoldState> rootScaffoldKey = GlobalKey<ScaffoldState>();

class ScaffoldWithNavBar extends StatelessWidget {
  const ScaffoldWithNavBar({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: rootScaffoldKey,
      body: navigationShell,
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(
                color: Colors.blue,
              ),
              child: Text(
                'MedMantra',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                ),
              ),
            ),
            _buildDrawerItem(context, 0, Icons.home, 'Home'),
            _buildDrawerItem(context, 1, Icons.inventory, 'Inventory'),
            ListTile(
              leading: const Icon(Icons.event_busy),
              title: const Text('Expiry Management'),
              onTap: () {
                Navigator.pop(context);
                context.go('/inventory/expiry');
              },
            ),
            ListTile(
              leading: const Icon(Icons.shopping_basket),
              title: const Text('Reorder Suggestions'),
              onTap: () {
                Navigator.pop(context);
                context.go('/inventory/reorder-suggestions');
              },
            ),
            _buildDrawerItem(context, 2, Icons.point_of_sale, 'POS'),
            _buildDrawerItem(context, 3, Icons.receipt, 'Billing'),
            _buildDrawerItem(context, 4, Icons.shopping_cart, 'Purchasing'),
            _buildDrawerItem(context, 5, Icons.analytics, 'Reports'),
            _buildDrawerItem(context, 6, Icons.people, 'Customers'),
            _buildDrawerItem(context, 7, Icons.settings, 'Settings'),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawerItem(BuildContext context, int index, IconData icon, String title) {
    final isSelected = navigationShell.currentIndex == index;
    return ListTile(
      leading: Icon(icon, color: isSelected ? Colors.blue : null),
      title: Text(title, style: TextStyle(color: isSelected ? Colors.blue : null, fontWeight: isSelected ? FontWeight.bold : null)),
      selected: isSelected,
      onTap: () {
        // Close the drawer
        Navigator.pop(context);
        // Navigate
        navigationShell.goBranch(
          index,
          initialLocation: index == navigationShell.currentIndex,
        );
      },
    );
  }
}
