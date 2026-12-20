#!/usr/bin/env bash
set -eEuo pipefail

# Colors for status and errors
GREEN='\033[1;32m'
CYAN='\033[1;36m'
YELLOW='\033[1;33m'
RED='\033[1;31m'
NC='\033[0m'

REPO_RAW_URL="https://raw.githubusercontent.com/Maharshi-spec/Lenovo-office-debian-setup/main"
TOTAL_STEPS=14
CURRENT_STEP=0
CURRENT_DESC="Initializing"

on_error() {
  local exit_code=$?
  local line_no=$1
  local failed_cmd=$2
  echo -e "\n${RED}======================================================"
  echo -e " [ERROR] Setup failed at Step ${CURRENT_STEP}/${TOTAL_STEPS}: ${CURRENT_DESC}"
  echo -e " Line: ${line_no} | Exit Code: ${exit_code}"
  echo -e " Command: ${failed_cmd}"
  echo -e "======================================================${NC}"
  exit "$exit_code"
}
trap 'on_error $LINENO "$BASH_COMMAND"' ERR

step() {
  CURRENT_STEP=$((CURRENT_STEP + 1))
  CURRENT_DESC="$1"
  local percent=$((CURRENT_STEP * 100 / TOTAL_STEPS))
  local filled=$((percent / 5))
  local empty=$((20 - filled))
  local bar
  bar="$(printf '%*s' "$filled" '' | tr ' ' '#')$(printf '%*s' "$empty" '' | tr ' ' '-')"
  echo -e "\n${CYAN}======================================================"
  echo -e " [${bar}] ${percent}% (Step ${CURRENT_STEP}/${TOTAL_STEPS}) — ${CURRENT_DESC}"
  echo -e "======================================================${NC}\n"
}

sudo -v
(while true; do sudo -n true; sleep 50; kill -0 "$$" || exit; done) 2>/dev/null &

# Step 1
step "Updating package lists & core tools"
sudo apt update
sudo apt install -y curl wget gpg ca-certificates git make

# Step 2
step "Installing LXQt desktop, LightDM & Windows-style NetworkManager UI"
sudo apt install -y \
  lxqt lightdm network-manager network-manager-applet nm-connection-editor

# Step 3
step "Installing Bluetooth, audio, USB auto-mount & printing"
sudo apt install -y \
  bluetooth bluez blueman pipewire-audio \
  udisks2 gvfs gvfs-backends exfatprogs ntfs-3g \
  cups system-config-printer

# Step 4
step "Installing ThinkPad power, firmware updater (fwupd), AMD graphics & utilities"
sudo apt install -y \
  tlp tlp-rdw fwupd \
  amd64-microcode firmware-amd-graphics mesa-va-drivers \
  fonts-liberation fonts-noto-color-emoji \
  zip unzip p7zip-full arandr

# Step 5
step "Installing LibreOffice, VLC, Xournal++, Camera & Calculator"
sudo apt install -y \
  libreoffice vlc xournalpp \
  guvcview galculator

# Step 6
step "Protecting core LXQt & removing Firefox ESR and old nm-tray"
sudo apt-mark manual lxqt-core
sudo apt purge -y firefox-esr nm-tray || true
sudo apt autoremove --purge -y

# Step 7
step "Installing Brave Browser"
sudo curl -fsSLo /usr/share/keyrings/brave-browser-archive-keyring.gpg \
  https://brave-browser-apt-release.s3.brave.com/brave-browser-archive-keyring.gpg
echo "deb [signed-by=/usr/share/keyrings/brave-browser-archive-keyring.gpg] https://brave-browser-apt-release.s3.brave.com/ stable main" \
  | sudo tee /etc/apt/sources.list.d/brave-browser-release.list > /dev/null
sudo apt update
sudo apt install -y brave-browser

# Step 8
step "Installing Cloudflare WARP (Free No-Login VPN)"
. /etc/os-release
curl -fsSL https://pkg.cloudflareclient.com/pubkey.gpg \
  | sudo gpg --yes --dearmor --output /usr/share/keyrings/cloudflare-warp-archive-keyring.gpg
echo "deb [signed-by=/usr/share/keyrings/cloudflare-warp-archive-keyring.gpg] https://pkg.cloudflareclient.com/ ${VERSION_CODENAME} main" \
  | sudo tee /etc/apt/sources.list.d/cloudflare-client.list > /dev/null
sudo apt update
sudo apt install -y cloudflare-warp

