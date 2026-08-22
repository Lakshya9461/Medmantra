import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'scaffold_with_nav_bar.dart';
import '../../features/auth/auth_provider.dart';
import '../../features/auth/login_page.dart';
import '../../features/auth/biometric_lock_screen.dart';
import '../../features/home/home_page.dart';
import '../../features/finance/finance_dashboard_page.dart';
import '../../features/finance/expense_entry_page.dart';
import '../../features/finance/report_viewer_page.dart';
import '../../features/finance/bank_reconciliation_page.dart';
import '../../features/purchasing/po_list_page.dart';
import '../../features/purchasing/po_create_page.dart';
import '../../features/purchasing/po_receive_page.dart';
import '../../features/purchasing/po_reconcile_page.dart';
import '../../features/purchasing/suppliers/supplier_list_page.dart';
import '../../features/purchasing/suppliers/supplier_detail_page.dart';
import '../../features/purchasing/suppliers/supplier_create_page.dart';
import '../../data/models/purchasing.dart';
import '../../features/inventory/product_list_page.dart';
import '../../features/inventory/product_create_page.dart';
import '../../features/inventory/product_detail_page.dart';
import '../../features/inventory/barcode_scanner_page.dart';
import '../../features/reports/reports_page.dart';
import '../../features/settings/settings_page.dart';
import '../../features/pos/pos_page.dart';
import '../../features/pos/invoice_screen.dart';
import '../../features/customers/customer_list_page.dart';
import '../../features/customers/customer_detail_page.dart';
import '../../features/customers/reminder_setup_page.dart';
import '../../features/inventory/expiry_dashboard_page.dart';
import '../../features/inventory/expiry_return_page.dart';
import '../../features/inventory/expiry_clearance_page.dart';
import '../../features/inventory/expiry_disposal_page.dart';
import '../../data/models/expiry.dart';
import '../../data/models/sales.dart';
import '../../features/inventory/stock_take_page.dart';
import '../../features/forecasting/reorder_suggestions_page.dart';
import '../../features/inventory/stock_history_page.dart';

part 'app_router.g.dart';

@riverpod
GoRouter appRouter(AppRouterRef ref) {
  final authState = ref.watch(authControllerProvider);

  return GoRouter(
    initialLocation: '/',
    // Re-evaluate routes when authState changes
    redirect: (context, state) {
      if (authState is AsyncLoading) return null;
      
      final auth = authState.value;
      if (auth == null) return '/login'; // Fallback

      final isGoingToLogin = state.uri.path == '/login';

      if (!auth.isAuthenticated) {
        return isGoingToLogin ? null : '/login';
      }

      if (auth.isLocked) {
        return '/locked';
      }

      if (isGoingToLogin) {
        return '/';
      }

      // RBAC: Staff/Accountant cannot access certain routes
      if (auth.role == 'staff') {
        final restrictedPaths = ['/finance', '/reports', '/settings'];
        if (restrictedPaths.any((path) => state.uri.path.startsWith(path))) {
          return '/'; // Redirect to home if they try to access restricted area
        }
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: '/locked',
        builder: (context, state) => const BiometricLockScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return ScaffoldWithNavBar(navigationShell: navigationShell);
        },
        branches: [
          // Branch 0: Home
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/',
                builder: (context, state) => const HomePage(),
              ),
            ],
          ),
          // Branch 1: Inventory
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/inventory',
                builder: (context, state) => const ProductListPage(),
                routes: [
                  GoRoute(
                    path: 'stock-take',
                    builder: (context, state) => const StockTakePage(),
                  ),
                  GoRoute(
                    path: 'reorder-suggestions',
                    builder: (context, state) => const ReorderSuggestionsPage(),
                  ),
                  GoRoute(
                    path: 'scanner',
                    builder: (context, state) => const BarcodeScannerPage(),
                  ),
                  GoRoute(
                    path: 'expiry',
                    builder: (context, state) => const ExpiryDashboardPage(),
                    routes: [
                      GoRoute(
                        path: 'return',
                        builder: (context, state) => const ExpiryReturnPage(),
                      ),
                      GoRoute(
                        path: 'clearance',
                        builder: (context, state) => const ExpiryClearancePage(),
                      ),
                      GoRoute(
                        path: 'disposal',
                        builder: (context, state) {
                          final batch = state.extra as BatchAlertResponse;
                          return ExpiryDisposalPage(batch: batch);
                        },
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'new',
                    builder: (context, state) => const ProductCreatePage(),
                  ),
                  GoRoute(
                    path: ':id',
                    builder: (context, state) => ProductDetailPage(productId: state.pathParameters['id']!),
                    routes: [
                      GoRoute(
                        path: 'history',
                        builder: (context, state) => StockHistoryPage(productId: state.pathParameters['id']!),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          // Branch 2: POS
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/pos',
                builder: (context, state) => const POSPage(),
                routes: [
                  GoRoute(
                    path: 'invoice',
                    builder: (context, state) => const InvoiceScreen(),
                  ),
                ],
              ),
            ],
          ),
          // Branch 3: Billing
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/billing',
                builder: (context, state) => const FinanceDashboardPage(),
                routes: [
                  GoRoute(
                    path: 'expenses/new',
                    builder: (context, state) => const ExpenseEntryPage(),
                  ),
                  GoRoute(
                    path: 'reports/pl',
                    builder: (context, state) => const ReportViewerPage(reportType: 'pl'),
                  ),
                  GoRoute(
                    path: 'reports/cf',
                    builder: (context, state) => const ReportViewerPage(reportType: 'cf'),
                  ),
                  GoRoute(
                    path: 'reconciliation',
                    builder: (context, state) => const BankReconciliationPage(),
                  ),
                ],
              ),
            ],
          ),
          // Branch 4: Purchasing
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/purchasing',
                builder: (context, state) => const POListPage(),
                routes: [
                  GoRoute(
                    path: 'new',
                    builder: (context, state) {
                      final extra = state.extra as Map<String, dynamic>?;
                      return POCreatePage(
                        initialProduct: extra?['product'],
                        initialQuantity: extra?['quantity'],
                      );
                    },
                  ),
                  GoRoute(
                    path: 'suppliers',
                    builder: (context, state) => const SupplierListPage(),
                    routes: [
                      GoRoute(
                        path: 'new',
                        builder: (context, state) => const SupplierCreatePage(),
                      ),
                      GoRoute(
                        path: ':id',
                        builder: (context, state) => SupplierDetailPage(supplierId: state.pathParameters['id']!),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: ':id/receive',
                    builder: (context, state) => POReceivePage(po: state.extra as PurchaseOrderOut),
                  ),
                  GoRoute(
                    path: ':id/reconcile',
                    builder: (context, state) => POReconcilePage(po: state.extra as PurchaseOrderOut),
                  ),
                ],
              ),
            ],
          ),
          // Branch 5: Reports
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/reports',
                builder: (context, state) => const ReportsPage(),
              ),
            ],
          ),
          // Branch 6: Customers
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/customers',
                builder: (context, state) => const CustomerListPage(),
                routes: [
                  GoRoute(
                    path: ':id',
                    builder: (context, state) {
                      final id = state.pathParameters['id']!;
                      return CustomerDetailPage(id: id);
                    },
                  ),
                  GoRoute(
                    path: ':id/reminders/new',
                    builder: (context, state) {
                      final id = state.pathParameters['id']!;
                      final sale = state.extra as Sale;
                      return ReminderSetupPage(customerId: id, sale: sale);
                    },
                  ),
                ],
              ),
            ],
          ),
          // Branch 7: Settings
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (context, state) => const SettingsPage(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
