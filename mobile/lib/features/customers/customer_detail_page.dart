import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import '../../data/remote/api_client.dart';
import '../../data/models/customer.dart';
import '../../data/models/sales.dart';

final customerProvider = FutureProvider.family<Customer, String>((ref, id) async {
  final client = ref.watch(apiClientProvider);
  return client.getCustomer(id);
});

final customerHistoryProvider = FutureProvider.family<List<Sale>, String>((ref, id) async {
  final client = ref.watch(apiClientProvider);
  return client.getCustomerPurchaseHistory(id);
});

final customerPrescriptionsProvider = FutureProvider.family<List<Prescription>, String>((ref, id) async {
  final client = ref.watch(apiClientProvider);
  return client.getCustomerPrescriptions(id);
});

final customerRemindersProvider = FutureProvider.family<List<Reminder>, String>((ref, id) async {
  final client = ref.watch(apiClientProvider);
  return client.getCustomerReminders(id);
});

class CustomerDetailPage extends ConsumerWidget {
  final String id;
  const CustomerDetailPage({super.key, required this.id});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final customerAsync = ref.watch(customerProvider(id));

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: customerAsync.when(
            data: (customer) => Text(customer.name),
            loading: () => const Text('Loading...'),
            error: (_, __) => const Text('Error'),
          ),
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Overview'),
              Tab(text: 'Purchase History'),
              Tab(text: 'Prescriptions'),
              Tab(text: 'Reminders'),
            ],
          ),
        ),
        body: customerAsync.when(
          data: (customer) {
            return TabBarView(
              children: [
                _buildOverviewTab(context, ref, customer),
                _buildHistoryTab(context, ref, customer.id),
                _buildPrescriptionsTab(context, ref, customer.id),
                _buildRemindersTab(context, ref, customer.id),
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, stack) => Center(child: Text('Error: $err')),
        ),
      ),
    );
  }

  Widget _buildOverviewTab(BuildContext context, WidgetRef ref, Customer customer) {
    return ListView(
      padding: const EdgeInsets.all(16.0),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Contact Information', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.phone),
                  title: const Text('Phone'),
                  subtitle: Text(customer.phone ?? 'Not provided'),
                ),
                ListTile(
                  leading: const Icon(Icons.home),
                  title: const Text('Address'),
                  subtitle: Text(customer.address ?? 'Not provided'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Account Summary', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.account_balance_wallet, color: Colors.red),
                  title: const Text('Credit Balance'),
                  subtitle: Text('₹${customer.creditBalance.toStringAsFixed(2)}'),
                ),
                ListTile(
                  leading: const Icon(Icons.star, color: Colors.orange),
                  title: const Text('Loyalty Points'),
                  subtitle: Text('${customer.loyaltyPoints} points available'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHistoryTab(BuildContext context, WidgetRef ref, String customerId) {
    final historyAsync = ref.watch(customerHistoryProvider(customerId));
    return historyAsync.when(
      data: (sales) {
        if (sales.isEmpty) return const Center(child: Text('No purchase history.'));
        return ListView.builder(
          itemCount: sales.length,
          itemBuilder: (context, index) {
            final sale = sales[index];
            final dateStr = DateFormat('MMM d, yyyy - h:mm a').format(sale.createdAt);
            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: ListTile(
                title: Text(sale.invoiceNumber ?? 'Sale'),
                subtitle: Text(dateStr),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('₹${sale.grandTotal.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text(sale.status.name.toUpperCase(), style: const TextStyle(fontSize: 12, color: Colors.grey)),
                  ],
                ),
                onTap: () {
                  context.push('/customers/$customerId/reminders/new', extra: sale);
                },
              ),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, stack) => Center(child: Text('Error: $err')),
    );
  }

  Widget _buildPrescriptionsTab(BuildContext context, WidgetRef ref, String customerId) {
    final prescriptionsAsync = ref.watch(customerPrescriptionsProvider(customerId));
    return Column(
      children: [
        Expanded(
          child: prescriptionsAsync.when(
            data: (prescriptions) {
              if (prescriptions.isEmpty) return const Center(child: Text('No prescriptions uploaded.'));
              return GridView.builder(
                padding: const EdgeInsets.all(16.0),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 16.0,
                  mainAxisSpacing: 16.0,
                ),
                itemCount: prescriptions.length,
                itemBuilder: (context, index) {
                  final prescription = prescriptions[index];
                  return Card(
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.network(prescription.imageUrl, fit: BoxFit.cover),
                        Positioned(
                          bottom: 0,
                          left: 0,
                          right: 0,
                          child: Container(
                            color: Colors.black54,
                            padding: const EdgeInsets.all(8.0),
                            child: Text(
                              DateFormat('MMM d, yyyy').format(prescription.uploadedAt),
                              style: const TextStyle(color: Colors.white, fontSize: 12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, stack) => Center(child: Text('Error: $err')),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: ElevatedButton.icon(
            onPressed: () {
              // Future: Image picker logic
            },
            icon: const Icon(Icons.upload_file),
            label: const Text('Upload Prescription'),
          ),
        ),
      ],
    );
  }

  Widget _buildRemindersTab(BuildContext context, WidgetRef ref, String customerId) {
    final remindersAsync = ref.watch(customerRemindersProvider(customerId));
    return remindersAsync.when(
      data: (reminders) {
        if (reminders.isEmpty) return const Center(child: Text('No active reminders.'));
        return ListView.builder(
          itemCount: reminders.length,
          itemBuilder: (context, index) {
            final reminder = reminders[index];
            final dueStr = DateFormat('MMM d, yyyy').format(reminder.nextDueDate);
            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: ListTile(
                leading: const Icon(Icons.alarm, color: Colors.blue),
                title: Text(reminder.medicineName),
                subtitle: Text('Due: $dueStr (Every ${reminder.frequencyDays} days)'),
                trailing: reminder.isActive 
                    ? const Chip(label: Text('Active', style: TextStyle(fontSize: 12)), backgroundColor: Colors.lightGreenAccent)
                    : const Chip(label: Text('Inactive', style: TextStyle(fontSize: 12))),
              ),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, stack) => Center(child: Text('Error: $err')),
    );
  }
}
