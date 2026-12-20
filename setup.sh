#!/usr/bin/env bash
set -euo pipefail

echo "=== Starting Debian 13 LXQt Office Setup ==="

# 1. Update package lists & core tools
sudo apt update
sudo apt install -y curl wget gpg ca-certificates

# 2. Install LXQt desktop, login manager, and network tools
sudo apt install -y \
  lxqt lightdm network-manager nm-tray

# 3. Install Bluetooth, audio, USB auto-mount (NTFS/exFAT), and printing
sudo apt install -y \
  bluetooth bluez blueman pipewire-audio \
  udisks2 gvfs gvfs-backends exfatprogs ntfs-3g \
  cups system-config-printer

# 4. Install ThinkPad power, AMD graphics/video acceleration, fonts, archives, HDMI layout
sudo apt install -y \
  tlp tlp-rdw \
  amd64-microcode firmware-amd-graphics mesa-va-drivers \
  fonts-liberation fonts-noto-color-emoji \
  zip unzip p7zip-full arandr

# 5. Install office apps & everyday tools (Camera + Calculator + PDF Editor)
sudo apt install -y \
  libreoffice vlc xournalpp \
  guvcview galculator

# 6. Protect core LXQt and remove Firefox ESR
sudo apt-mark manual lxqt-core
sudo apt purge -y firefox-esr || true
sudo apt autoremove --purge -y

# 7. Install Brave Browser (Official APT Repo)
sudo curl -fsSLo /usr/share/keyrings/brave-browser-archive-keyring.gpg \
  https://brave-browser-apt-release.s3.brave.com/brave-browser-archive-keyring.gpg
echo "deb [signed-by=/usr/share/keyrings/brave-browser-archive-keyring.gpg] https://brave-browser-apt-release.s3.brave.com/ stable main" \
  | sudo tee /etc/apt/sources.list.d/brave-browser-release.list > /dev/null
sudo apt update
sudo apt install -y brave-browser

# 8. Install Cloudflare WARP (Free, lightweight, no-login VPN)
. /etc/os-release
curl -fsSL https://pkg.cloudflareclient.com/pubkey.gpg \
  | sudo gpg --yes --dearmor --output /usr/share/keyrings/cloudflare-warp-archive-keyring.gpg
echo "deb [signed-by=/usr/share/keyrings/cloudflare-warp-archive-keyring.gpg] https://pkg.cloudflareclient.com/ ${VERSION_CODENAME} main" \
  | sudo tee /etc/apt/sources.list.d/cloudflare-client.list > /dev/null
sudo apt update
sudo apt install -y cloudflare-warp

# Register WARP anonymously (no account/login needed) and keep it OFF until you turn it on
sudo systemctl enable --now warp-svc
sleep 2
warp-cli --accept-tos registration new || true
warp-cli disconnect || true

# 9. Create Lightweight Brave Web Apps (0 MB RAM when closed; only start when clicked)
APP_DIR="$HOME/.local/share/applications"
ICON_DIR="$HOME/.local/share/icons/webapps"
mkdir -p "$APP_DIR" "$ICON_DIR"

create_webapp() {
  local id="$1"
  local name="$2"
  local url="$3"
  local domain="$4"
  local category="${5:-Network;}"
  local icon_path="$ICON_DIR/${id}.png"

  # Fetch crisp app icon (falls back to Brave icon if offline/blocked)
  curl -fsSL "https://www.google.com/s2/favicons?domain=${domain}&sz=128" -o "$icon_path" || true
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
}

# Work, AI & Media Web Apps
create_webapp "zoom"       "Zoom"           "https://app.zoom.us/wc"        "zoom.us"              "Network;"
create_webapp "chatgpt"    "ChatGPT"        "https://chatgpt.com"           "chatgpt.com"          "Network;"
create_webapp "claude"     "Claude"         "https://claude.ai"             "claude.ai"            "Network;"
create_webapp "canva"      "Canva"          "https://www.canva.com"         "canva.com"            "Graphics;Network;"
create_webapp "youtube"    "YouTube"        "https://www.youtube.com"       "youtube.com"          "AudioVideo;Network;"
create_webapp "whatsapp"   "WhatsApp Web"   "https://web.whatsapp.com"      "web.whatsapp.com"     "Network;"

# Google Web Apps
create_webapp "gemini"     "Google Gemini"   "https://gemini.google.com"    "gemini.google.com"    "Network;"
create_webapp "gmail"      "Gmail"           "https://mail.google.com"      "mail.google.com"      "Network;"
create_webapp "gdrive"     "Google Drive"    "https://drive.google.com"     "drive.google.com"     "Office;Network;"
create_webapp "gdocs"      "Google Docs"     "https://docs.google.com"      "docs.google.com"      "Office;Network;"
create_webapp "gsheets"    "Google Sheets"   "https://sheets.google.com"    "sheets.google.com"    "Office;Network;"
create_webapp "gmeet"      "Google Meet"     "https://meet.google.com"      "meet.google.com"      "Network;"
create_webapp "gcalendar"  "Google Calendar" "https://calendar.google.com"  "calendar.google.com"  "Office;Network;"
create_webapp "gmaps"      "Google Maps"     "https://maps.google.com"      "maps.google.com"      "Network;"
create_webapp "gphotos"    "Google Photos"   "https://photos.google.com"    "photos.google.com"    "Graphics;Network;"

# Refresh LXQt app menu cache
update-desktop-database "$APP_DIR" 2>/dev/null || true

# 10. Enable system services and boot into graphical desktop
sudo systemctl enable NetworkManager bluetooth cups tlp
sudo systemctl set-default graphical.target

echo "=== Setup Complete! Rebooting in 5 seconds... ==="
sleep 5
sudo reboot
