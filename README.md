Projekt-Doku:
SecureVault – Hardware-Token-basierte Datenverschlüsselung
Dieses Projekt dient der Demonstration eines Hochsicherheits-Datenspeichers
(SecureVault) auf Basis von LUKS-Verschlüsselung, bei dem der Zugriff ausschließlich
über einen autorisierten Hardware-Token (USB-Stick) ermöglicht wird.
Ziel ist es, einen "Safe in der Cloud" zu simulieren, dessen Inhalt nur entschlüsselt und
eingehängt werden kann, wenn ein zuvor in einer Whitelist registrierter USB-Stick mit dem
Master-Key eingesteckt ist.
Die Dokumentation gliedert sich in folgende Hauptteile:

1. Vorbereitung und Enrollment: Einrichten der VM, Erstellen der Verzeichnisstruktur
und Implementierung des Python-Tools zur Registrierung (Whitelisting) der
autorisierten Hardware-Tokens.

2. Verschlüsselung und Zugriffssteuerung (Access): Erstellung des verschlüsselten
LUKS-Containers und des Shell-Skripts (access_vault.sh) zur Authentifizierung
des Sticks und zum Öffnen/Einhängen des Safes.

3. Automatisierte Sicherheit (Disconnect): Eines zweiten Skripts
(disconnect_vault.sh), um den Safe sofort zu verriegeln, sobald der
autorisierte USB-Stick abgezogen wird.
Dieses Vorgehen gewährleistet maximale Sicherheit, da der Schlüssel den Rechner niemals
verlässt und die Daten bei physischer Entfernung des Tokens sofort gesperrt werden.





1. Projektinitialisierung und Konfiguration der
Entwicklungsumgebung
Bereitstellung der Systemumgebung und Basisinstallation



1.1 Grundlagen schaffen und System in Betrieb nehmen

1. Projektgrundlagen und Ressourcen
Das fundamentale Element dieses Projekts bildet ein herkömmlicher ISY USB-Stick, der als
zentraler Hardware-Token dient. Die Konfiguration und Durchführung der projektbezogenen
Aufgaben erfordert eine virtuelle Arbeitsumgebung. Hierfür wird ein Computer mit 16 GB
RAM eingesetzt, um eine reibungslose Ausführung von Virtualisierungssoftware und
ressourcenintensiven Prozessen zu gewährleisten.
Des Weiteren wurde Google Gemini zur Korrektur von Text und Code verwendet.

2. Virtualisierungsumgebung
Um eine isolierte und sichere Arbeitsumgebung zu schaffen, wird auf
Virtualisierungstechnologie zurückgegriffen. Die Basis dafür ist die Software VirtualBox des
Herstellers Oracle, die es ermöglicht, ein Gastbetriebssystem innerhalb des Host-Systems
zu betreiben.

3. Betriebssystem
Als Gastbetriebssystem wird Kali Linux verwendet. Die Wahl fiel auf diese Distribution, da
sie eine umfangreiche Sammlung von Werkzeugen für Sicherheitstests, Penetrationstests
und digitale Forensik (speziell im Kontext von USB-Token-Sicherheit) von Haus aus
mitbringt. Das Betriebssystem wird über eine entsprechende ISO-Datei installiert und
eingerichtet.



1.1.1 Installation des Betriebssystems und VM-Konfiguration
Der Aufbau der Arbeitsumgebung beginnt mit der Einrichtung des Betriebssystems.
● Beschaffung und Vorbereitung der ISO:
○ Die aktuelle (Rolling) Kali Linux ISO-Datei muss von der offiziellen Quelle
heruntergeladen werden.
○ Geschätzte Dauer: X Minuten, stark abhängig von der
Internetverbindungsgeschwindigkeit und der Größe der ISO-Datei
(typischerweise 4-6 GB).
● Virtualisierung und USB-Passthrough:
○ Die Installation und spätere Nutzung von Kali Linux erfolgt in einer virtuellen
Maschine (VM) (z. B. VirtualBox oder VMWare Workstation), um das
Host-System vom Projektbetriebssystem zu isolieren.
○ Um den USB-Datenträger direkt aus der VM heraus ansprechen zu können,
muss die USB-Gerätefilterung konfiguriert werden (USB-Passthrough).
○ Schritte in der VM-Software:
■ Navigieren zu den Einstellungen der VM-Maschine.
■ Den Bereich USB oder Anschlüsse auswählen.
■ Den Expertenmodus oder die erweiterten USB-Einstellungen
aktivieren.
■ Einen USB-Filter hinzufügen (+ Symbol).
■ Den spezifischen USB-Stick, der als Installationsziel oder späterer
Datenspeicher dient, aus der Liste auswählen (im vorliegenden Fall:
SanDisk 3.2 Gen1).
○ Geschätzte Dauer: 5 Minuten für die Konfiguration, vorausgesetzt die
USB-Treiber und Erweiterungspakete der VM-Software sind bereits installiert.



