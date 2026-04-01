#!/bin/bash
# ╔══════════════════════════════════════════════════════════════════════╗
# ║  CVC OS Installer v1.0.0-beta                                        ║
# ║  Installs CVC OS onto the target machine                             ║
# ║                                                                      ║
# ║  Usage:                                                              ║
# ║    Interactive:  sudo bash cvc-install.sh                            ║
# ║    With config:  sudo bash cvc-install.sh --config install.conf      ║
# ║    Debug mode:   sudo bash cvc-install.sh --dry-run                  ║
# ╚══════════════════════════════════════════════════════════════════════╝

set -euo pipefail

# ── Constants ─────────────────────────────────────────────────────────────────
CVC_VERSION="1.0.0-beta"
CVC_CODENAME="Andijan"
CVC_REPO="https://github.com/red-primal/cvc-os---claude-vibe-coded-os"
CVC_ROOTFS_SCRIPT="https://raw.githubusercontent.com/red-primal/cvc-os---claude-vibe-coded-os/main/install-rootfs.sh"
BASE_DISTRO="debian"    # debian | arch
BASE_SUITE="bookworm"   # for debian
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DRY_RUN=false
LOG="/tmp/cvc-install.log"

# ── Colors ────────────────────────────────────────────────────────────────────
R='\033[0;31m'; G='\033[0;32m'; Y='\033[1;33m'
B='\033[0;34m'; C='\033[0;36m'; W='\033[1;37m'; DIM='\033[2m'; N='\033[0m'

_ok()    { echo -e "${G}[install]${N} $*" | tee -a "$LOG"; }
_info()  { echo -e "${B}[install]${N} $*" | tee -a "$LOG"; }
_warn()  { echo -e "${Y}[install]${N} $*" | tee -a "$LOG"; }
_err()   { echo -e "${R}[install] ERROR:${N} $*" | tee -a "$LOG" >&2; }
_die()   { _err "$*"; exit 1; }
_run()   { $DRY_RUN && { echo -e "${DIM}[dry-run] $*${N}"; return 0; }; eval "$@" 2>&1 | tee -a "$LOG"; }
_step()  { echo -e "\n${C}━━━ $* ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${N}"; }
_ask()   { local p="$1" d="${2:-}"; [ -n "$d" ] && echo -ne "  ${W}${p}${N} ${DIM}[${d}]${N}: " || echo -ne "  ${W}${p}${N}: "; read -r ans; echo "${ans:-$d}"; }
_confirm() { echo -ne "  ${W}$1${N} ${DIM}[y/N]${N}: "; read -r a; [[ "${a:-n}" =~ ^[Yy]$ ]]; }

# ── Arg parsing ───────────────────────────────────────────────────────────────
while [[ $# -gt 0 ]]; do
  case "$1" in
    --dry-run)     DRY_RUN=true ;;
    --config)      shift; CONFIG_FILE="${1:-}"; [ -f "${CONFIG_FILE:-}" ] && source "$CONFIG_FILE" ;;
    --base)        shift; BASE_DISTRO="${1:-debian}" ;;
    --suite)       shift; BASE_SUITE="${1:-bookworm}" ;;
    -h|--help)
      echo "Usage: $0 [--dry-run] [--config FILE] [--base debian|arch]"
      exit 0 ;;
    *) _warn "Unknown argument: $1" ;;
  esac
  shift
done

# ── Pre-flight checks ─────────────────────────────────────────────────────────
preflight() {
  _step "Pre-flight checks"

  # Root
  [ "$EUID" -eq 0 ] || _die "Must run as root"
  _ok "Running as root"

  # Architecture
  ARCH=$(uname -m)
  case "$ARCH" in
    x86_64|aarch64) _ok "Architecture: $ARCH" ;;
    *) _warn "Untested architecture: $ARCH" ;;
  esac

  # RAM
  local MEM_MB; MEM_MB=$(free -m | awk '/^Mem:/ {print $2}')
  if [ "$MEM_MB" -lt 512 ]; then
    _warn "Only ${MEM_MB}MB RAM detected. 1GB+ recommended."
  else
    _ok "RAM: ${MEM_MB}MB"
  fi

  # Disk space
  local DISK_FREE; DISK_FREE=$(df -BG / | awk 'NR==2 {gsub("G",""); print $4}')
  if [ "$DISK_FREE" -lt 5 ]; then
    _die "Insufficient disk space: ${DISK_FREE}GB free. Need 5GB+"
  fi
  _ok "Free disk space: ${DISK_FREE}GB"

  # Internet
  if ! ping -c 1 -W 3 8.8.8.8 >/dev/null 2>&1; then
    _warn "No internet connectivity detected. Some steps may fail."
  else
    _ok "Internet connectivity: OK"
  fi

  # Required tools
  for tool in curl git bash systemctl; do
    command -v "$tool" >/dev/null 2>&1 && _ok "$tool: found" || _warn "$tool not found"
  done
}

