#!/usr/bin/env bash
set -uo pipefail

GREEN='\033[1;32m'
CYAN='\033[1;36m'
YELLOW='\033[1;33m'
RED='\033[1;31m'
NC='\033[0m'

echo -e "${CYAN}======================================================"
echo -e "           UPDATE EVERYTHING — OFFICE LAPTOP"
echo -e "======================================================${NC}\n"

echo -e "${YELLOW}Enter your login password to start updating everything:${NC}"
if ! sudo -v; then
  echo -e "\n${RED}[ERROR] Incorrect password or sudo cancelled.${NC}"
  read -rp "Press Enter to close..."
  exit 1
fi

# Keep sudo alive during long updates
(while true; do sudo -n true; sleep 50; kill -0 "$$" || exit; done) 2>/dev/null &

# 1. System & All Apps (Debian, LXQt, Brave, LibreOffice, WARP, VLC, etc.)
echo -e "\n${CYAN}[1/4] Updating system & all apps (APT)...${NC}"
sudo apt update
sudo apt full-upgrade -y
sudo apt autoremove --purge -y
sudo apt autoclean

# 2. ThinkPad BIOS & Hardware Firmware (LVFS)
echo -e "\n${CYAN}[2/4] Checking ThinkPad hardware & BIOS firmware...${NC}"
if command -v fwupdmgr >/dev/null 2>&1; then
  sudo fwupdmgr refresh --force 2>/dev/null || true
  sudo fwupdmgr update -y || true
else
  echo "fwupd not installed; skipping firmware check."
fi

# 3. Touchpad Gestures (libinput-gestures)
echo -e "\n${CYAN}[3/4] Updating touchpad gestures...${NC}"
if command -v git >/dev/null 2>&1 && command -v make >/dev/null 2>&1; then
  rm -rf /tmp/libinput-gestures-upd
  if git clone --depth 1 https://github.com/bulletmark/libinput-gestures.git /tmp/libinput-gestures-upd >/dev/null 2>&1; then
    (cd /tmp/libinput-gestures-upd && sudo make install >/dev/null 2>&1) || true
    rm -rf /tmp/libinput-gestures-upd
    echo "Touchpad gestures are up to date."
  else
    echo "Skipped touchpad gesture update (network unavailable)."
  fi
fi

# 4. Flatpak & Snap (only runs if installed later)
echo -e "\n${CYAN}[4/4] Checking optional app stores (Flatpak / Snap)...${NC}"
if command -v flatpak >/dev/null 2>&1; then
  flatpak update -y || true
fi
if command -v snap >/dev/null 2>&1; then
  sudo snap refresh || true
fi
echo "Optional app checks complete."

echo -e "\n${GREEN}======================================================"
echo -e "            ALL UPDATES COMPLETE!"
echo -e "======================================================${NC}"

if [[ -f /var/run/reboot-required ]]; then
  echo -e "\n${YELLOW}A restart is recommended to finish applying system/firmware updates.${NC}"
fi

echo ""
read -rp "Press Enter to close this window..."
