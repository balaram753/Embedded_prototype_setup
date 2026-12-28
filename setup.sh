#!/usr/bin/env bash
# Automated Linux setup script for TI Tiva C TM4C123G LaunchPad
# Supports: Debian, Ubuntu, Pop!_OS, Linux Mint, Kali, Fedora, RHEL, CentOS,
#           Rocky, AlmaLinux, Arch, Manjaro, EndeavourOS, openSUSE, Alpine, Void, Gentoo.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

log_step() { printf "\n${CYAN}==> %s${NC}\n" "$1"; }
log_ok()   { printf "    ${GREEN}[OK]${NC} %s\n" "$1"; }
log_warn() { printf "    ${YELLOW}[WARN]${NC} %s\n" "$1"; }
log_err()  { printf "    ${RED}[ERROR]${NC} %s\n" "$1" >&2; }

if [ "$(id -u)" -eq 0 ]; then
    SUDO=""
    TARGET_USER="${SUDO_USER:-root}"
else
    if ! command -v sudo >/dev/null 2>&1; then
        log_err "This script requires root privileges or 'sudo' installed."
        exit 1
    fi
    SUDO="sudo"
    TARGET_USER="$USER"
fi

detect_pkg_manager() {
    if command -v apt-get >/dev/null 2>&1; then
        echo "apt"
    elif command -v dnf >/dev/null 2>&1; then
        echo "dnf"
    elif command -v yum >/dev/null 2>&1; then
        echo "yum"
    elif command -v pacman >/dev/null 2>&1; then
        echo "pacman"
    elif command -v zypper >/dev/null 2>&1; then
        echo "zypper"
    elif command -v apk >/dev/null 2>&1; then
        echo "apk"
    elif command -v xbps-install >/dev/null 2>&1; then
        echo "xbps"
    elif command -v emerge >/dev/null 2>&1; then
        echo "emerge"
    else
        echo "unknown"
    fi
}

DISTRO_NAME="Unknown Linux"
if [ -r /etc/os-release ]; then
    # shellcheck disable=SC1091
    . /etc/os-release
    DISTRO_NAME="${PRETTY_NAME:-$NAME}"
fi

PKG_MGR="$(detect_pkg_manager)"
printf "============================================================\n"
printf " TI TM4C123G LaunchPad - Automated Linux Setup\n"
printf " Detected OS: %s (package manager: %s)\n" "$DISTRO_NAME" "$PKG_MGR"
printf "============================================================\n"

log_step "Installing ARM toolchain, OpenOCD, build tools, and USB libraries..."

case "$PKG_MGR" in
    apt)
        $SUDO apt-get update -y
        $SUDO apt-get install -y \
            gcc-arm-none-eabi \
            binutils-arm-none-eabi \
            gdb-multiarch \
            make \
            git \
            pkg-config \
            libusb-1.0-0-dev \
            openocd \
            qemu-system-arm \
            usbutils \
            unzip
        # lm4flash is available on many Debian/Ubuntu releases
        if apt-cache show lm4flash >/dev/null 2>&1; then
            $SUDO apt-get install -y lm4flash
        fi
        ;;
    dnf)
        $SUDO dnf install -y \
            arm-none-eabi-gcc-cs \
            arm-none-eabi-binutils-cs \
            arm-none-eabi-newlib \
            gdb \
            make \
            git \
            pkgconf-pkg-config \
            libusbx-devel \
            openocd \
            qemu-system-arm \
            usbutils \
            unzip
        $SUDO dnf install -y lm4tools >/dev/null 2>&1 || true
        ;;
    yum)
        $SUDO yum install -y \
            arm-none-eabi-gcc-cs \
            arm-none-eabi-binutils-cs \
            arm-none-eabi-newlib \
            gdb \
            make \
            git \
            pkgconfig \
            libusbx-devel \
            openocd \
            qemu-system-arm \
            usbutils \
            unzip
        ;;
    pacman)
        $SUDO pacman -Sy --noconfirm --needed \
            arm-none-eabi-gcc \
            arm-none-eabi-binutils \
            arm-none-eabi-newlib \
            arm-none-eabi-gdb \
            make \
            git \
            pkgconf \
            libusb \
            openocd \
            qemu-system-arm \
            usbutils \
            unzip
        ;;
    zypper)
        $SUDO zypper --non-interactive install \
            cross-arm-none-gcc13 \
            cross-arm-none-binutils \
            gdb \
            make \
            git \
            pkg-config \
            libusb-1_0-devel \
            openocd \
            qemu-arm \
            usbutils \
            unzip || \
        $SUDO zypper --non-interactive install \
            arm-none-eabi-gcc \
            make \
            git \
            pkg-config \
            libusb-1_0-devel \
            openocd \
            qemu-arm \
            usbutils \
            unzip
        ;;
    apk)
        $SUDO apk update
        $SUDO apk add --no-cache \
            gcc-arm-none-eabi \
            binutils-arm-none-eabi \
            newlib-arm-none-eabi \
            gdb-multiarch \
            make \
            git \
            pkgconf \
            libusb-dev \
            openocd \
            qemu-system-arm \
            usbutils \
            unzip \
            build-base
        ;;
    xbps)
        $SUDO xbps-install -Sy \
            cross-arm-none-eabi \
            gdb-multiarch \
            make \
            git \
            pkg-config \
            libusb-devel \
            openocd \
            qemu \
            usbutils \
            unzip
        ;;
    emerge)
        $SUDO emerge --ask=n --noreplace \
            sys-devel/crossdev \
            dev-embedded/openocd \
            app-emulation/qemu \
            dev-libs/libusb \
            sys-apps/usbutils \
            dev-vcs/git
        log_warn "On Gentoo, run 'crossdev -t arm-none-eabi' if arm-none-eabi-gcc is not yet built."
        ;;
    *)
        log_err "Unsupported package manager. Please install: arm-none-eabi-gcc, make, git, libusb-1.0-dev, and openocd manually."
        exit 1
        ;;
