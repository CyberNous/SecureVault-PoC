#!/bin/bash

# KONFIGURATION (Absolute Pfade)
PROJECT_DIR="/home/victus/Projekt_SecureVault"
MOUNT_POINT="$PROJECT_DIR/Local_Safe"
LUKS_MAPPING_NAME="secure_vault_mapped"
LOG_FILE="$PROJECT_DIR/Logs/access_log.txt"

# PRÜFUNG & AKTION
if [ -e "/dev/mapper/$LUKS_MAPPING_NAME" ]; then
    # Log-Ordner sicherstellen
    mkdir -p "$(dirname "$LOG_FILE")"

    echo "$(date) [ALARM] Stick entfernt! Erzwinge Verriegelung..." >> "$LOG_FILE"

    # 1. Aushängen ERZWINGEN (Lazy Unmount)
    # Das '-l' sorgt dafür, dass er sofort aushängt, auch wenn Dateien offen sind!
    umount -l "$MOUNT_POINT"

    # 2. Container schließen
    cryptsetup luksClose "$LUKS_MAPPING_NAME"

    echo "$(date) [ERFOLG] SecureVault verriegelt." >> "$LOG_FILE"
fi
exit 0
