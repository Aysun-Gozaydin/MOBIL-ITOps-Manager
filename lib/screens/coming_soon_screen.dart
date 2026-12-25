import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_menu.dart';
import '../core/permissions.dart';
import '../models/enums.dart';
import '../providers/auth_provider.dart';
import '../widgets/async_view.dart';

/// Henüz yazılmamış bölümün boş sayfası; sahte veri göstermez.
/// Son modül yazılınca silinecek (docs/modules/dashboard.md).
class ComingSoonScreen extends StatelessWidget {
  const ComingSoonScreen({super.key, required this.section});

  final AppSection section;

  @override
  Widget build(BuildContext context) {
    final role = context.select<AuthProvider, UserRole?>((a) => a.user?.role);
    if (role == null) return const Scaffold();
    return Scaffold(
      appBar: AppBar(title: Text(section.label(role))),
      body: StatusMessage(
        icon: section.icon,
        message: 'Bu bölüm sonraki adımda eklenecek',
      ),
    );
  }
}