1.1.2 Strukturierte Verzeichnisstruktur anlegen
Eine klare und logische Verzeichnisstruktur ist für die Projektorganisation, die Einhaltung von
Sicherheitsstandards und insbesondere für die spätere Beweisführung unerlässlich. Die
Struktur wird im primären Nutzerverzeichnis (~) erstellt.
● Erklärung der Hauptverzeichnisse und deren Zweck:
○ ~/Projekt_SecureVault:
■ Funktion: Dies ist das Hauptverzeichnis (Root-Verzeichnis) des
gesamten Projekts. Alle relevanten Skripte, Konfigurationsdateien und
Unterordner werden hier gesammelt. Es dient als zentraler
Anlaufpunkt.
○ Cloud_Drive:
■ Funktion: Dieses Verzeichnis simuliert einen externen
Cloud-Speicher (z. B. Google Drive, Nextcloud, OneDrive).
■ Zweck: Es dient als der Speicherort für die verschlüsselten Daten
(die Ciphertext-Container). In einem realen Szenario würde der Inhalt
dieses Ordners mit dem Cloud-Dienst synchronisiert. Die Rohdaten
(der Safe) werden hier nie unverschlüsselt abgelegt.
○ Local_Safe:
■ Funktion: Dieses Verzeichnis ist der Einhängepunkt (Mount-Point)
für das entschlüsselte Dateisystem.
■ Zweck: Wenn der verschlüsselte Container (aus Cloud_Drive) mit
dem entsprechenden Schlüssel entschlüsselt und in das System
eingehängt wird, erscheinen die lesbaren, entschlüsselten Daten
ausschließlich hier. Wenn der USB-Stick abgezogen oder der
Container ausgehängt wird, ist dieses Verzeichnis leer. Es stellt den
sicheren Arbeitsbereich dar.
○ Logs:
■ Funktion: Dieses Verzeichnis ist für die revisionssichere Speicherung
von Protokollen und Ausgaben vorgesehen.
■ Zweck: Hier werden alle Log-Dateien gesammelt, die während des
Projekts erzeugt werden (z. B. Skriptausgaben, Verschlüsselungs-
und Entschlüsselungsprotokolle). Diese dienen explizit als
Beweisführung und Dokumentation für die IHK, um die
durchgeführten Schritte, deren Erfolg und die Einhaltung der
Sicherheitsvorkehrungen nachvollziehbar zu machen


1.1.3 Python
Installation der notwendigen Abhängigkeiten und Bibliotheken
Um das Projekt erfolgreich ausführen und insbesondere die grafische Benutzeroberfläche
(GUI) sowie die Geräteerkennung über `udev` nutzen zu können, müssen zunächst einige
Systempakete und Python-Bibliotheken installiert werden.
Vorbereitung des Systems und Installation der Grundpakete
Der erste Schritt besteht darin, die Paketlisten des Systems zu aktualisieren, um
sicherzustellen, dass die neuesten Paketinformationen verfügbar sind:
sudo apt update
Anschließend werden die Hauptkomponenten installiert, die für die Ausführung der
Python-Anwendung erforderlich sind.
Dies umfasst python3-pip zur Verwaltung von Python-Paketen und python3-tk für die
GUI-Funktionalität:
sudo apt install python3-pip python3-tk -y
tk wird für die grafische Benutzeroberfläche (GUI) benötigt
Die Option -y bestätigt dabei automatisch alle Installationsanfragen.
Installation der Python-spezifischen Bibliotheken
Nachdem pip installiert ist, kann die Python-Bibliothek pyudev hinzugefügt werden. Diese
Bibliothek ist essenziell für die Interaktion mit dem Linux-Gerätemanager udev und
ermöglicht der Anwendung, dynamisch auf das Anschließen und Trennen von Geräten (z.B.
USB-Sticks, externe Laufwerke) zu reagieren.
pip3 install pyudev
Mit der erfolgreichen Ausführung dieser Befehle ist die Umgebung für die weitere
Entwicklung und den Betrieb der Anwendung vorbereitet.



