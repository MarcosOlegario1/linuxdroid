import 'dart:io';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:dio/dio.dart';
import 'package:archive/archive_io.dart';

import '../models/distro.dart';

class DistroManager extends ChangeNotifier {
  final List<Distro> distros = List.from(availableDistros);
  String? _prootBinaryPath;
  final Dio _dio = Dio();

  DistroManager() {
    _init();
  }

  Future<void> _init() async {
    await _extractProotBinary();
    await _detectInstalledDistros();
  }

  // ---------------------------------------------------------------------------
  // proot binary — empacotado em assets/proot-arm64 e assets/proot-arm
  // ---------------------------------------------------------------------------
  Future<void> _extractProotBinary() async {
    final dir = await getApplicationSupportDirectory();
    final binDir = Directory(p.join(dir.path, 'bin'));
    await binDir.create(recursive: true);

    final prootPath = p.join(binDir.path, 'proot');
    final prootFile = File(prootPath);

    if (!prootFile.existsSync()) {
      final abi = await _getAbi();
      final assetName = abi == 'arm64-v8a' ? 'proot-arm64' : 'proot-arm';

      try {
        // Tenta carregar do bundle — só funciona se assets estiver declarado no pubspec
        final data = await rootBundle.load('assets/$assetName');
        final bytes = data.buffer.asUint8List();
        await prootFile.writeAsBytes(bytes);
        await Process.run('chmod', ['+x', prootPath]);
        debugPrint('proot extracted to $prootPath');
      } catch (e) {
        // Asset não encontrado — usuário precisa adicionar o binário manualmente
        debugPrint('[LinuxDroid] proot asset not found: $e');
        debugPrint('[LinuxDroid] Add assets/$assetName and declare it in pubspec.yaml');
        // Não define _prootBinaryPath — prootAvailable retornará false
        return;
      }
    }

    _prootBinaryPath = prootPath;
  }

  Future<String> _getAbi() async {
    try {
      final result = await Process.run('getprop', ['ro.product.cpu.abi']);
      return result.stdout.toString().trim();
    } catch (_) {
      return 'arm64-v8a';
    }
  }

