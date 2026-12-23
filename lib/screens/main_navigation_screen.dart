import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/sidebar.dart';
import 'backup_screen.dart';
import 'categories_screen.dart';
import 'customers_screen.dart';
import 'dashboard_screen.dart';
import 'expenses_screen.dart';
import 'inventory_screen.dart';
import 'pos_screen.dart';
import 'products_screen.dart';
import 'reports_screen.dart';
import 'returns_screen.dart';
import 'sales_history_screen.dart';
import 'settings_screen.dart';
import 'suppliers_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  String _activeTabId = 'dashboard';

  void _onSelectTab(String tabId) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    // Verify role permissions
    final item = SidebarNav.navItems.firstWhere(
      (nav) => nav.id == tabId,
      orElse: () => SidebarNav.navItems.first,
    );

    if (item.isAdminOnly && !authProvider.isAdmin) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Access Restricted: Cashier account cannot access this module.'),
          backgroundColor: AppColors.error,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    setState(() {
      _activeTabId = tabId;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Row(
        children: [
          // Permanent Dark Navy Sidebar
          SidebarNav(
            activeTabId: _activeTabId,
            onSelectTab: _onSelectTab,
          ),

          // Main View Content Area
          Expanded(
            child: _buildBodyContent(),
          ),
        ],
      ),
    );
  }

  Widget _buildBodyContent() {
    switch (_activeTabId) {
      case 'dashboard':
        return DashboardScreen(onNavigateToTab: _onSelectTab);
      case 'pos':
        return const PosScreen();
      case 'products':
        return const ProductsScreen();
      case 'categories':
        return const CategoriesScreen();
      case 'inventory':
        return const InventoryScreen();
      case 'customers':
        return const CustomersScreen();
      case 'suppliers':
        return const SuppliersScreen();
      case 'sales_history':
        return const SalesHistoryScreen();
      case 'returns':
        return const ReturnsScreen();
      case 'expenses':
        return const ExpensesScreen();
      case 'reports':
        return const ReportsScreen();
      case 'settings':
        return const SettingsScreen();
      case 'backup':
        return const BackupScreen();
      default:
        return DashboardScreen(onNavigateToTab: _onSelectTab);
    }
  }
}