1.1.4 enrollment.py: Das Whitelisting-Tool
Bevor der SecureVault genutzt werden kann, muss der autorisierte Hardware-Token
(USB-Stick), der den Master-Key enthält, im System registriert werden. Das Python-Skript
enrollment.py dient als Asset-Management-Tool und stellt eine grafische Oberfläche
(GUI) bereit, um diesen kritischen Whitelisting-Prozess sicher durchzuführen.
Das Skript liest über die pyudev-Bibliothek die eindeutigen Seriennummern der
angeschlossenen USB-Geräte aus und speichert die ID des ausgewählten Sticks zusammen
mit Metadaten (Besitzer, Registrierungsdatum) in der zentralen assets.json-Datenbank.
Diese JSON-Datei ist anschließend die einzige Referenzquelle für das
access_vault.sh-Skript, um festzustellen, ob ein physisch eingesteckter Stick die
Berechtigung zur Entschlüsselung des Tresors besitzt.



1.1.4.2 Analyse: enrollment.py (Das Whitelisting-Tool)
Dieses Skript implementiert die Asset-Management-Komponente des Projekts.

1. ⚙ Initialisierung & Konfiguration
● Zweck: Bereitstellen der notwendigen Module und Definition des Speicherorts der
Whitelist.
● Wichtigste Komponenten:
○ Importe: Lädt tkinter (GUI), pyudev (Hardware-Zugriff), json
(Datenbank) und os.
○ Konstante DB_FILE: Definiert den Namen meiner zentralen Whitelist
(assets.json).

2. 💻 Frontend (GUI mit tkinter)
● Zweck: Stellt die Benutzeroberfläche zur Verfügung, die
ich zur Geräteregistrierung nutze.
● Funktionen:
○ root: Das Hauptfenster der Anwendung.
○ Listenfeld: Zeigt die aktuell angeschlossenen,
identifizierbaren USB-Geräte an.
○ btn_refresh / "Scan USB Ports": Löst die
Backend-Funktion refresh_list() aus, um
das System neu zu scannen.
○ Eingabefeld: Ermöglicht die Eingabe des
Besitzernamens (owner).
○ btn_register / "Stick Registrieren":
Löst die Backend-Funktion
register_selected() aus, um den
gewählten Stick in die Datenbank
einzutragen.

3. ⚙ Backend: Hardware-Erkennung (get_usb_devices)
● Zweck: Auslesen von Hardware-Identifikatoren aus dem Linux-Kernel.
● Prozess (Schritt-für-Schritt):

1. Kontext-Erstellung: Stellt über pyudev.Context() eine Verbindung zur
Systemhardware her.

2. Scan: Durchsucht das usb-Subsystem nach allen angeschlossenen Geräten.

3. Filter: Prüft, ob das Gerät die eindeutige ID_SERIAL_SHORT besitzt (filtert
Maus, Tastatur etc. heraus).

4. Datenextraktion: Liest ID_SERIAL_SHORT, ID_VENDOR (Hersteller) und
ID_MODEL aus.

5. Rückgabe: Gibt eine Liste mit identifizierten USB-Geräten an das Frontend
zurück.

4. 💾 Backend: Datenbank-Management & Key-Distribution
● Zusätzlicher Zweck: Nicht nur das Speichern der ID in der Datenbank, sondern
auch das physische Installieren des kryptografischen Schlüssels
(master_key.key) auf dem USB-Stick.
● Erweiterter Prozess:
○ Laufwerkswahl: Das Skript fordert den Admin auf, den Pfad des USB-Sticks
auszuwählen (via filedialog).
○ Ordner-Erstellung: Es erstellt automatisch den Ordner
SecureVault_KeyChain auf dem Stick.
○ Key-Transfer: Es kopiert die master_key.key vom PC in diesen Ordner
auf dem Stick.
○ Reparatur-Modus: Wenn ein Stick schon in der Datenbank ist, fragt das
Skript, ob der Key erneut kopiert werden soll (Reparatur).

5. 🤝 Zusammenspiel (Gesamter Workflow)
Hier fehlt der physische Kopiervorgang. Der korrekte Ablauf ist jetzt:

1. Der Admin steckt den Stick ein & klickt auf Scan.

2. get_usb_devices liefert die Seriennummer.

3. Der Admin klickt auf Registrieren.

4. NEU: Das System fragt nach dem Speicherort (Laufwerksbuchstabe/Pfad) des
Sticks.

5. NEU: Das Skript kopiert den master_key.key auf den Stick.

6. save_to_whitelist schreibt die Seriennummer in die assets.json.
Die assets.json-Datei übernimmt von nun an die zentrale und ausschließliche Rolle als
Single Source of Truth – die einzige verbindliche Wahrheitsquelle – für die Verwaltung und
Autorisierung sämtlicher Hardware-Tokens. Dies impliziert einen fundamentalen Wandel in
der Verwaltung der Zugangsberechtigungen:

1. Zentrale Autorität: Jede Änderung, Hinzufügung oder Entfernung eines
autorisierten Hardware-Tokens muss zwingend in dieser Datei erfolgen.