sudo systemctl enable --now warp-svc
sleep 2
warp-cli --accept-tos registration new || true
warp-cli disconnect || true

# Step 9
step "Creating 15 Lightweight Brave Web Apps"
APP_DIR="$HOME/.local/share/applications"
ICON_DIR="$HOME/.local/share/icons/webapps"
mkdir -p "$APP_DIR" "$ICON_DIR"

create_webapp() {
  local id="$1"
  local name="$2"
  local url="$3"
  local domain="$4"
  local category="${5:-Network;}"
  local fallback_icon_url="${6:-}"
  local icon_path="$ICON_DIR/${id}.png"

  echo "  -> Creating web app: ${name}"
  rm -f "$icon_path"
  curl -fsSL -A "Mozilla/5.0" "https://www.google.com/s2/favicons?domain=${domain}&sz=128" -o "$icon_path" || true

  if [[ ! -s "$icon_path" && -n "$fallback_icon_url" ]]; then
    curl -fsSL -A "Mozilla/5.0" "$fallback_icon_url" -o "$icon_path" || true
  fi

  local icon_ref="$icon_path"
  if [[ ! -s "$icon_path" ]]; then
    icon_ref="brave-browser"
  fi

  cat > "$APP_DIR/webapp-${id}.desktop" <<EOF
[Desktop Entry]
Version=1.0
Type=Application
Name=${name}
Exec=brave-browser --app=${url}
Icon=${icon_ref}
Terminal=false
Categories=${category}
StartupNotify=true
EOF
  chmod +x "$APP_DIR/webapp-${id}.desktop"

  if [[ -f "$HOME/Desktop/webapp-${id}.desktop" ]]; then
    cp "$APP_DIR/webapp-${id}.desktop" "$HOME/Desktop/webapp-${id}.desktop"
    chmod +x "$HOME/Desktop/webapp-${id}.desktop"
  fi
}

create_webapp "zoom"       "Zoom"            "https://app.zoom.us/wc"        "zoom.us"              "Network;"
create_webapp "chatgpt"    "ChatGPT"         "https://chatgpt.com"           "chatgpt.com"          "Network;"
create_webapp "claude"     "Claude"          "https://claude.ai"             "claude.ai"            "Network;"
create_webapp "canva"      "Canva"           "https://www.canva.com"         "canva.com"            "Graphics;Network;"
create_webapp "youtube"    "YouTube"         "https://www.youtube.com"       "youtube.com"          "AudioVideo;Network;"
create_webapp "whatsapp"   "WhatsApp Web"    "https://web.whatsapp.com"      "whatsapp.com"         "Network;" "https://upload.wikimedia.org/wikipedia/commons/thumb/6/6b/WhatsApp.svg/128px-WhatsApp.svg.png"
create_webapp "gemini"     "Google Gemini"   "https://gemini.google.com"     "gemini.google.com"    "Network;"
create_webapp "gmail"      "Gmail"           "https://mail.google.com"       "mail.google.com"      "Network;"
create_webapp "gdrive"     "Google Drive"    "https://drive.google.com"      "drive.google.com"     "Office;Network;"
create_webapp "gdocs"      "Google Docs"     "https://docs.google.com"       "docs.google.com"      "Office;Network;"
create_webapp "gsheets"    "Google Sheets"   "https://sheets.google.com"     "sheets.google.com"    "Office;Network;"
create_webapp "gmeet"      "Google Meet"     "https://meet.google.com"       "meet.google.com"      "Network;"
create_webapp "gcalendar"  "Google Calendar" "https://calendar.google.com"   "calendar.google.com"  "Office;Network;"
create_webapp "gmaps"      "Google Maps"     "https://maps.google.com"       "maps.google.com"      "Network;"
create_webapp "gphotos"    "Google Photos"   "https://photos.google.com"     "photos.google.com"    "Graphics;Network;"

# Step 10
step "Installing 'Update Everything' App & Icon"
sudo curl -fsSL "${REPO_RAW_URL}/update-everything.sh" -o /usr/local/bin/update-everything
sudo chmod +x /usr/local/bin/update-everything

UPD_ICON_PATH="$ICON_DIR/update-everything.png"
curl -fsSL "${REPO_RAW_URL}/update-everything.png" -o "$UPD_ICON_PATH" || true
UPD_ICON_REF="$UPD_ICON_PATH"
if [[ ! -s "$UPD_ICON_PATH" ]]; then
  UPD_ICON_REF="system-software-update"