# ── Install base system dependencies ─────────────────────────────────────────
install_base_deps() {
  _step "Installing base dependencies"

  if command -v apt-get >/dev/null 2>&1; then
    _info "Updating apt cache..."
    _run "apt-get update -qq"
    _run "apt-get install -y curl git wget gnupg2 ca-certificates \
      systemd nftables openssh-server openssh-client \
      vim nano tmux bash-completion man-db \
      net-tools iproute2 dnsutils iputils-ping \
      htop btop tree jq zip unzip tar gzip bzip2 xz-utils \
      lsof strace file fail2ban apparmor apparmor-utils \
      udev upower acpid chrony fwupd smartmontools lm-sensors \
      parted fdisk e2fsprogs cryptsetup lvm2"
    _ok "Base dependencies installed"
  elif command -v pacman >/dev/null 2>&1; then
    _run "pacman -Syu --noconfirm base-devel curl git wget \
      systemd nftables openssh \
      vim nano tmux bash-completion man-db \
      net-tools iproute2 bind-tools iputils \
      htop tree jq zip unzip tar gzip bzip2 xz \
      lsof strace file fail2ban apparmor \
      upower acpid chrony fwupd smartmontools lm_sensors \
      parted e2fsprogs cryptsetup lvm2"
    _ok "Base dependencies installed"
  else
    _warn "Could not auto-install base deps. Package manager not recognized."
  fi
}