esac

log_ok "Base packages installed."

# Build lm4flash from source if not installed by distro package
if ! command -v lm4flash >/dev/null 2>&1; then
    log_step "Building lm4flash from source (utzig/lm4tools)..."
    TMP_BUILD="$(mktemp -d)"
    trap 'rm -rf "$TMP_BUILD"' EXIT
    git clone --depth 1 https://github.com/utzig/lm4tools.git "$TMP_BUILD/lm4tools"
    make -C "$TMP_BUILD/lm4tools/lm4flash"
    $SUDO install -m 0755 "$TMP_BUILD/lm4tools/lm4flash/lm4flash" /usr/local/bin/lm4flash
    log_ok "Installed lm4flash to /usr/local/bin/lm4flash"
else
    log_ok "lm4flash already available at $(command -v lm4flash)"
fi

# Extract TivaWare C Series SDK if present
TIVAWARE_ZIP="$(find "$SCRIPT_DIR" -maxdepth 1 -name 'TivaWare_C_Series-*.zip' | head -n 1 || true)"
if [ -n "$TIVAWARE_ZIP" ]; then
    log_step "Setting up TivaWare C Series SDK..."
    TIVAWARE_NAME="$(basename "$TIVAWARE_ZIP" .zip)"
    TIVAWARE_ROOT="/opt/ti"
    TIVAWARE_DIR="$TIVAWARE_ROOT/$TIVAWARE_NAME"
    if [ ! -d "$TIVAWARE_DIR" ]; then
        $SUDO mkdir -p "$TIVAWARE_ROOT"
        $SUDO unzip -q "$TIVAWARE_ZIP" -d "$TIVAWARE_ROOT"
        log_ok "Extracted TivaWare to $TIVAWARE_DIR"
    else
        log_ok "TivaWare already exists at $TIVAWARE_DIR"
    fi
    if command -v arm-none-eabi-gcc >/dev/null 2>&1 && [ -d "$TIVAWARE_DIR/driverlib" ]; then
        log_step "Building TivaWare driverlib..."
        $SUDO make -C "$TIVAWARE_DIR/driverlib" >/dev/null
        log_ok "Built TivaWare driverlib"
    fi
    if [ -d /etc/profile.d ]; then
        printf "export TIVAWARE_PATH=%s\n" "$TIVAWARE_DIR" | $SUDO tee /etc/profile.d/tivaware.sh >/dev/null
        log_ok "Set TIVAWARE_PATH=$TIVAWARE_DIR in /etc/profile.d/tivaware.sh"
    fi
fi

# Configure udev rules for TI Stellaris ICDI (VID 1cbe, PID 00fd & 00ff)
log_step "Configuring udev rules for TI Stellaris ICDI..."
UDEV_RULE_FILE="/etc/udev/rules.d/99-stellaris-icdi.rules"
UDEV_CONTENT='# TI Tiva C / Stellaris ICDI JTAG/SWD & Virtual Serial Port
SUBSYSTEM=="usb", ATTRS{idVendor}=="1cbe", ATTRS{idProduct}=="00fd", MODE="0666", TAG+="uaccess"
SUBSYSTEM=="usb", ATTRS{idVendor}=="1cbe", ATTRS{idProduct}=="00ff", MODE="0666", TAG+="uaccess"
SUBSYSTEM=="tty", ATTRS{idVendor}=="1cbe", ATTRS{idProduct}=="00fd", MODE="0666", TAG+="uaccess"'

if [ -d /etc/udev/rules.d ]; then
    printf "%s\n" "$UDEV_CONTENT" | $SUDO tee "$UDEV_RULE_FILE" >/dev/null
    if command -v udevadm >/dev/null 2>&1; then
        $SUDO udevadm control --reload-rules || true
        $SUDO udevadm trigger || true
    fi
    log_ok "Installed udev rules at $UDEV_RULE_FILE"
else
    log_warn "/etc/udev/rules.d not found (e.g., container or mdev/eudev). Skipping udev rules."
fi

# Add user to serial access group if applicable
if [ "$TARGET_USER" != "root" ]; then
    for grp in dialout uucp plugdev; do
        if getent group "$grp" >/dev/null 2>&1; then
            $SUDO usermod -aG "$grp" "$TARGET_USER" 2>/dev/null || true
            log_ok "Added $TARGET_USER to group '$grp'"
        fi
    done
fi

# Verify tools and hardware
log_step "Verifying installation..."
if command -v arm-none-eabi-gcc >/dev/null 2>&1; then
    log_ok "arm-none-eabi-gcc: $(arm-none-eabi-gcc --version | head -n 1)"
else
    log_warn "arm-none-eabi-gcc not found in PATH"
fi

if command -v openocd >/dev/null 2>&1; then
    log_ok "openocd: $(openocd --version 2>&1 | head -n 1)"
fi

if command -v lm4flash >/dev/null 2>&1; then
    log_ok "lm4flash: $(command -v lm4flash)"
fi

if command -v qemu-system-arm >/dev/null 2>&1; then
    log_ok "qemu-system-arm: $(qemu-system-arm --version | head -n 1)"
fi

if command -v lsusb >/dev/null 2>&1; then
    if lsusb | grep -qi "1cbe:00fd"; then
        log_ok "TM4C123G Stellaris ICDI detected over USB!"
    else
        log_warn "No Stellaris ICDI USB device detected (plug into DEBUG USB port with PWR SELECT=DEBUG)."
    fi
fi

printf "\n${GREEN}Setup complete!${NC} Log out and back in if you were added to new serial groups.\n"
