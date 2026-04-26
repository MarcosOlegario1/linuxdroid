import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../services/distro_manager.dart';
import '../models/distro.dart';
import '../widgets/distro_card.dart';
import '../widgets/header_widget.dart';
import 'terminal_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0F),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const HeaderWidget(),
            Expanded(
              child: Consumer<DistroManager>(
                builder: (context, manager, _) {
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                    itemCount: manager.distros.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, i) {
                      final distro = manager.distros[i];
                      return DistroCard(
                        distro: distro,
                        onInstall: () => _install(context, manager, distro),
                        onLaunch: () => _launch(context, distro),
                        onRemove: () => _confirmRemove(context, manager, distro),
                      ).animate().fadeIn(
                            delay: Duration(milliseconds: 80 * i),
                            duration: 350.ms,
                          ).slideY(begin: 0.1, end: 0);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _install(
      BuildContext context, DistroManager manager, Distro distro) async {
    manager.installDistro(distro);
  }

  void _launch(BuildContext context, Distro distro) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TerminalScreen(distro: distro),
      ),
    );
  }

  Future<void> _confirmRemove(
      BuildContext context, DistroManager manager, Distro distro) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF12121A),
        title: Text('Remove ${distro.name}?',
            style: const TextStyle(color: Colors.white)),
        content: Text(
          'This will delete the rootfs and all data inside it.',
          style: TextStyle(color: Colors.white54),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      manager.removeDistro(distro);
    }
  }
}