2. Ausschluss anderer Quellen: Alle vorherigen, dezentralen oder alternativen
Mechanismen zur Speicherung von Token-Informationen oder zur Autorisierung sind
obsolet und dürfen nicht mehr herangezogen werden.

3. Konsistenz und Integrität: Die Datei stellt die Integrität der gesamten
Token-Datenbank sicher, da sie die einzige Referenzquelle ist. Dies minimiert das
Risiko von Inkonsistenzen, fehlerhaften oder nicht autorisierten Tokens im System.

4. Auditierbarkeit: Aufgrund ihrer zentralen Rolle wird die assets.json zur primären
Grundlage für alle Audit- und Compliance-Prozesse, um die Einhaltung der
Sicherheitsrichtlinien bezüglich der Hardware-Tokens zu überprüfen.





2.Verschlüsselung und Zugriffssteuerung
Implementierung einer hardware-gebundenen AES-256
Container-Verschlüsselung mittels LUKS



2.1 Das SecureVault erstellen (LUKS)
Die Festplattenverschlüsselung ist ein fundamentaler Pfeiler der Datensicherheit, und
unter Linux hat sich LUKS (Linux Unified Key Setup) als der De-facto-Standard etabliert.
LUKS ist nicht nur eine einfache Verschlüsselungsschicht; es ist ein umfassendes
Framework, das Robustheit, Flexibilität und Benutzerfreundlichkeit bietet.
Ich entscheide mich bewusst für LUKS, da es mehrere entscheidende Vorteile gegenüber
einfacheren oder proprietären Lösungen bietet:

1. Standardisierung und Auditierbarkeit: Als Open-Source-Standard wird LUKS von
der gesamten Linux-Community und Sicherheitsexperten umfassend geprüft und
weiterentwickelt. Dies gewährleistet eine hohe Vertrauenswürdigkeit und
Transparenz der Implementierung.

2. Umfassender Schutz (Daten und Metadaten): Im Gegensatz zu manchen
Dateisystem-basierten Verschlüsselungen schützt LUKS nicht nur die eigentlichen
Nutzdaten, sondern auch die Metadaten der Partition. Dazu gehören Informationen
über die verwendete Verschlüsselungsmethode, den Modus (z.B. XTS-AES) und,
was am wichtigsten ist, die Key-Slots. Ohne Zugriff auf diese Metadaten weiß ein
Angreifer nicht einmal, wie die Daten verschlüsselt wurden.

3. Flexible Schlüsselverwaltung (Key-Slots): Ein Schlüsselelement von LUKS ist die
Möglichkeit, bis zu acht verschiedene Schlüssel (Passphrasen oder
Key-Dateien) für ein einziges verschlüsseltes Volume zu hinterlegen. Jeder dieser
sogenannten "Key-Slots" kann unabhängig voneinander verwendet, geändert oder
gelöscht werden, ohne die eigentliche Master-Key-Verschlüsselung der Daten zu
beeinträchtigen.

4. Hardware-Token-Integration: Diese Flexibilität der Schlüsselverwaltung ist perfekt
für unser Vorhaben. Indem wir eine spezielle Key-Datei in einem der Key-Slots
hinterlegen und diese Datei sicher auf unserem Hardware-Token (z.B. einem
FIDO2/U2F-Stick oder einer Smartcard) speichern, können wir das SecureVault ohne
die Eingabe eines langen, komplexen Passworts entschlüsseln. Dies kombiniert die
Sicherheit einer starken Verschlüsselung mit der Bequemlichkeit und dem erhöhten
Schutz eines physischen Tokens.

5. Verwendete Krypto-Primitiven: LUKS verwendet in der Regel starke, moderne
Verschlüsselungsalgorithmen wie AES (Advanced Encryption Standard) im
XTS-Modus (XOR-Encrypt-Transform). XTS ist speziell für die Verschlüsselung
von Festplattenblöcken konzipiert, da es die Verschlüsselung einzelner Blöcke
ermöglicht, ohne dass ein Fehler in einem Block die Entschlüsselung anderer Blöcke
beeinflusst.



