import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../theme/app_theme.dart';

class SidebarNavItem {
  final String id;
  final String title;
  final IconData icon;
  final bool isAdminOnly;

  const SidebarNavItem({
    required this.id,
    required this.title,
    required this.icon,
    this.isAdminOnly = false,
  });
}

class SidebarNav extends StatelessWidget {
  final String activeTabId;
  final ValueChanged<String> onSelectTab;

  const SidebarNav({
    super.key,
    required this.activeTabId,
    required this.onSelectTab,
  });

  static const List<SidebarNavItem> navItems = [
    SidebarNavItem(id: 'dashboard', title: 'Dashboard', icon: Icons.dashboard_outlined),
    SidebarNavItem(id: 'pos', title: 'POS / Billing', icon: Icons.point_of_sale),
    SidebarNavItem(id: 'products', title: 'Products', icon: Icons.checkroom_outlined, isAdminOnly: true),
    SidebarNavItem(id: 'categories', title: 'Categories & Variants', icon: Icons.style_outlined, isAdminOnly: true),
    SidebarNavItem(id: 'inventory', title: 'Inventory & Alerts', icon: Icons.inventory_2_outlined, isAdminOnly: true),
    SidebarNavItem(id: 'customers', title: 'Customers', icon: Icons.people_outline, isAdminOnly: true),
    SidebarNavItem(id: 'suppliers', title: 'Suppliers', icon: Icons.local_shipping_outlined, isAdminOnly: true),
    SidebarNavItem(id: 'sales_history', title: 'Sales History', icon: Icons.receipt_long_outlined),
    SidebarNavItem(id: 'returns', title: 'Returns & Exchanges', icon: Icons.swap_horiz_rounded, isAdminOnly: true),
    SidebarNavItem(id: 'expenses', title: 'Expenses', icon: Icons.account_balance_wallet_outlined, isAdminOnly: true),
    SidebarNavItem(id: 'reports', title: 'Sales & Profit Reports', icon: Icons.bar_chart_rounded, isAdminOnly: true),
    SidebarNavItem(id: 'settings', title: 'Settings', icon: Icons.settings_outlined, isAdminOnly: true),
    SidebarNavItem(id: 'backup', title: 'Backup & Restore', icon: Icons.backup_outlined, isAdminOnly: true),
  ];

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.currentUser;
    final isAdmin = authProvider.isAdmin;

    final visibleNavItems = navItems.where((item) {
      if (item.isAdminOnly && !isAdmin) {
        return false;
      }
      return true;
    }).toList();

    return Container(
      width: 248,
      decoration: const BoxDecoration(
        color: AppColors.sidebar,
        border: Border(
          right: BorderSide(
            color: AppColors.sidebarBorder,
            width: 1,
          ),
        ),
      ),
      child: Column(
        children: [
          // Brand Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: AppColors.sidebarBorder, width: 1),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF2563EB), Color(0xFF1D4ED8)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.checkroom, color: Colors.white, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'KC STORE',
                        style: GoogleFonts.poppins(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          letterSpacing: 1.4,
                        ),
                      ),
                      Text(
                        'Fashion Retail POS',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: AppColors.sidebarMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Staff Profile Card
          Container(
            margin: const EdgeInsets.fromLTRB(12, 14, 12, 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.sidebarElevated,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.sidebarBorder),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 17,
                  backgroundColor: isAdmin ? const Color(0xFF2563EB) : const Color(0xFF10B981),
                  child: Text(
                    (user?.username.isNotEmpty == true) ? user!.username[0].toUpperCase() : 'U',
                    style: GoogleFonts.inter(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.fullName ?? user?.username ?? 'User',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: (isAdmin ? const Color(0xFF3B82F6) : const Color(0xFF10B981))
                              .withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          (user?.role ?? 'cashier').toUpperCase(),
                          style: GoogleFonts.inter(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                            color: isAdmin ? const Color(0xFF93C5FD) : const Color(0xFF6EE7B7),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Navigation Links
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              itemCount: visibleNavItems.length,
              itemBuilder: (context, index) {
                final item = visibleNavItems[index];
                final isActive = item.id == activeTabId;

                return Container(
                  margin: const EdgeInsets.symmetric(vertical: 2),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => onSelectTab(item.id),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: isActive ? const Color(0xFF2563EB) : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              item.icon,
                              size: 19,
                              color: isActive ? Colors.white : AppColors.sidebarMuted,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                item.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.inter(
                                  fontSize: 13,
                                  fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                                  color: isActive ? Colors.white : const Color(0xFFCBD5E1),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // Logout Footer
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              border: Border(
                top: BorderSide(color: AppColors.sidebarBorder, width: 1),
              ),
            ),
            child: TextButton.icon(
              onPressed: () => authProvider.logout(),
              icon: const Icon(
                Icons.logout,
                size: 18,
                color: Color(0xFFF87171),
              ),
              label: Text(
                'LOGOUT',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: const Color(0xFFFCA5A5),
                ),
              ),
              style: TextButton.styleFrom(
                alignment: Alignment.centerLeft,
                minimumSize: const Size(double.infinity, 42),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
