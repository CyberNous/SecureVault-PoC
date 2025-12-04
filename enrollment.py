import tkinter as tk
from tkinter import messagebox, filedialog
import pyudev
import json
import os
import shutil
from datetime import datetime

# --- KONFIGURATION ---
# Wir gehen davon aus, dass der Master-Key im selben Ordner liegt wie das Skript
PROJECT_DIR = os.path.dirname(os.path.abspath(__file__))
DB_FILE = os.path.join(PROJECT_DIR, "assets.json")
MASTER_KEY_FILE = os.path.join(PROJECT_DIR, "master_key.key")

# --- BACKEND LOGIK ---

def get_usb_devices():
    """Scannt alle angeschlossenen USB-Geräte."""
    context = pyudev.Context()
    devices = []
    
    for device in context.list_devices(subsystem='usb'):
        if 'ID_SERIAL_SHORT' in device.properties:
            serial = device.properties['ID_SERIAL_SHORT']
            vendor = device.properties.get('ID_VENDOR', 'Unknown')
            model = device.properties.get('ID_MODEL', 'Unknown')
            
            dev_info = {
                "label": f"{vendor} {model} ({serial})",
                "serial": serial,
                "vendor": vendor,
                "model": model
            }
            devices.append(dev_info)
    return devices

def handle_registration(device_info, owner_name):
    """Managt DB-Eintrag und Key-Installation."""
    
    # 1. DATENBANK UPDATE
    db_data = {"registered_devices": []}
    if os.path.exists(DB_FILE):
        try:
            with open(DB_FILE, 'r') as f:
                db_data = json.load(f)
        except:
            pass

    # Prüfen ob Serial schon existiert
    existing_index = -1
    for idx, dev in enumerate(db_data["registered_devices"]):
        if dev["serial_number"] == device_info["serial"]:
            existing_index = idx
            break
    
    # Entscheidung: Neu oder Update?
    if existing_index >= 0:
        confirm = messagebox.askyesno("Stick bekannt", 
                                      f"Dieser Stick ({device_info['serial']}) ist bereits registriert.\n\n"
                                      "Möchtest du ihn reparieren (Key neu schreiben)?")
        if not confirm:
            return False, "Abbruch durch Benutzer."
        # Wir updaten nur den Zeitstempel/Besitzer, lassen den Eintrag aber drin
        db_data["registered_devices"][existing_index]["owner"] = owner_name
        db_data["registered_devices"][existing_index]["registered_at"] = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    else:
        # Neuer Eintrag
        new_entry = {
            "serial_number": device_info["serial"],
            "vendor": device_info["vendor"],
            "model": device_info["model"],
            "owner": owner_name,
            "registered_at": datetime.now().strftime("%Y-%m-%d %H:%M:%S"),
            "status": "ACTIVE"
        }
        db_data["registered_devices"].append(new_entry)

    # DB Speichern
    with open(DB_FILE, 'w') as f:
        json.dump(db_data, f, indent=4)

    # 2. KEY INSTALLATION (Der wichtige Teil!)
    if not os.path.exists(MASTER_KEY_FILE):
        return False, f"Master Key Datei nicht gefunden!\n{MASTER_KEY_FILE}"

    # Wir fragen den User, wo der Stick eingehängt ist (Sicherste Methode)
    messagebox.showinfo("Stick auswählen", "Bitte wähle im nächsten Fenster das LAUFWERK deines USB-Sticks aus.")
    target_dir = filedialog.askdirectory(title="Wähle das USB-Laufwerk")
    
    if not target_dir:
        return True, "Registriert, aber Key NICHT kopiert (Kein Laufwerk gewählt)."

    # Ordner und Datei erstellen
    keychain_dir = os.path.join(target_dir, "SecureVault_KeyChain")
    try:
        os.makedirs(keychain_dir, exist_ok=True)
        shutil.copy2(MASTER_KEY_FILE, os.path.join(keychain_dir, "master_key.key"))
    except Exception as e:
        return False, f"Fehler beim Kopieren des Keys:\n{str(e)}"

    return True, f"Erfolg!\nStick registriert & Key installiert auf:\n{keychain_dir}"

# --- FRONTEND (GUI) ---

def refresh_list():
    listbox.delete(0, tk.END)
    global current_devices
    current_devices = get_usb_devices()
    for dev in current_devices:
        listbox.insert(tk.END, dev["label"])

def on_register_click():
    selection = listbox.curselection()
    if not selection:
        messagebox.showwarning("Achtung", "Bitte wähle einen Stick aus.")
        return
    
    selected_device = current_devices[selection[0]]
    owner = entry_owner.get()
    
    if not owner:
        messagebox.showwarning("Fehler", "Bitte gib einen Besitzer ein.")
        return
        
    success, msg = handle_registration(selected_device, owner)
    
    if success:
        messagebox.showinfo("Status", msg)
    else:
        messagebox.showerror("Fehler", msg)

# --- MAIN ---

root = tk.Tk()
root.title("CloudCommand Admin Station v2.0")
root.geometry("500x400")

tk.Label(root, text="SecureVault Enrollment & Repair", font=("Arial", 14, "bold")).pack(pady=10)

tk.Label(root, text="1. USB-Stick auswählen:").pack(anchor="w", padx=20)
listbox = tk.Listbox(root, height=5)
listbox.pack(fill="x", padx=20)
tk.Button(root, text="Scan Devices", command=refresh_list).pack(pady=5)

tk.Label(root, text="2. Besitzer / Verantwortlicher:").pack(anchor="w", padx=20, pady=(15,0))
entry_owner = tk.Entry(root)
entry_owner.pack(fill="x", padx=20)

tk.Label(root, text="3. Aktion:", anchor="w").pack(anchor="w", padx=20, pady=(15,0))
tk.Button(root, text="Stick Registrieren & Key Installieren", bg="#0052cc", fg="white", font=("Arial", 11, "bold"), command=on_register_click).pack(pady=10, fill="x", padx=20)

current_devices = []
refresh_list()
root.mainloop()
