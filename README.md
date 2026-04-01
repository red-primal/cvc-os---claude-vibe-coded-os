# CVC OS — v1.0.0-beta (Andijan)

**CVC** stands for **Claude Vide Coded**.
A minimal, terminal-first Linux OS built on Debian, designed for developers and power users.

---

## What is CVC OS?

CVC OS is a configuration and tooling layer on top of Debian Bookworm.
It is **not** a kernel fork or a full distro from scratch — it is a curated,
hardened, opinionated Debian with a unified CLI (`cvc`) and sane defaults.

```
Hardware
  └── Linux Kernel LTS
        └── systemd + udev + journald
              └── Hardened config (sysctl, nftables, AppArmor, SSH)
                    └── CVC tools (cvc, cvc-init, cvc-pkg, cvc-health, cvc-update)
                          └── You
```

---

## Quick Install

```bash
# On a fresh Debian Bookworm system:
git clone https://github.com/red-primal/cvc-os---claude-vibe-coded-os /opt/cvc-os
cd /opt/cvc-os
sudo bash cvc-install.sh
```

Dry run (no changes):
```bash
sudo bash cvc-install.sh --dry-run
```

---

## File Structure

```
cvc-os/
├── cvc-install.sh              # Main installer
├── README.md
├── rootfs/
│   ├── etc/
│   │   ├── cvc-release         # CVC version info
│   │   ├── motd.d/
│   │   │   └── 00-cvc-banner   # Dynamic MOTD
│   │   ├── profile.d/
│   │   │   └── cvc-prompt.sh   # Bash prompt + aliases + env
│   │   ├── skel/
│   │   │   ├── .bashrc         # Default user bashrc
│   │   │   ├── .vimrc          # Vim config
│   │   │   └── .tmux.conf      # tmux config
│   │   ├── sysctl.d/
│   │   │   └── 99-cvc-hardening.conf  # Kernel hardening
│   │   ├── ssh/
│   │   │   ├── sshd_config     # Hardened SSH config
│   │   │   └── cvc-ssh-banner  # SSH login banner
│   │   ├── nftables.conf       # Default firewall rules
│   │   └── systemd/system/
│   │       └── cvc-firstboot.service
│   └── usr/local/bin/
│       ├── cvc                 # Main CLI dispatcher
│       ├── cvc-init            # First-boot wizard
│       ├── cvc-pkg             # Package manager wrapper
│       ├── cvc-health          # System health report
│       └── cvc-update          # Full system updater
```

---

## The `cvc` Command

```
cvc help            Show all commands
cvc init            Run first-boot wizard
cvc update          Full system update (packages + firmware)
cvc install <pkg>   Install a package or meta-group
cvc remove  <pkg>   Remove a package
cvc search  <term>  Search for a package
cvc health          System health report
cvc info            System information
cvc config          Configure system settings
cvc firewall        Manage firewall rules
cvc service         Manage systemd services
cvc user            Manage users
cvc net             Network tools
cvc log             View logs
cvc version         Show CVC version
```

### Meta-groups (install many tools at once)

```bash
cvc install base        # Core CLI utilities
cvc install dev-c       # C/C++ compiler + debugger + build tools
cvc install dev-python  # Python 3 + pip + venv
cvc install dev-java    # OpenJDK 21 + Maven + Gradle
cvc install dev-rust    # Rust via rustup
cvc install dev-go      # Go toolchain (latest)
cvc install dev-node    # Node.js LTS + npm
cvc install dev-full    # All languages
cvc install net         # Network tools (nmap, tcpdump, mtr, etc.)
cvc install sec         # Security tools (AppArmor, fail2ban, lynis)
cvc install srv         # Server tools (nginx, postgres, redis)
cvc install monitor     # Monitoring (btop, iotop, sensors)
cvc install shell       # Shell tools (fzf, bat, ripgrep, neovim)
cvc install containers  # Podman, buildah, skopeo
```

---

## Security Defaults

CVC OS ships hardened out of the box:

| Feature | Default |
|---|---|
| SSH root login | **disabled** |
| SSH password auth | **disabled** (key only) |
| Firewall (nftables) | **enabled** (SSH only inbound) |
| AppArmor | **enabled** |
| fail2ban | **enabled** |
| ASLR | **level 2** (full) |
| Kernel ptrace scope | **1** (restricted) |
| SYN cookies | **enabled** |
| IP forwarding | **disabled** (enable for routers) |
| dmesg restriction | **enabled** (root only) |
| kptr restriction | **level 2** |

To enable SSH password auth:
```bash
cvc config ssh-password-auth on
```

To open a firewall port:
```bash
sudo cvc firewall allow 8080
sudo cvc firewall allow 53 udp
```

---

## Version History

### v1.0.0-beta (Andijan) — 2026-03-30
- Initial release
- Core CVC CLI tools: `cvc`, `cvc-init`, `cvc-pkg`, `cvc-health`, `cvc-update`
- Hardened SSH, nftables firewall, AppArmor, fail2ban
- Dynamic MOTD, custom bash prompt, vim + tmux defaults
- Meta-package groups for dev tools
- First-boot wizard

---

## License

MIT. CVC OS is free software.
The Linux kernel, systemd, and all upstream packages carry their own licenses.

---

*Built by Isroiljon. Coded with Claude.*
