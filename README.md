# 🐧 LinuxDroid

App Flutter para rodar distribuições Linux no Android usando **proot** (sem root necessário).

## Política de quota e escopo

A parte de **servidor**, integrações com **Slack** e, de forma geral, o **escopo deste repositório** não devem consumir mais de **80%** da quota total disponível do mantenedor (por exemplo, de APIs, infraestrutura ou serviços associados). Qualquer exceção exige **permissão explícita** no futuro.

## Funcionalidades

- 🏔️ **Alpine Linux** — ~8MB, minimalista
- 🟠 **Ubuntu 22.04** — completo, suporte apt
- 🌀 **Debian 12** — estável
- 🔵 **Arch Linux** — rolling release, pacman
- Terminal emulator integrado com xterm
- Quick bar com teclas especiais (Tab, Ctrl+C, etc.)
- Download e extração automáticos do rootfs

---

## Pré-requisitos

- Flutter SDK 3.x instalado
- Android SDK (só as ferramentas de linha de comando — sem Android Studio)
- Dispositivo Android 7+ ou emulador

---

## Setup

### 1. Instalar dependências Flutter
```bash
flutter pub get
```

### 2. ⚠️ Obter o binário proot (OBRIGATÓRIO)

O app precisa do binário `proot` compilado para ARM. Você tem duas opções:

#### Opção A — Baixar do Termux (recomendado)
```bash
# No seu Android com Termux instalado:
pkg install proot
# O binário estará em /data/data/com.termux/files/usr/bin/proot
# Copie para o PC e coloque em assets/
```

#### Opção B — Compilar você mesmo
```bash
# No Linux com NDK instalado:
git clone https://github.com/proot-me/proot
cd proot/src

# Para ARM64
$NDK/toolchains/llvm/prebuilt/linux-x86_64/bin/aarch64-linux-android21-clang \
  -static -o proot-arm64 \
  proot.c *.c -I. -ltalloc

# Para ARMv7
$NDK/toolchains/llvm/prebuilt/linux-x86_64/bin/armv7a-linux-androideabi21-clang \
  -static -o proot-arm \
  proot.c *.c -I. -ltalloc
```

#### Opção C — Usar proot-distro do GitHub
Baixe os binários pré-compilados de:
https://github.com/termux/proot-distro/releases

### 3. Colocar os binários em assets/
```
assets/
├── proot-arm64   ← para dispositivos ARM64 (maioria dos modernos)
└── proot-arm     ← para dispositivos ARMv7 (mais antigos)
```

### 4. Rodar o app
```bash
# Conectar o dispositivo Android via USB (com depuração USB ativada)
flutter devices

# Build e instalar
flutter run

# Ou gerar APK
flutter build apk --release
# O APK estará em build/app/outputs/flutter-apk/app-release.apk
```

---

## Como funciona

```
Android App (Flutter)
       │
       ▼
flutter_pty → abre um PTY (pseudo-terminal)
       │
       ▼
proot --rootfs=/data/.../distros/alpine/
      -b /dev -b /proc -b /sys
      -0 (simula uid 0 = root)
       │
       ▼
/bin/sh (dentro do rootfs Alpine/Ubuntu/etc)
       │
       ▼
xterm widget ← mostra o output e envia input
```

### Limitações do proot (sem root real)
- O kernel ainda é o do Android (não é virtualização completa)
- Alguns syscalls não funcionam (ex: `ptrace`, alguns `ioctl`)
- Processos em background têm limitações
- Sem acesso a `/dev/kvm`

### O que funciona bem
- Gerenciador de pacotes (apk, apt, pacman, yum)
- Compilação de código (gcc, clang, rustc, go)
- Python, Node.js, Ruby, Perl
- SSH client
- curl, wget, git
- Editors (vim, nano, emacs)

---

## Estrutura do projeto

```
lib/
├── main.dart
├── models/
│   └── distro.dart          # Modelo de dados + lista de distros
├── services/
│   └── distro_manager.dart  # Download, extração, launch
├── screens/
│   ├── home_screen.dart     # Tela principal com lista de distros
│   └── terminal_screen.dart # Tela do terminal (xterm + pty)
└── widgets/
    ├── distro_card.dart     # Card de cada distro
    └── header_widget.dart   # Header do app
```

---

## Adicionando novas distros

Em `lib/models/distro.dart`, adicione um novo `Distro` à lista `availableDistros`:

```dart
Distro(
  id: 'fedora',
  name: 'Fedora',
  version: '39',
  description: 'Cutting edge. DNF package manager.',
  iconEmoji: '🎩',
  rootfsUrl: 'https://...arm64.tar.gz',
  rootfsUrlArm: 'https://...armv7.tar.gz',
  rootfsSizeMb: 50,
),
```

---

## Troubleshooting

**"proot binary not found"**
→ Siga o passo 2 do setup para colocar os binários em `assets/`

**Download falha**
→ Verifique a conectividade. Alguns CDNs bloqueiam Android user-agents.

**Extração falha (tar)**
→ O fallback em Dart será usado automaticamente, mas é mais lento.

**Shell não inicia**
→ Verifique se o rootfs foi extraído corretamente em
`/data/data/com.linuxdroid/files/distros/<id>/`

---

## Licença

MIT