  // ---------------------------------------------------------------------------
  // Detectar distros já instaladas
  // ---------------------------------------------------------------------------
  Future<void> _detectInstalledDistros() async {
    final dir = await getApplicationSupportDirectory();

    for (final distro in distros) {
      final distroDir = Directory(p.join(dir.path, 'distros', distro.id));
      if (distroDir.existsSync()) {
        distro.status = DistroStatus.ready;
        distro.installPath = distroDir.path;
      }
    }
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Instalar distro: download + extração
  // ---------------------------------------------------------------------------
  Future<void> installDistro(Distro distro) async {
    if (distro.isBusy) return;

    final dir = await getApplicationSupportDirectory();
    final distroDir = Directory(p.join(dir.path, 'distros', distro.id));
    final tarPath = p.join(dir.path, 'downloads', '${distro.id}.tar.gz');

    await Directory(p.join(dir.path, 'downloads')).create(recursive: true);
    await distroDir.create(recursive: true);

    // --- Download ---
    distro.status = DistroStatus.downloading;
    distro.downloadProgress = 0;
    notifyListeners();

    final abi = await _getAbi();
    final url = abi == 'arm64-v8a' ? distro.rootfsUrl : distro.rootfsUrlArm;

    try {
      await _dio.download(
        url,
        tarPath,
        onReceiveProgress: (received, total) {
          if (total > 0) {
            distro.downloadProgress = received / total;
            notifyListeners();
          }
        },
        options: Options(
          followRedirects: true,
          validateStatus: (s) => s != null && s < 400,
        ),
      );
    } catch (e) {
      distro.status = DistroStatus.error;
      distro.errorMessage = 'Download failed: $e';
      notifyListeners();
      return;
    }

    // --- Extração ---
    distro.status = DistroStatus.extracting;
    notifyListeners();

    try {
      await _extractTar(tarPath, distroDir.path);
      await _setupDistro(distro, distroDir.path);
    } catch (e) {
      distro.status = DistroStatus.error;
      distro.errorMessage = 'Extraction failed: $e';
      notifyListeners();
      return;
    }

    // Cleanup download
    final tarFile = File(tarPath);
    if (tarFile.existsSync()) await tarFile.delete();

    distro.status = DistroStatus.ready;
    distro.installPath = distroDir.path;
    notifyListeners();
  }

  Future<void> _extractTar(String tarPath, String destDir) async {
    // Usa o tar nativo do Android (disponível em /system/bin/tar ou busybox)
    final tarBins = ['/system/bin/tar', '/usr/bin/tar', 'tar'];

    for (final tar in tarBins) {
      final result = await Process.run(tar, [
        'xf', tarPath,
        '-C', destDir,
        '--no-same-owner',
      ]);

      if (result.exitCode == 0) return;
    }

    // Fallback: usa o pacote archive do Dart (mais lento mas sem deps externas)
    await compute(_extractWithDart, {'src': tarPath, 'dest': destDir});
  }

  static Future<void> _extractWithDart(Map<String, String> args) async {
    final inputStream = InputFileStream(args['src']!);
    final archive = TarDecoder().decodeBytes(
      GZipDecoder().decodeBuffer(inputStream),
    );

    for (final file in archive) {
      final outPath = p.join(args['dest']!, file.name);
      if (file.isFile) {
        final outFile = File(outPath);
        await outFile.create(recursive: true);
        await outFile.writeAsBytes(file.content as List<int>);
      } else {
        await Directory(outPath).create(recursive: true);
      }
    }
  }

  /// Configura arquivos essenciais dentro do rootfs (resolv.conf, etc.)
  Future<void> _setupDistro(Distro distro, String rootPath) async {
    // DNS
    final resolv = File(p.join(rootPath, 'etc', 'resolv.conf'));
    await resolv.parent.create(recursive: true);
    if (!resolv.existsSync()) {
      await resolv.writeAsString('nameserver 8.8.8.8\nnameserver 1.1.1.1\n');
    }

    // hostname
    final hostname = File(p.join(rootPath, 'etc', 'hostname'));
    if (!hostname.existsSync()) {
      await hostname.writeAsString('linuxdroid\n');
    }
  }

  // ---------------------------------------------------------------------------
  // Remover distro
  // ---------------------------------------------------------------------------
  Future<void> removeDistro(Distro distro) async {
    if (distro.installPath != null) {
      final dir = Directory(distro.installPath!);
      if (dir.existsSync()) await dir.delete(recursive: true);
    }
    distro.status = DistroStatus.notInstalled;
    distro.installPath = null;
    distro.errorMessage = null;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Obter comando proot para lançar a distro
  // ---------------------------------------------------------------------------
  /// Retorna o comando completo para iniciar um shell na distro via proot.
  /// Este comando é passado ao flutter_pty para abrir um PTY real.
  List<String> getLaunchCommand(Distro distro) {
    final rootPath = distro.installPath!;
    final proot = _prootBinaryPath ?? 'proot';

    return [
      proot,
      '--rootfs=$rootPath',
      '-0',                           // simula root (uid 0)
      '-w', '/root',                  // working directory inicial
      '-b', '/dev',                   // bind /dev
      '-b', '/proc',                  // bind /proc
      '-b', '/sys',                   // bind /sys
      '-b', '/dev/urandom:/dev/random',
      '--kill-on-exit',
      '/bin/sh', '-c',
      _getShellCommand(distro.id),
    ];
  }

  String _getShellCommand(String distroId) {
    // Alpine usa /bin/sh, Ubuntu/Debian/Arch usam /bin/bash
    if (distroId == 'alpine') {
      return 'export HOME=/root TERM=xterm-256color PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin && /bin/sh';
    }
    return 'export HOME=/root TERM=xterm-256color PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin && /bin/bash';
  }

  String? get prootBinaryPath => _prootBinaryPath;

  bool get prootAvailable {
    if (_prootBinaryPath == null) return false;
    return File(_prootBinaryPath!).existsSync();
  }
}