2.1.1 Erstellung einer leeren Container-Datei
Um die Umgebung für unser Projekt zu initialisieren und die Simulation eines
verschlüsselten Speichers oder einer Cloud-Partition vorzubereiten, ist der erste Schritt die
Erstellung einer leeren Datei, die als Speicher-Container dient.
Dateiname: vault_container.dat
Zweck: Diese Datei wird als Platzhalter für einen großen Speicherblock verwendet, der
später verschlüsselt und gemountet werden soll. Sie simuliert eine dedizierte Partition auf
einem Laufwerk oder, im Kontext einer Cloud-Anwendung, eine große, unstrukturierte Datei,
die als "Tresor" (vault) fungiert.
Größe für Testzwecke: Für ein schnelles Aufsetzen und initiale Tests wird eine Größe von
100 MB (Megabyte) festgelegt. Dies ermöglicht eine realistische Simulation der Lese- und
Schreibvorgänge ohne die Notwendigkeit, sehr große Dateien zu handhaben, was den
Testprozess erheblich beschleunigt.
Vorgehensweise zur Erstellung (typischerweise auf Linux/macOS):
Die Datei kann auf Unix-artigen Systemen (Linux, macOS) mit dem Befehl dd erstellt
werden, wobei Nullen in die Datei geschrieben werden, um die gewünschte Größe zu
erreichen:
dd if=/dev/zero of=vault_container.dat bs=1M count=100
Erläuterung:
● if=/dev/zero stellt einen unendlichen Strom von Null-Bytes bereit;
● of=vault_container.dat legt den Ausgabedateinamen fest;
● bs=1M setzt die Blockgröße auf 1 Megabyte;
● count=100 schreibt 100 Blöcke, was 100 MB ergibt.
Ergebnis: Nach Ausführung des Befehls existiert eine leere Datei mit exakt 100 MB, die als
Basis für die weiteren Schritte der Verschlüsselung und des Mount-Vorgangs dienen wird.



2.1.2 Generierung des Master-Keys
Ziel: Erstellung eines hochsicheren, zufälligen Master-Keys, der als zentraler Schlüssel für
die gesamte Verschlüsselungsarchitektur dient.
Vorgehen:
Der Master-Key wird durch die Generierung einer kleinen, zufälligen Datei erzeugt. Es ist
entscheidend, dass diese Datei eine ausreichend hohe Entropie aufweist, um eine
Brute-Force-Attacke praktisch unmöglich zu machen. Hierfür sollten kryptografisch sichere
Zufallszahlengeneratoren (CSPRNGs) verwendet werden, die auf Betriebssystemebene
verfügbar sind (z.B. /dev/urandom unter Linux/macOS oder die entsprechenden
Windows-APIs).
Details zur Generierung:
1. Größe: Die Datei muss nicht groß sein. Eine Größe von 16 bis 32 Byte
(entsprechend 128 bis 256 Bit) ist für einen AES-Schlüssel (Advanced Encryption
Standard) mehr als ausreichend. Größere Schlüssel bringen keinen signifikanten
Sicherheitsgewinn, können aber die Handhabung erschweren.
2. Entropie-Quelle: Sicherstellen, dass die Quelle der Zufallszahlen eine hohe,
nicht-deterministische Qualität liefert.
3. Speicherung: Nach der Generierung muss dieser Master-Key extrem geschützt
werden.
Wichtiger Kontext – Der zukünftige Speicherort:
Das ist der Schlüssel, der später auf einen dedizierten USB-Stick kopiert und dort
dauerhaft gespeichert wird. Dieser USB-Stick dient als physisches Sicherheits-Token (oft als
"Hardware Security Module" in kleinerem Maßstab betrachtet). Ohne diesen physischen
Master-Key-Träger ist eine Entschlüsselung der geschützten Daten unmöglich.
Anmerkung: Die Trennung von Schlüssel (USB-Stick) und verschlüsselten Daten
(Speicherort) ist ein fundamentales Sicherheitsprinzip.



2.1.3 Verschlüsselung des Containers mit dem Key-File
Zielsetzung: Das primäre Ziel dieses Schritts ist die kryptografische Sicherung des
zuvor erstellten Container-Files. Dies wird durch die Formatierung des Containers als
LUKS (Linux Unified Key Setup)-Volume erreicht, wobei wir eine dedizierte
Key-Datei anstelle eines traditionellen, manuell einzugebenden Passworts
verwenden.
Vorgehensweise:
1. Formatierung als LUKS-Volume: Die Container-Datei wird mit dem cryptsetup
Werkzeug initialisiert und als verschlüsseltes Block-Device nach dem
LUKS-Standard formatiert. LUKS bietet einen robusten und standardisierten Weg zur
Festplattenverschlüsselung, der Metadaten zur Schlüsselverwaltung und zur
Überprüfung der Integrität speichert.

2. Verwendung des Key-Files: Anstatt in der Kommandozeile zur Eingabe eines
Passworts aufgefordert zu werden, verwenden wir die zuvor generierte, hochsichere
Key-Datei (master\_key.key) als kryptografischen Schlüssel. Diese Key-Datei,
die typischerweise eine zufällige Byte-Sequenz mit hoher Entropie enthält, wird dem
LUKS-Header hinzugefügt. Die Verwendung eines Key-Files ist im Vergleich zu
einem vom Menschen merkbaren Passwort oft sicherer, da die Länge und
Komplexität des Schlüssels nicht durch die menschliche Merkfähigkeit begrenzt wird.

