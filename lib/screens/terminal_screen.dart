import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_pty/flutter_pty.dart';
import 'package:provider/provider.dart';
import 'package:xterm/xterm.dart';

import '../models/distro.dart';
import '../services/distro_manager.dart';

class TerminalScreen extends StatefulWidget {
  final Distro distro;

  const TerminalScreen({super.key, required this.distro});

  @override
  State<TerminalScreen> createState() => _TerminalScreenState();
}

class _TerminalScreenState extends State<TerminalScreen> {
  late Terminal _terminal;
  Pty? _pty;
  bool _launched = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _terminal = Terminal(maxLines: 10000);
    WidgetsBinding.instance.addPostFrameCallback((_) => _startSession());
  }

  Future<void> _startSession() async {
    final manager = context.read<DistroManager>();

    if (!manager.prootAvailable) {
      setState(() {
        _error =
            'proot binary not found.\nPlease add proot-arm64/proot-arm to assets/.\nSee README for instructions.';
      });
      _printToTerminal(_error!);
      return;
    }

    final cmd = manager.getLaunchCommand(widget.distro);

    try {
      _pty = Pty.start(
        cmd.first,
        arguments: cmd.sublist(1),
        environment: {
          'TERM': 'xterm-256color',
          'HOME': '/root',
          'SHELL': '/bin/sh',
          'USER': 'root',
          'LANG': 'C.UTF-8',
        },
        columns: _terminal.viewWidth,
        rows: _terminal.viewHeight,
      );

      _pty!.output.listen((data) {
        _terminal.write(Uint8List.fromList(data));
      });

      _terminal.onOutput = (data) {
        _pty!.write(Uint8List.fromList(utf8.encode(data)));
      };

      _terminal.onResize = (w, h, pw, ph) {
        _pty!.resize(h, w);
      };

      setState(() => _launched = true);
    } catch (e) {
      setState(() => _error = e.toString());
      _printToTerminal('\r\n\x1b[31m[LinuxDroid] Failed to start session: $e\x1b[0m\r\n');
    }
  }

  void _printToTerminal(String msg) {
    for (final line in msg.split('\n')) {
      _terminal.write(Uint8List.fromList(utf8.encode('$line\r\n')));
    }
  }

  @override
  void dispose() {
    _pty?.kill();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0A0F),
        foregroundColor: const Color(0xFF00FF88),
        title: Row(
          children: [
            Text(widget.distro.iconEmoji, style: const TextStyle(fontSize: 18)),
            const SizedBox(width: 8),
            Text(
              '${widget.distro.name} shell',
              style: const TextStyle(
                fontSize: 14,
                fontFamily: 'JetBrainsMono',
                color: Color(0xFF00FF88),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFF00FF88).withOpacity(0.15),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                _launched ? 'RUNNING' : 'STARTING',
                style: const TextStyle(
                  fontSize: 10,
                  color: Color(0xFF00FF88),
                  letterSpacing: 1,
                ),
              ),
            ),
          ],
        ),
        actions: [
          // Botão para enviar Ctrl+C
          IconButton(
            icon: const Icon(Icons.stop_circle_outlined, size: 20),
            tooltip: 'Send Ctrl+C',
            onPressed: () {
              _pty?.write(Uint8List.fromList([3])); // ETX
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout, size: 20),
            tooltip: 'Exit (Ctrl+D)',
            onPressed: () {
              _pty?.write(Uint8List.fromList([4])); // EOT
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: TerminalView(
              _terminal,
              theme: TerminalTheme(
                cursor: const Color(0xFF00FF88),
                selection: const Color(0xFF00FF8844),
                foreground: const Color(0xFFE0FFE8),
                background: Colors.black,
                black: Colors.black,
                red: const Color(0xFFFF4466),
                green: const Color(0xFF00FF88),
                yellow: const Color(0xFFFFDD00),
                blue: const Color(0xFF00C8FF),
                magenta: const Color(0xFFDD88FF),
                cyan: const Color(0xFF00FFCC),
                white: const Color(0xFFDDDDDD),
                brightBlack: const Color(0xFF555555),
                brightRed: const Color(0xFFFF6688),
                brightGreen: const Color(0xFF88FFAA),
                brightYellow: const Color(0xFFFFEE44),
                brightBlue: const Color(0xFF44CCFF),
                brightMagenta: const Color(0xFFEEAAFF),
                brightCyan: const Color(0xFF44FFDD),
                brightWhite: Colors.white,
                searchHitBackground: const Color(0xFFFFDD0044),
                searchHitBackgroundCurrent: const Color(0xFFFFDD0088),
                searchHitForeground: Colors.white,
              ),
              textStyle: const TerminalStyle(
                fontSize: 13,
                fontFamily: 'JetBrainsMono',
              ),
              padding: const EdgeInsets.all(8),
            ),
          ),
          // Quick action bar
          _buildQuickBar(),
        ],
      ),
    );
  }

  Widget _buildQuickBar() {
    final quickCmds = [
      ('Tab', '\t'),
      ('↑', '\x1b[A'),
      ('↓', '\x1b[B'),
      ('Ctrl+C', String.fromCharCode(3)),
      ('Ctrl+L', String.fromCharCode(12)),
      ('Ctrl+D', String.fromCharCode(4)),
    ];

    return Container(
      color: const Color(0xFF0A0A0F),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: quickCmds.map((pair) {
            return Padding(
              padding: const EdgeInsets.only(right: 6),
              child: _QuickKey(
                label: pair.$1,
                onTap: () => _pty?.write(Uint8List.fromList(pair.$2.codeUnits)),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _QuickKey extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _QuickKey({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFF1A1A24),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: const Color(0xFF00FF88).withOpacity(0.25),
          ),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: Color(0xFF00FF88),
            fontSize: 11,
            fontFamily: 'JetBrainsMono',
          ),
        ),
      ),
    );
  }
}
