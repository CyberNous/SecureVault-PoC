#!/bin/bash

# ==========================================
# KONFIGURATION
# ==========================================
PROJECT_DIR="/home/victus/Projekt_SecureVault"
DB_FILE="$PROJECT_DIR/assets.json"
CONTAINER_PATH="$PROJECT_DIR/Cloud_Drive/vault_container.dat"
MOUNT_POINT="$PROJECT_DIR/Local_Safe"
LUKS_MAPPING_NAME="secure_vault_mapped"
LOG_FILE="$PROJECT_DIR/Logs/access_log.txt"

# WICHTIG: Pfad zum "Not-Aus"-Skript
DISCONNECT_SCRIPT="$PROJECT_DIR/disconnect_vault.sh"

# IDs deines Sticks (Alcor Micro)
TARGET_VENDOR="058f"
TARGET_PRODUCT="6387"

# Mount-Ziel für den Stick
STICK_MOUNT_POINT="$PROJECT_DIR/Hardware_Token_Mount"


# ==========================================
# FUNKTION: STICK SUCHEN
# ==========================================
find_and_mount_stick() {
    echo "[INFO] Suche USB-Stick mit ID ${TARGET_VENDOR}:${TARGET_PRODUCT}..."
    FOUND_PARTITION=""

    # Suche Gerät mit passender ID
    for DEV_NAME in $(lsblk -ndo NAME | grep '^sd'); do
        FULL_DEV="/dev/$DEV_NAME"
        PARENT_DEV="/dev/$(echo $DEV_NAME | grep -o '^[a-z]*')"
        
        CURRENT_VENDOR=$(udevadm info -n "$PARENT_DEV" --query=property | grep ID_VENDOR_ID | cut -d= -f2)
        CURRENT_PRODUCT=$(udevadm info -n "$PARENT_DEV" --query=property | grep ID_MODEL_ID | cut -d= -f2)

        if [ "$CURRENT_VENDOR" == "$TARGET_VENDOR" ] && [ "$CURRENT_PRODUCT" == "$TARGET_PRODUCT" ]; then
            FOUND_PARTITION="${PARENT_DEV}1"
            break
        fi
    done

    if [ -z "$FOUND_PARTITION" ]; then
        echo "[FEHLER] Kein Stick mit der ID ${TARGET_VENDOR}:${TARGET_PRODUCT} gefunden!"
        exit 1
    fi

    IS_MOUNTED=$(lsblk -no MOUNTPOINT "$FOUND_PARTITION")
    if [ -n "$IS_MOUNTED" ]; then
        echo "[INFO] Stick bereits gemountet: $IS_MOUNTED"
        STICK_MOUNT_POINT="$IS_MOUNTED"
    else
        echo "[INFO] Mounte $FOUND_PARTITION nach $STICK_MOUNT_POINT..."
        mkdir -p "$STICK_MOUNT_POINT"
        mount "$FOUND_PARTITION" "$STICK_MOUNT_POINT"
    fi
}


# ==========================================
# 1. START & KEY-CHECK
# ==========================================
find_and_mount_stick

echo "[INFO] Suche 'master_key.key'..."
KEY_FILE_PATH=$(find "$STICK_MOUNT_POINT" -name "master_key.key" | head -n 1)

if [ -z "$KEY_FILE_PATH" ]; then
    echo "[FEHLER] Stick da, aber Key fehlt!"
    exit 1
fi
echo "[INFO] Schlüssel gefunden: $KEY_FILE_PATH"


# ==========================================
# 2. ÖFFNEN
# ==========================================
if [ ! -e "/dev/mapper/$LUKS_MAPPING_NAME" ]; then
    echo "[INFO] Entschlüssele Container..."
    cryptsetup luksOpen "$CONTAINER_PATH" "$LUKS_MAPPING_NAME" --key-file "$KEY_FILE_PATH"
else
    echo "[INFO] Container war schon offen."
fi


# ==========================================
# 3. MOUNTEN
# ==========================================
echo "[INFO] Hänge Dateisystem ein..."
mount "$MOUNT_POINT" 2>/dev/null || mount /dev/mapper/"$LUKS_MAPPING_NAME" "$MOUNT_POINT"

if [ $? -ne 0 ]; then
    echo "[ACHTUNG] Formatiere neuen Container..."
    mkfs.ext4 /dev/mapper/"$LUKS_MAPPING_NAME"
    mount /dev/mapper/"$LUKS_MAPPING_NAME" "$MOUNT_POINT"
fi

chown -R victus:victus "$MOUNT_POINT"

echo "----------------------------------------------------"
echo "[ERFOLG] TRESOR IST OFFEN."
echo "----------------------------------------------------"


# ==========================================
# 4. WÄCHTER MODUS (DIE VERKNÜPFUNG)
# ==========================================
echo ""
echo "   >>> WÄCHTER AKTIV: ZIEHE DEN STICK, UM ZU SPERREN <<<"
echo "   (Lass dieses Fenster offen)"
echo ""

while true; do
    # 2 Sekunden warten
    sleep 2
    
    # Check: Ist die Key-Datei WEG?
    if [ ! -f "$KEY_FILE_PATH" ]; then
        echo ""
        echo "========================================="
        echo "[ALARM] STICK ENTFERNT! FÜHRE DISCONNECT AUS..."
        echo "========================================="
        
        # HIER IST DER BEFEHL:
        # Wir rufen das andere Skript auf
        bash "$DISCONNECT_SCRIPT"
        
        echo "[INFO] System verriegelt. Beende Wächter."
        break
    fi
done
