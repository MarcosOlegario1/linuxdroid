enum DistroStatus { notInstalled, downloading, extracting, ready, running, error }

class Distro {
  final String id;
  final String name;
  final String version;
  final String description;
  final String iconEmoji;
  final String rootfsUrl; // URL do rootfs ARM64
  final String rootfsUrlArm; // URL do rootfs ARMv7
  final int rootfsSizeMb;

  DistroStatus status;
  double downloadProgress;
  String? errorMessage;
  String? installPath;

  Distro({
    required this.id,
    required this.name,
    required this.version,
    required this.description,
    required this.iconEmoji,
    required this.rootfsUrl,
    required this.rootfsUrlArm,
    required this.rootfsSizeMb,
    this.status = DistroStatus.notInstalled,
    this.downloadProgress = 0,
    this.errorMessage,
    this.installPath,
  });

  String get statusLabel {
    switch (status) {
      case DistroStatus.notInstalled:
        return 'Not installed';
      case DistroStatus.downloading:
        return 'Downloading... ${(downloadProgress * 100).toStringAsFixed(0)}%';
      case DistroStatus.extracting:
        return 'Extracting rootfs...';
      case DistroStatus.ready:
        return 'Ready';
      case DistroStatus.running:
        return 'Running';
      case DistroStatus.error:
        return 'Error: ${errorMessage ?? "unknown"}';
    }
  }

  bool get isInstalled =>
      status == DistroStatus.ready || status == DistroStatus.running;

  bool get isBusy =>
      status == DistroStatus.downloading || status == DistroStatus.extracting;
}

/// Distros disponíveis com rootfs pré-compilados
final List<Distro> availableDistros = [
  Distro(
    id: 'alpine',
    name: 'Alpine Linux',
    version: '3.19',
    description: 'Leve e minimalista. Perfeita para testes. ~8MB de download.',
    iconEmoji: '🏔️',
    rootfsUrl:
        'https://dl-cdn.alpinelinux.org/alpine/v3.19/releases/aarch64/alpine-minirootfs-3.19.1-aarch64.tar.gz',
    rootfsUrlArm:
        'https://dl-cdn.alpinelinux.org/alpine/v3.19/releases/armv7/alpine-minirootfs-3.19.1-armv7.tar.gz',
    rootfsSizeMb: 8,
  ),
  Distro(
    id: 'ubuntu',
    name: 'Ubuntu',
    version: '22.04 LTS',
    description: 'Popular e completo. Suporte a apt. ~30MB de download.',
    iconEmoji: '🟠',
    rootfsUrl:
        'https://cdimage.ubuntu.com/ubuntu-base/releases/22.04/release/ubuntu-base-22.04-base-arm64.tar.gz',
    rootfsUrlArm:
        'https://cdimage.ubuntu.com/ubuntu-base/releases/22.04/release/ubuntu-base-22.04-base-armhf.tar.gz',
    rootfsSizeMb: 30,
  ),
  Distro(
    id: 'debian',
    name: 'Debian',
    version: '12 Bookworm',
    description: 'Estável e confiável. Base do Ubuntu. ~25MB de download.',
    iconEmoji: '🌀',
    rootfsUrl:
        'https://github.com/termux/proot-distro/releases/download/v4.6.0/debian-aarch64-pd-v4.6.0.tar.xz',
    rootfsUrlArm:
        'https://github.com/termux/proot-distro/releases/download/v4.6.0/debian-arm-pd-v4.6.0.tar.xz',
    rootfsSizeMb: 25,
  ),
  Distro(
    id: 'archlinux',
    name: 'Arch Linux',
    version: 'Rolling',
    description: 'Rolling release. Pacman. Para usuários avançados. ~120MB.',
    iconEmoji: '🔵',
    rootfsUrl:
        'https://github.com/termux/proot-distro/releases/download/v4.6.0/archlinux-aarch64-pd-v4.6.0.tar.xz',
    rootfsUrlArm:
        'https://github.com/termux/proot-distro/releases/download/v4.6.0/archlinux-arm-pd-v4.6.0.tar.xz',
    rootfsSizeMb: 120,
  ),
];