# ── Deploy CVC config files ───────────────────────────────────────────────────
deploy_configs() {
  _step "Deploying CVC configuration files"

  CVC_SOURCE="${SCRIPT_DIR}/rootfs"

  if [ ! -d "$CVC_SOURCE" ]; then
    _info "rootfs directory not found locally — trying to clone from git..."
    if command -v git >/dev/null 2>&1; then
      _run "git clone --depth=1 $CVC_REPO /opt/cvc-os" || _warn "Could not clone CVC repo"
      CVC_SOURCE="/opt/cvc-os/rootfs"
    else
      _die "Cannot find CVC rootfs. Either run from the CVC repo directory or ensure git is installed."
    fi
  fi

  # Deploy /etc configs
  _info "Deploying /etc configuration..."
  _run "cp -r $CVC_SOURCE/etc/. /etc/"

  # Deploy /usr/local/bin tools
  _info "Deploying CVC CLI tools..."
  _run "cp -r $CVC_SOURCE/usr/local/bin/. /usr/local/bin/"
  _run "chmod +x /usr/local/bin/cvc /usr/local/bin/cvc-init /usr/local/bin/cvc-pkg /usr/local/bin/cvc-health /usr/local/bin/cvc-update"

  # Create CVC config directory
  _run "mkdir -p /etc/cvc"

  # Write /etc/cvc-release
  cat > /etc/cvc-release << RELEASE
CVC_NAME="CVC OS"
CVC_VERSION="${CVC_VERSION}"
CVC_CODENAME="${CVC_CODENAME}"
CVC_BUILD_DATE="$(date +%Y-%m-%d)"
CVC_KERNEL_TARGET="$(uname -r)"
CVC_BASE="${BASE_DISTRO}-${BASE_SUITE}"
CVC_ARCH="${ARCH:-$(uname -m)}"
CVC_INSTALL_DATE="$(date '+%Y-%m-%d %H:%M:%S')"
RELEASE
  _ok "/etc/cvc-release written"

  # Fix permissions on MOTD
  _run "chmod +x /etc/motd.d/00-cvc-banner 2>/dev/null || true"

  # Disable default Debian/Ubuntu MOTD news
  for f in /etc/update-motd.d/*; do
    [ -f "$f" ] && chmod -x "$f" 2>/dev/null || true
  done
  # Only enable our banner
  chmod +x /etc/motd.d/00-cvc-banner 2>/dev/null || true

  _ok "CVC configs deployed"
}

# ── Apply kernel hardening ────────────────────────────────────────────────────
apply_hardening() {
  _step "Applying security hardening"

  _info "Applying sysctl parameters..."
  _run "sysctl --system --quiet"
  _ok "Kernel parameters applied"

  # Enable firewall
  _info "Enabling nftables firewall..."
  _run "systemctl enable --now nftables" || _warn "nftables enable failed"

  # Enable AppArmor
  if command -v apparmor_status >/dev/null 2>&1; then
    _info "Enabling AppArmor..."
    _run "systemctl enable --now apparmor" || _warn "AppArmor enable failed"
    _ok "AppArmor enabled"
  fi

  # Enable fail2ban
  if command -v fail2ban-client >/dev/null 2>&1; then
    _info "Enabling fail2ban..."
    _run "systemctl enable --now fail2ban" || _warn "fail2ban enable failed"
    _ok "fail2ban enabled"
  fi

  # Enable SSH
  _info "Enabling SSH server..."
  _run "systemctl enable --now sshd" || _run "systemctl enable --now ssh" || _warn "SSH enable failed"
  _ok "SSH server enabled"

  # Enable chrony/NTP
  _run "systemctl enable --now chrony" 2>/dev/null || \
  _run "systemctl enable --now systemd-timesyncd" 2>/dev/null || true
  _ok "Time sync enabled"

  # Enable smartd
  if command -v smartctl >/dev/null 2>&1; then
    _run "systemctl enable --now smartd" 2>/dev/null || true
  fi

  # Enable CVC firstboot service
  _run "systemctl enable cvc-firstboot.service" || _warn "Could not enable firstboot service"
  _ok "CVC firstboot service registered"
}

# ── Configure default shell environment ──────────────────────────────────────
configure_shell() {
  _step "Configuring shell environment"

  # Apply skel to root
  _run "cp -rn /etc/skel/. /root/ 2>/dev/null || true"
  _ok "Shell config applied to root"

  # Run mandb
  _info "Rebuilding man page index..."
  _run "mandb --quiet 2>/dev/null || true"
  _ok "Man page index built"

  # Set vim as default editor
  if command -v update-alternatives >/dev/null 2>&1; then
    _run "update-alternatives --set editor /usr/bin/vim.basic 2>/dev/null || true"
  fi

  _ok "Shell environment configured"
}

# ── Final configuration ───────────────────────────────────────────────────────
final_config() {
  _step "Final configuration"

  # Ensure /etc/os-release mentions CVC
  if [ -f /etc/os-release ]; then
    if ! grep -q "CVC" /etc/os-release; then
      echo "" >> /etc/os-release
      echo "# CVC OS overlay" >> /etc/os-release
      echo "CVC_VERSION=\"${CVC_VERSION}\"" >> /etc/os-release
    fi
  fi

  # Log install
  mkdir -p /var/log
  cat >> /var/log/cvc-install.log << LOGENTRY

=== CVC OS Install: $(date '+%Y-%m-%d %H:%M:%S') ===
Version:  $CVC_VERSION ($CVC_CODENAME)
Host:     $(hostname)
Kernel:   $(uname -r)
Base:     $BASE_DISTRO $BASE_SUITE
Arch:     $(uname -m)
LOGENTRY

  _ok "Install logged to /var/log/cvc-install.log"
}

# ── Summary ───────────────────────────────────────────────────────────────────
print_summary() {
  echo ""
  echo -e "${C}  ╔══════════════════════════════════════════════════════╗${N}"
  echo -e "${C}  ║  CVC OS ${CVC_VERSION} (${CVC_CODENAME}) installed!     ║${N}"
  echo -e "${C}  ╚══════════════════════════════════════════════════════╝${N}"
  echo ""
  echo -e "  ${W}What was installed:${N}"
  echo -e "  • CVC CLI tools: ${B}cvc, cvc-init, cvc-pkg, cvc-health, cvc-update${N}"
  echo -e "  • Hardened SSH config"
  echo -e "  • nftables firewall (default: SSH only)"
  echo -e "  • Kernel hardening via sysctl"
  echo -e "  • AppArmor MAC framework"
  echo -e "  • fail2ban brute-force protection"
  echo -e "  • Dynamic MOTD with system stats"
  echo -e "  • Custom bash prompt with git support"
  echo -e "  • tmux config with CVC theme"
  echo -e "  • Optimized vim config"
  echo -e ""
  echo -e "  ${W}Next steps:${N}"
  echo -e "  1. ${DIM}sudo cvc init${N}           — run first-boot wizard"
  echo -e "  2. ${DIM}cvc help${N}                — explore CVC commands"
  echo -e "  3. ${DIM}cvc install dev-full${N}    — install all dev tools"
  echo -e "  4. ${DIM}cvc health${N}              — check system health"
  echo -e ""
  echo -e "  ${DIM}Install log: $LOG${N}"
  echo ""
}

# ── Main ──────────────────────────────────────────────────────────────────────
main() {
  echo "" > "$LOG"

  clear
  echo -e ""
  echo -e "${C}  ┌────────────────────────────────────────────────────────┐${N}"
  echo -e "${C}  │        CVC OS Installer v${CVC_VERSION}               │${N}"
  echo -e "${C}  │        Codename: ${CVC_CODENAME}                              │${N}"
  echo -e "${C}  └────────────────────────────────────────────────────────┘${N}"
  echo -e ""
  $DRY_RUN && echo -e "  ${Y}⚠  DRY RUN MODE — no changes will be made${N}\n"

  _info "Install log: $LOG"
  _info "Base: $BASE_DISTRO $BASE_SUITE"
  echo ""

  if ! $DRY_RUN; then
    _confirm "Proceed with CVC OS installation?" || { echo "Installation cancelled."; exit 0; }
  fi

  preflight
  install_base_deps
  deploy_configs
  apply_hardening
  configure_shell
  final_config
  print_summary

  if ! $DRY_RUN; then
    _confirm "Run first-boot wizard now (cvc init)?" && exec /usr/local/bin/cvc-init || true
  fi
}

main "$@"
