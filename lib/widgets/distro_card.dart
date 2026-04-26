import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../models/distro.dart';

class DistroCard extends StatelessWidget {
  final Distro distro;
  final VoidCallback onInstall;
  final VoidCallback onLaunch;
  final VoidCallback onRemove;

  const DistroCard({
    super.key,
    required this.distro,
    required this.onInstall,
    required this.onLaunch,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF12121A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: distro.isInstalled
              ? const Color(0xFF00FF88).withOpacity(0.3)
              : const Color(0xFF00FF88).withOpacity(0.08),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row
            Row(
              children: [
                Text(distro.iconEmoji, style: const TextStyle(fontSize: 28)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        distro.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'JetBrainsMono',
                        ),
                      ),
                      Text(
                        distro.version,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.4),
                          fontSize: 12,
                          fontFamily: 'JetBrainsMono',
                        ),
                      ),
                    ],
                  ),
                ),
                // Status badge
                _StatusBadge(status: distro.status),
              ],
            ),

            const SizedBox(height: 10),

            // Description
            Text(
              distro.description,
              style: TextStyle(
                color: Colors.white.withOpacity(0.5),
                fontSize: 12,
                fontFamily: 'JetBrainsMono',
                height: 1.5,
              ),
            ),

            // Progress bar when downloading
            if (distro.status == DistroStatus.downloading) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: distro.downloadProgress,
                  backgroundColor: const Color(0xFF1E1E2E),
                  valueColor: const AlwaysStoppedAnimation(Color(0xFF00FF88)),
                  minHeight: 4,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${(distro.downloadProgress * 100).toStringAsFixed(1)}% — ${distro.rootfsSizeMb}MB total',
                style: const TextStyle(
                  color: Color(0xFF00FF88),
                  fontSize: 10,
                  fontFamily: 'JetBrainsMono',
                ),
              ),
            ],

            // Extracting spinner
            if (distro.status == DistroStatus.extracting) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  const SizedBox(
                    width: 12,
                    height: 12,
                    child: CircularProgressIndicator(
                      strokeWidth: 1.5,
                      color: Color(0xFF00FF88),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Extracting rootfs, please wait...',
                    style: TextStyle(
                      color: Color(0xFF00FF88),
                      fontSize: 11,
                      fontFamily: 'JetBrainsMono',
                    ),
                  ),
                ],
              ),
            ],

            // Error message
            if (distro.status == DistroStatus.error) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: Colors.red.withOpacity(0.3)),
                ),
                child: Text(
                  distro.errorMessage ?? 'Unknown error',
                  style: const TextStyle(
                    color: Color(0xFFFF4466),
                    fontSize: 11,
                    fontFamily: 'JetBrainsMono',
                  ),
                ),
              ),
            ],

            const SizedBox(height: 14),

            // Action buttons
            Row(
              children: [
                if (!distro.isInstalled && !distro.isBusy)
                  _ActionButton(
                    label: 'Install',
                    icon: Icons.download_outlined,
                    color: const Color(0xFF00FF88),
                    onTap: onInstall,
                  ),

                if (distro.status == DistroStatus.error)
                  _ActionButton(
                    label: 'Retry',
                    icon: Icons.refresh,
                    color: const Color(0xFFFFDD00),
                    onTap: onInstall,
                  ),

                if (distro.isInstalled) ...[
                  _ActionButton(
                    label: 'Launch',
                    icon: Icons.terminal,
                    color: const Color(0xFF00FF88),
                    onTap: onLaunch,
                  ),
                  const SizedBox(width: 8),
                  _ActionButton(
                    label: 'Remove',
                    icon: Icons.delete_outline,
                    color: const Color(0xFFFF4466),
                    outlined: true,
                    onTap: onRemove,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final bool outlined;

  const _ActionButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
    this.outlined = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: outlined ? Colors.transparent : color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withOpacity(outlined ? 0.5 : 0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontFamily: 'JetBrainsMono',
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final DistroStatus status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    Color color;
    String label;

    switch (status) {
      case DistroStatus.notInstalled:
        color = Colors.white24;
        label = '○ not installed';
      case DistroStatus.downloading:
        color = const Color(0xFF00C8FF);
        label = '⬇ downloading';
      case DistroStatus.extracting:
        color = const Color(0xFFFFDD00);
        label = '⟳ extracting';
      case DistroStatus.ready:
        color = const Color(0xFF00FF88);
        label = '● ready';
      case DistroStatus.running:
        color = const Color(0xFF00FF88);
        label = '▶ running';
      case DistroStatus.error:
        color = const Color(0xFFFF4466);
        label = '✕ error';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontFamily: 'JetBrainsMono',
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