fi

cat > "$APP_DIR/update-everything.desktop" <<EOF
[Desktop Entry]
Version=1.0
Type=Application
Name=Update Everything
Comment=Update system, all apps, firmware, and touchpad gestures
Exec=qterminal -e /usr/local/bin/update-everything
Icon=${UPD_ICON_REF}
Terminal=false
Categories=System;Settings;
StartupNotify=true
EOF
chmod +x "$APP_DIR/update-everything.desktop"

# Also place a one-click shortcut on the Desktop
mkdir -p "$HOME/Desktop"
cp "$APP_DIR/update-everything.desktop" "$HOME/Desktop/update-everything.desktop"
chmod +x "$HOME/Desktop/update-everything.desktop"

update-desktop-database "$APP_DIR" 2>/dev/null || true

# Step 11
step "Configuring Custom LXQt Keyboard Shortcuts"
LXQT_DIR="$HOME/.config/lxqt"
GKS_FILE="$LXQT_DIR/globalkeyshortcuts.conf"
mkdir -p "$LXQT_DIR"

pkill lxqt-globalkeysd 2>/dev/null || true

if [[ ! -f "$GKS_FILE" && -f /etc/xdg/lxqt/globalkeyshortcuts.conf ]]; then
  cp /etc/xdg/lxqt/globalkeyshortcuts.conf "$GKS_FILE"
fi

if ! grep -q "Custom Office Shortcuts" "$GKS_FILE" 2>/dev/null; then
  cat >> "$GKS_FILE" <<'EOF'

# Custom Office Shortcuts
[Super_L.101]
Comment=Open LXQt App Menu
Enabled=true
path=/panel/mainmenu/show_hide

[Meta%2BI.102]
Comment=Open Settings
Enabled=true
Exec=lxqt-config

[Control%2BShift%2BEscape.103]
Comment=Open Task Manager
Enabled=true
Exec=qps

[Meta%2BB.104]
Comment=Open Brave Browser
Enabled=true
Exec=brave-browser

[Alt%2Bsemicolon.105]
Comment=Shutdown System
Enabled=true
Exec=systemctl, poweroff

[Alt%2Bapostrophe.106]
Comment=Restart System
Enabled=true
Exec=systemctl, reboot
EOF
fi

if ! grep -q "Meta%2BP.107" "$GKS_FILE" 2>/dev/null; then
  cat >> "$GKS_FILE" <<'EOF'

[Meta%2BP.107]
Comment=Display and Projector Settings (HDMI)
Enabled=true
Exec=lxqt-config-monitor
EOF
fi

if ! grep -q "Control%2BAlt%2BT.108" "$GKS_FILE" 2>/dev/null; then
  cat >> "$GKS_FILE" <<'EOF'

[Control%2BAlt%2BT.108]
Comment=Open Terminal (QTerminal)
Enabled=true
Exec=qterminal
EOF
fi

# Step 12
step "Setting up Universal Touchpad & Windows-Style Gestures"
sudo apt install -y libinput-tools xdotool wmctrl

sudo mkdir -p /etc/X11/xorg.conf.d
sudo tee /etc/X11/xorg.conf.d/30-touchpad.conf > /dev/null <<'EOF'
Section "InputClass"
    Identifier "libinput touchpad catchall"
    Driver "libinput"
    MatchIsTouchpad "on"
    MatchDevicePath "/dev/input/event*"
    Option "Tapping" "on"
    Option "NaturalScrolling" "true"
    Option "ClickMethod" "clickfinger"
EndSection
EOF

sudo gpasswd -a "$USER" input
rm -rf /tmp/libinput-gestures
git clone --depth 1 https://github.com/bulletmark/libinput-gestures.git /tmp/libinput-gestures
(cd /tmp/libinput-gestures && sudo make install)
rm -rf /tmp/libinput-gestures

mkdir -p "$HOME/.config" "$HOME/.config/autostart"
cat > "$HOME/.config/libinput-gestures.conf" <<'EOF'
# 3-finger left/right: switch apps (Alt+Tab / Alt+Shift+Tab)
gesture swipe left  3 xdotool key alt+Tab
gesture swipe right 3 xdotool key alt+Shift+Tab

# 3-finger up/down: restore windows / show desktop
gesture swipe up    3 wmctrl -k off
gesture swipe down  3 wmctrl -k on

