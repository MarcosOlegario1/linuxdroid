import 'package:flutter_test/flutter_test.dart';
import 'package:linuxdroid/models/distro.dart';

void main() {
  test('available distro catalog includes the supported distributions', () {
    expect(availableDistros.map((distro) => distro.id), [
      'alpine',
      'ubuntu',
      'debian',
      'archlinux',
    ]);
  });

  test('distro status labels describe install progress', () {
    final distro = Distro(
      id: 'test',
      name: 'Test Linux',
      version: '1.0',
      description: 'Test distribution',
      iconEmoji: 'T',
      rootfsUrl: 'https://example.com/rootfs-arm64.tar.gz',
      rootfsUrlArm: 'https://example.com/rootfs-arm.tar.gz',
      rootfsSizeMb: 1,
      status: DistroStatus.downloading,
      downloadProgress: 0.42,
    );

    expect(distro.statusLabel, 'Downloading... 42%');

    distro.status = DistroStatus.ready;
    expect(distro.isInstalled, isTrue);
    expect(distro.isBusy, isFalse);
  });
}