3. Befehlsstruktur (Exemplarisch): Der genaue Befehl zur Initialisierung wird in etwa
folgendermaßen strukturiert sein, um die Container-Datei zu verschlüsseln und den
Key-File als primären Entsperrschlüssel zu registrieren:
cryptsetup luksFormat /pfad/zur/container-datei --key-file /pfad/zum/master_key.key
○ Hinweis: Es ist entscheidend, dass die master\_key.key-Datei an einem
sicheren Ort aufbewahrt wird, da ohne diese Datei der Zugriff auf den
verschlüsselten Container unmöglich ist.
Resultat: Nach erfolgreicher Ausführung dieses Schrittes enthält die Container-Datei einen
LUKS-Header, und der gesamte Datenbereich ist mit einem starken Algorithmus (z. B.
AES-256) verschlüsselt, wobei der Entschlüsselungsprozess ausschließlich über die
angegebene Key-Datei gesteuert wird.





3.Entwicklung der automatisierten
Zugriffssteuerung und Verriegelungslogik
Implementierung der Bash-basierten Steuerungsroutinen für
Authentifizierung, Mounting und den aktiven "Wächter-Modus".


3.1 Implementierung der Bash-basierten Steuerungsroutinen
Die kryptografische Basis durch LUKS ist zwar unerlässlich, doch erst die intelligente
Orchestrierung macht aus einem verschlüsselten Container einen benutzerfreundlichen und
sicheren „SecureVault“. In diesem Kapitel wird die Entwicklung der Steuerungslogik
beschrieben, die als Bindeglied zwischen der Hardware (USB-Token), dem Betriebssystem
und dem verschlüsselten Datenträger fungiert.
Ich realisiere diese Steuerung durch zwei spezialisierte Bash-Skripte (access_vault.sh
und disconnect_vault.sh), die nach dem Prinzip der „Hardware-gebundenen
Authentifizierung“ arbeiten. Dieser Ansatz bietet entscheidende Vorteile gegenüber
manuellen Mount-Vorgängen:
● Deterministische Authentifizierung: Das Zugriffsskript (access_vault.sh)
eliminiert menschliche Fehlerquellen. Es verlässt sich nicht auf variable Systempfade
(wie /dev/sdb1), sondern identifiziert den autorisierten Token zweifelsfrei anhand
unveränderlicher Hardware-Identifikatoren (Vendor-ID und Product-ID). Erst nach
positiver Verifizierung der Hardware und dem Auffinden des kryptografischen
Schlüssels (master_key.key) wird der Entschlüsselungsprozess eingeleitet.
● Dynamischer Wächter-Modus (Live-Monitoring): Sicherheit ist kein statischer
Zustand, sondern ein Prozess. Anstatt den Container nur zu öffnen und sich selbst
zu beenden, wechselt das Zugriffsskript nach erfolgreichem Mount in eine aktive
Überwachungsschleife (Watchdog). Es prüft in Echtzeit die Präsenz des
Hardware-Tokens. Dies realisiert eine „Dead Man’s Switch“-Logik: Sobald die
Verbindung zum Token abreißt (z.B. durch Abziehen oder Diebstahl), wird sofort und
automatisiert die Verriegelung eingeleitet.
● Erzwungene Integrität durch „Fail-Secure“: Das Verriegelungsskript
(disconnect_vault.sh) folgt dem Sicherheitsprinzip „Fail-Secure“. Im Falle eines
Sicherheitsvorfalls (Entfernen des Tokens) wird nicht höflich um das Aushängen
gebeten, sondern die Verbindung mittels „Lazy Unmount“ (umount -l) und
sofortigem Schließen des LUKS-Containers (cryptsetup luksClose) getrennt.
Dies stellt sicher, dass sensible Daten im RAM oder Cache sofort verworfen werden
und der Container auf der Festplatte wieder in seinen vollständig verschlüsselten
Ruhezustand (Data-at-Rest) zurückfällt.
● Automatisierte Berechtigungsverwaltung: Ein häufiges Problem bei
verschlüsselten Containern unter Linux ist die Diskrepanz zwischen Root-Rechten
(für das Mounten nötig) und Benutzer-Rechten (für das Arbeiten nötig). Die
Skriptlogik übernimmt die automatische Rechtevergabe (chown) direkt nach dem
Mount-Vorgang. Dies gewährleistet, dass der Endanwender nahtlos im Local_Safe
arbeiten kann, ohne Sicherheitsbarrieren durch falsche Dateiberechtigungen zu
riskieren.