# 4-finger left/right: next / previous virtual desktop
gesture swipe left  4 xdotool key ctrl+alt+Right
gesture swipe right 4 xdotool key ctrl+alt+Left

# 4-finger up/down: restore windows / show desktop
gesture swipe up    4 wmctrl -k off
gesture swipe down  4 wmctrl -k on
EOF

cat > "$HOME/.config/autostart/libinput-gestures.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=Libinput Gestures
Exec=libinput-gestures
Terminal=false
X-GNOME-Autostart-enabled=true
EOF

# Step 13
step "Configuring Instant-Launch Icons, Custom Wallpaper & Larger Taskbar"
WALLPAPER_DIR="$HOME/.local/share/wallpapers"
mkdir -p "$WALLPAPER_DIR"
WALLPAPER_PATH=""

if curl -fsSL "${REPO_RAW_URL}/wallpaper.jpg" -o "${WALLPAPER_DIR}/office-wallpaper.jpg" && [[ -s "${WALLPAPER_DIR}/office-wallpaper.jpg" ]]; then
  WALLPAPER_PATH="${WALLPAPER_DIR}/office-wallpaper.jpg"
  echo "  -> Downloaded wallpaper.jpg"
elif curl -fsSL "${REPO_RAW_URL}/wallpaper.png" -o "${WALLPAPER_DIR}/office-wallpaper.png" && [[ -s "${WALLPAPER_DIR}/office-wallpaper.png" ]]; then
  WALLPAPER_PATH="${WALLPAPER_DIR}/office-wallpaper.png"
  echo "  -> Downloaded wallpaper.png"
else
  echo -e "  ${YELLOW}-> No wallpaper.jpg or wallpaper.png found in repo; keeping current wallpaper.${NC}"
fi

if [[ -d "$HOME/Desktop" ]]; then
  chmod +x "$HOME/Desktop/"*.desktop 2>/dev/null || true
fi

pkill pcmanfm-qt 2>/dev/null || true
pkill lxqt-panel 2>/dev/null || true

python3 - "$WALLPAPER_PATH" <<'PYEOF'
import configparser, os, sys

wallpaper = sys.argv[1]

pcman_conf = os.path.expanduser("~/.config/pcmanfm-qt/lxqt/settings.conf")
os.makedirs(os.path.dirname(pcman_conf), exist_ok=True)
cfg = configparser.RawConfigParser()
cfg.optionxform = str
if os.path.exists(pcman_conf):
    cfg.read(pcman_conf)
if not cfg.has_section("Behavior"):
    cfg.add_section("Behavior")
cfg.set("Behavior", "QuickExec", "true")
if wallpaper:
    if not cfg.has_section("Desktop"):
        cfg.add_section("Desktop")
    cfg.set("Desktop", "Wallpaper", wallpaper)
    cfg.set("Desktop", "WallpaperMode", "crop")
with open(pcman_conf, "w") as f:
    cfg.write(f, space_around_delimiters=False)

panel_conf = os.path.expanduser("~/.config/lxqt/panel.conf")
os.makedirs(os.path.dirname(panel_conf), exist_ok=True)
pcfg = configparser.RawConfigParser()
pcfg.optionxform = str
if os.path.exists(panel_conf):
    pcfg.read(panel_conf)
elif os.path.exists("/etc/xdg/lxqt/panel.conf"):
    pcfg.read("/etc/xdg/lxqt/panel.conf")
if not pcfg.has_section("panel1"):
    pcfg.add_section("panel1")
pcfg.set("panel1", "panelSize", "42")
pcfg.set("panel1", "iconSize", "28")
with open(panel_conf, "w") as f:
    pcfg.write(f, space_around_delimiters=False)
PYEOF

# Step 14
step "Handing Wi-Fi & Ethernet to NetworkManager & Finalizing"
sudo cp -n /etc/network/interfaces /etc/network/interfaces.bak 2>/dev/null || true
sudo tee /etc/network/interfaces > /dev/null <<'EOF'
source /etc/network/interfaces.d/*

auto lo
iface lo inet loopback
EOF

sudo systemctl enable NetworkManager bluetooth cups tlp
sudo systemctl set-default graphical.target

echo -e "\n${GREEN}======================================================"
echo -e " [####################] 100% — Setup Complete!"
echo -e " Rebooting in 5 seconds... (Press Ctrl+C to cancel)"
echo -e "======================================================${NC}"
sleep 5
sudo reboot
