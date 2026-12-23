
import 'package:flutter/material.dart';

import '../../features/dashboard/pages/admin_dashboard_page.dart';
import '../../features/dashboard/pages/gerant_dashboard_page.dart';
import '../../features/dashboard/pages/vendeur_dashboard_page.dart';
import '../../features/dashboard/pages/livreur_dashboard_page.dart';

class NavigationService {
  static Widget pageSelonRole(String role) {
    switch (role) {
      case 'administrateur':
        return const AdminDashboardPage();

      case 'gerant':
        return const GerantDashboardPage();

      case 'vendeur':
        return const VendeurDashboardPage();

      case 'livreur':
        return const LivreurDashboardPage();

      default:
        return const Scaffold(
          body: Center(
            child: Text('Rôle non reconnu.'),
          ),
        );
    }
  }
}