3.2 Analyse: access_vault.sh (Core Security Logic)
Dieses Skript bildet das Herzstück der Sicherheitsarchitektur. Es orchestriert das
Zusammenspiel zwischen physischer Hardware, kryptografischen Layern und dem
Betriebssystem.
1. ⚙ Konfiguration & Umgebung
● Zweck: Definition einer robusten Laufzeitumgebung, die unabhängig vom
ausführenden Benutzer (Root vs. Standard-User) funktioniert.
● Wichtigste Komponenten:
○ Absolute Pfade: Nutzung von PROJECT_DIR als festen Anker
(/home/victus/...), um Pfad-Probleme bei der Ausführung mit sudo zu
eliminieren.
○ Hardware-Binding: Festlegung der unveränderlichen TARGET_VENDOR und
TARGET_PRODUCT IDs (z.B. 058f:6387), um den Stick eindeutig zu
identifizieren, unabhängig vom zugewiesenen Port (sdb, sdc, etc.).
○ Disconnect-Trigger: Pfad zum Notfall-Skript (disconnect_vault.sh), das
bei Sicherheitsverletzungen aufgerufen wird.
2. 🔌 Backend: Hardware-Suche & Mounting (find_and_mount_stick)
● Zweck: Dynamisches Auffinden des korrekten Hardware-Tokens im
Systemdschungel von Linux.
● Prozess (Schritt-für-Schritt):
○ Iteration: Das Skript durchsucht alle Blockgeräte (lsblk), die mit sd
beginnen.
○ Hardware-Abfrage: Für jedes Gerät werden mittels udevadm info die
Vendor- und Product-IDs direkt vom Controller abgefragt.
○ Match & Mount: Sobald die IDs mit der Konfiguration übereinstimmen, wird
die Partition ermittelt und zwangsweise an einen definierten, stabilen Ort
(Hardware_Token_Mount) eingehängt. Dies verhindert Fehler durch
wechselnde Systempfade (wie /run/media/...).
3. 🔑 Authentifizierung & Schlüsselsuche
● Zweck: Verifikation des "Besitz"-Faktors (Haben).
● Prozess:
○ Dynamische Suche: Anstatt einen starren Pfad vorauszusetzen (der durch
Tippfehler wie Keychain vs KeyChain scheitern könnte), nutzt das Skript
den find-Befehl.
○ Validierung: Es sucht rekursiv auf dem gemounteten Token nach der Datei
master_key.key. Wird sie nicht gefunden, bricht der Prozess ab (Zugriff
verweigert).
4. 🔓 Entschlüsselung & Bereitstellung (Container-Management)
● Zweck: Das Öffnen des Tresors und die Übergabe an den Benutzer.
● Prozess:
○ LUKS-Unlock: Der gefundene Schlüssel wird an cryptsetup luksOpen
übergeben. Dies öffnet den AES-256-Container.
○ Filesystem-Mounting: Der entschlüsselte Container wird in den Ordner
Local_Safe eingehängt.
○ Auto-Formatierung: Erkennt das Skript einen neuen, leeren Container
(erster Start), formatiert es ihn automatisch mit mkfs.ext4.
○ Rechte-Korrektur (Crucial Step): Da mount mit Root-Rechten läuft, gehört
der Ordner initial root. Das Skript führt abschließend chown -R
victus:victus aus, um dem Endanwender volle Schreibrechte im Tresor
zu geben.
5. 🛡 Der Wächter-Modus (Dead Man's Switch)
● Zweck: Aktive Überwachung der Hardware-Präsenz während der Sitzung (Runtime
Security).
● Funktionsweise:
○ Das Skript beendet sich nach dem Öffnen nicht.
○ Es tritt in eine Endlosschleife (while true) ein.
○ Alle 2 Sekunden prüft es: "Ist die Key-Datei noch lesbar?"
○ Sicherheitsvorfall: Sobald der Stick entfernt wird (Datei nicht mehr lesbar),
löst der Wächter sofort das externe Skript disconnect_vault.sh aus und
beendet die Sitzung.
6. 🤝 Das Sicherheits-Prinzip
Dieses Skript realisiert das Konzept der Hardware-gebundenen Echtzeit-Autorisierung.
● Kein Caching: Der Schlüssel wird nicht im RAM zwischengespeichert, sondern
seine physische Präsenz wird kontinuierlich verifiziert.
● Fail-Secure: Der Standardzustand des Systems ist "Geschlossen". Nur die aktive
Kombination aus korrekter Hardware-ID und korrekter Schlüsseldatei hält den Tresor
offen.
● Transparenz: Für den Nutzer (victus) ist der Prozess unsichtbar. Er steckt den
Stick ein, startet das Skript und erhält sofortigen Zugriff, ohne sich um Mount-Points,
Root-Rechte oder Kryptografie kümmern zu müssen.


3.3 Analyse: disconnect_vault.sh (Fail-Secure & Lockdown
Mechanism)
Dieses Skript dient als "Not-Aus-Schalter". Es erzwingt die sofortige Trennung und
kryptografische Versiegelung des Tresors und stellt sicher, dass das System bei Verlust des
Hardware-Tokens in einen sicheren Zustand (Fail-Secure) zurückfällt.
1. ⚙ Konfiguration & Pfad-Management
● Zweck: Sicherstellen, dass das Skript auch bei automatisiertem Aufruf (z.B. durch
den Linux-Kernel/udev) fehlerfrei operiert.
● Wichtigste Komponenten:
○ Absolute Pfad-Referenzierung: Wie im Zugriffsskript werden Pfade über
PROJECT_DIR (/home/victus/...) definiert. Dies ist kritisch, da
udev-Regeln Skripte oft in einer minimalen Umgebung (als Root, ohne
User-Kontext) ausführen.
○ Targeting: Exakte Definition, welcher Mount-Point (Local_Safe) und
welcher LUKS-Mapper (secure_vault_mapped) betroffen sind.
2. 🔍 Zustandsprüfung (Condition Check)
● Zweck: Vermeidung von Fehlern durch unnötige Ausführung.
● Prozess:
○ Prüfung auf Existenz: Das Skript prüft mittels if [ -e
"/dev/mapper/..." ], ob der verschlüsselte Container überhaupt
geöffnet ist.
○ Logik: Ist der Container bereits geschlossen, beendet sich das Skript lautlos
(Idempotenz). Ist er offen, wird die Notfall-Routine eingeleitet.
3. 📝 Logging & Audit-Trail
● Zweck: Nachweisbarkeit von Sicherheitsvorfällen (Compliance).
● Prozess:
○ Bevor technische Maßnahmen ergriffen werden, schreibt das Skript einen
Zeitstempel und die Alarm-Meldung [ALARM] Stick entfernt!
Erzwinge Verriegelung... in die Datei access_log.txt.
○ Dies dient der forensischen Nachvollziehbarkeit: Ein Administrator kann
später genau sehen, wann und warum der Zugriff entzogen wurde.
4. 🔒 Aktion: Erzwungenes Aushängen (Lazy Unmount)
● Zweck: Trennung der Dateisystem-Ebene, selbst wenn Dateien noch geöffnet sind.
● Der kritische Befehl: umount -l "$MOUNT_POINT"
● Technische Bedeutung: Das Flag -l (lazy) ist entscheidend für die Stabilität. Ein
normales umount würde fehlschlagen, wenn ein User noch ein Terminal oder eine
Datei im Tresor offen hat ("Device is busy"). Der Lazy Unmount entzieht dem
Dateisystem sofort den Zugriffspunkt und räumt im Hintergrund auf, sobald die
Prozesse beendet sind. Dies verhindert Datenkorruption bei abruptem Entfernen des
Sticks.
5. 🛡 Aktion: Kryptografische Versiegelung (LUKS Close)
● Zweck: Löschen des Masterschlüssels aus dem Arbeitsspeicher (RAM).
● Prozess:
○ Der Befehl cryptsetup luksClose wird ausgeführt.
○ Wirkung: Damit wird das virtuelle Entschlüsselungsgerät
(/dev/mapper/secure_vault_mapped) zerstört. Ab diesem Moment
existieren die Daten auf der Festplatte nur noch als AES-256-verschlüsselter
Chiffretext. Ein Zugriff ohne erneute Vorlage des Hardware-Tokens ist
physikalisch unmöglich.
6. 🤝 Das Sicherheits-Prinzip
Das Skript implementiert das Prinzip "Fail-Secure" (Sicheres Versagen).

● Reaktive Sicherheit: Während access_vault.sh den Zugang gewährt, ist dieses
Skript dafür verantwortlich, den Zugang aktiv zu entziehen.
● Automatisierung: Durch die Kopplung an die Wächter-Schleife (im Access-Skript)
oder udev-Regeln wird menschliches Vergessen ausgeschlossen. Der Benutzer
muss nicht daran denken, "auszuloggen" – das Entfernen des physischen Schlüssels
erzwingt den Logout technisch
● Reaktive Sicherheit: Während access_vault.sh den Zugang gewährt, ist dieses
Skript dafür verantwortlich, den Zugang aktiv zu entziehen.
● Automatisierung: Durch die Kopplung an die Wächter-Schleife (im Access-Skript)
oder udev-Regeln wird menschliches Vergessen ausgeschlossen. Der Benutzer
muss nicht daran denken, "auszuloggen" – das Entfern
