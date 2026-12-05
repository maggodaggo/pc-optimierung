# PC-Optimierung

[English](README.md) | **Deutsch**

[![Build](https://github.com/maggodaggo/pc-optimierung/actions/workflows/build.yml/badge.svg)](https://github.com/maggodaggo/pc-optimierung/actions/workflows/build.yml)
[![Release](https://img.shields.io/github/v/release/maggodaggo/pc-optimierung)](https://github.com/maggodaggo/pc-optimierung/releases/latest)
[![Lizenz: MIT](https://img.shields.io/badge/Lizenz-MIT-green.svg)](LICENSE)

Ein **Assistent zum Aufräumen, für Datenschutz und Leistung unter Windows 11/10** – grafische Oberfläche für das PowerShell-Skript `PC_Optimierung_Konsole.ps1`. Er fragt Schritt für Schritt ab, was gemacht werden soll, zeigt **vor jeder Änderung eine Zusammenfassung**, führt die Maßnahmen mit Live-Protokoll aus und liefert ein **Ergebnis je Maßnahme**. Jeder Lauf legt einen **Wiederherstellungspunkt und eine Rücknahmedatei** an, die du auf der Seite **Wiederherstellen** wieder anwenden kannst.

Eine einzige EXE, keine Installation, Oberfläche auf Deutsch und Englisch. Das Skript lässt sich mit seinem Textmenü auch allein nutzen.

> ⚠️ **Nutzung auf eigene Gefahr.** Das Programm ändert mit Administratorrechten Windows-Einstellungen, löscht Caches und temporäre Dateien und kann – wenn du es auswählst – Apps entfernen, Programme aktualisieren oder deinstallieren und Sicherheitsfunktionen abschalten. Bitte lies den [Haftungsausschluss](DISCLAIMER.md); er muss beim ersten Start akzeptiert werden. Nur auf eigenen Rechnern oder mit Erlaubnis der zuständigen IT einsetzen.

![Maßnahmen](docs/screenshots/de-3-massnahmen.png)

## Ablauf

| Schritt | Was passiert |
|---|---|
| **1 Start** | Systemdaten (Modell, CPU, Windows, Laptop/Desktop, Domäne, SSD, winget). Optionen: **Probelauf**, Art der Rückfragen, Laptop wie Desktop, gespeicherte Auswahl vorschlagen. Optional **Systemanalyse** (ändert nichts). |
| **2 Bereiche** | Bereiche wählen – „Empfohlen“ = Wartung, Aufräumen, Datenschutz, Dienste, Leistung, Spiele (wie „A ALLES“ im Textmenü). |
| **3 Maßnahmen** | Jede einzelne Maßnahme mit Beschreibung; Standardmaßnahmen sind vorausgewählt. Was auf diesem Gerät entfällt, ist ausgegraut **mit Grund**. Optionen (z. B. DNS-Anbieter) je Maßnahme. |
| **4 Zusammenfassung** | Alles, was gemacht wird, nach Bereichen – dazu Hinweise (was nicht umkehrbar ist, sicherheitsrelevante Optionen, Dauer). |
| **5 Ausführen** | Das Skript arbeitet in einem eigenen Konsolenfenster (Rückfragen dort beantworten – oder automatisch mit der sicheren Vorgabe „Nein“). Live-Protokoll und Fortschritt im Programm. |
| **6 Ergebnis** | Ergebnis je Maßnahme (ausgeführt / übersprungen / Fehler, Anzahl Änderungen), Offene Punkte, Knöpfe für Sicherungsordner, Protokoll und Neustart. |
| **Wiederherstellen** | Alle Sicherungen (neueste zuerst) mit Inhalt der `Rueckgaengig.cmd`; Rücknahme ausführen, Protokoll/Ordner öffnen, alte Sicherungen löschen, Windows-Systemwiederherstellung öffnen. |

**Reihenfolge:** Der Wiederherstellungspunkt läuft immer **zuerst**, die Systemreparatur (DISM + SFC) immer **zuletzt** – nach allen anderen Änderungen.

| Zusammenfassung | Ergebnis | Wiederherstellen |
|---|---|---|
| ![Zusammenfassung](docs/screenshots/de-4-zusammenfassung.png) | ![Ergebnis](docs/screenshots/de-6-ergebnis.png) | ![Wiederherstellen](docs/screenshots/de-7-wiederherstellen.png) |

## Was sich zurücknehmen lässt – und was nicht

| Über `Rueckgaengig.cmd` umkehrbar | **Nicht** umkehrbar (Windows-Wiederherstellungspunkt bzw. neu installieren) |
|---|---|
| Registry-Werte, Richtlinien, Dienste, geplante Aufgaben, Energieplan, Netzwerkeinstellungen, NVIDIA-Treiberprofil | Gelöschte Dateien und Caches, entfernte Apps (`x_apps`), winget-Updates, Tausch und Deinstallationen |

Vor jedem Lauf wird ein Windows-Wiederherstellungspunkt angelegt (Maßnahme `restore`, standardmäßig ausgewählt). Das Skript schaltet dafür bei Bedarf den Computerschutz für das Systemlaufwerk ein und hebt die 24-Stunden-Sperre für diesen einen Punkt auf.

## Maßnahmen

<details><summary><b>Wartung</b> (7)</summary>

| ID | Maßnahme | Standard |
|---|---|:-:|
| `restore` | Wiederherstellungspunkt + Registry-Sicherung | ✓ |
| `winget` | Programme aktualisieren (winget, einzeln mit Schließen/Neuversuch) | ✓ |
| `wingettask` | Winget-Auto-Update 5 Minuten nach jeder Anmeldung einrichten |  |
| `wingetswap` | Normal installierte Programme finden, die sich gegen ein winget-Paket tauschen lassen |  |
| `wingetlist` | Installierte Programme: über winget verwaltet ja/nein (mit Typ, Bereich, Datum, Updates) |  |
| `vulnscan` | Schwachstellen-Scan der installierten Programme (NVD, CVE.org/CISA, EPSS, KEV) mit Behebung über winget |  |
| `repair` | Systemreparatur (DISM RestoreHealth + SFC) - läuft immer zuletzt |  |

</details>

<details><summary><b>Aufräumen</b> (12)</summary>

| ID | Maßnahme | Standard |
|---|---|:-:|
| `c_temp` | Temp-Ordner (nur Dateien älter als 7 Tage) | ✓ |
| `c_wu` | Windows-Update-Download-Cache + Delivery-Optimization-Cache | ✓ |
| `c_wer` | Fehlerberichte und Absturzabbilder | ✓ |
| `c_cleanmgr` | Windows-Datenträgerbereinigung (cleanmgr) | ✓ |
| `c_winsxs` | Komponentenspeicher (WinSxS) bereinigen | ✓ |
| `c_dns` | DNS-Cache leeren | ✓ |
| `c_shader` | Shader-Caches leeren (NVIDIA, AMD, DirectX) |  |
| `c_teams` | Microsoft-Teams-Cache leeren |  |
| `c_browser` | Browser-Caches (Chrome, Edge, Brave, Firefox - alle Profile) |  |
| `c_bin` | Papierkorb leeren |  |
| `c_reg` | Verwaiste Registry-Einträge entfernen (Deinstallationseinträge, App-Pfade, SharedDLLs, Installer-Ordner) | ✓ |
| `c_dead` | Tote Autostart-Einträge suchen (Löschen nur nach Rückfrage) | ✓ |

</details>

<details><summary><b>Datenschutz</b> (5)</summary>

| ID | Maßnahme | Standard |
|---|---|:-:|
| `p_telemetry` | Telemetrie auf Minimum, Telemetrie-Dienste und -Aufgaben aus | ✓ |
| `p_ads` | Werbe-ID, Tracking, App-Vorschläge und Tipps aus | ✓ |
| `p_activity` | Aktivitätsverlauf aus | ✓ |
| `p_search` | Websuche im Startmenü, Cortana, Copilot, Recall, Widgets aus | ✓ |
| `p_wer` | Fehlerberichterstattung und P2P-Update-Verteilung aus | ✓ |

</details>

<details><summary><b>Dienste</b> (4)</summary>

| ID | Maßnahme | Standard |
|---|---|:-:|
| `s_disable` | Deaktivieren: Karten, Demo, Remote-Registry, Fehlerberichte, Insider, Fax ... | ✓ |
| `s_manual` | Auf manuell: Xbox, Mixed Reality, Telefon, Smartcard, Hotspot, Standort ... | ✓ |
| `s_sysmain` | SysMain (Superfetch) deaktivieren |  |
| `s_spooler` | Druckerspooler deaktivieren |  |

</details>

<details><summary><b>Leistung</b> (14)</summary>

| ID | Maßnahme | Standard |
|---|---|:-:|
| `f_plan` | Energieplan "Ultimative Leistung" | ✓ |
| `f_cpu` | Prozessor: volle Taktung, Turbo aggressiv, Core-Parking aus | ✓ |
| `f_devpower` | Geräte-Stromsparen aus: USB-Suspend, PCIe-ASPM, Festplatten-Standby | ✓ |
| `f_throttle` | Power-Throttling für Hintergrundprogramme aus | ✓ |
| `f_visual` | Oberfläche beschleunigen: Menüverzögerung, Animationen, Transparenz, Autostart-Verzögerung | ✓ |
| `f_visualmax` | Visuelle Effekte komplett auf "Optimale Leistung" |  |
| `f_fs` | Dateisystem: Last-Access-Zeitstempel aus, TRIM sicherstellen | ✓ |
| `f_browserbg` | Edge/Chrome: Start-Boost und Hintergrundbetrieb nach dem Schließen aus | ✓ |
| `f_bgapps` | Store-Apps im Hintergrund generell verbieten |  |
| `f_mmcss` | Multimedia-Scheduler: mehr CPU-Anteil für Spiele/Audio |  |
| `f_hiber` | Ruhezustand und Schnellstart abschalten |  |
| `f_hpet` | HPET-Gerät im Geräte-Manager deaktivieren |  |
| `f_clearpf` | Auslagerungsdatei beim Herunterfahren löschen |  |
| `f_trim` | Laufwerke jetzt optimieren (TRIM bzw. Defragmentierung) |  |

</details>

<details><summary><b>Spiele / Grafik</b> (4)</summary>

| ID | Maßnahme | Standard |
|---|---|:-:|
| `g_mode` | Spielmodus an, Hintergrundaufzeichnung (Game DVR) aus | ✓ |
| `g_windowed` | Optimierungen für Spiele im Fenstermodus + variable Aktualisierungsrate | ✓ |
| `g_hags` | Hardwarebeschleunigte GPU-Planung (HAGS) aktivieren |  |
| `g_hvci` | Speicher-Integrität (Kernisolierung/HVCI) abschalten  -  SICHERHEITSFUNKTION |  |

</details>

<details><summary><b>Netzwerk</b> (9)</summary>

| ID | Maßnahme | Standard |
|---|---|:-:|
| `n_tcp` | TCP auf bewährte Werte: Autotuning normal, RSS an, Heuristik aus | ✓ |
| `n_smb` | Netzwerk-Drosselung bei Multimedia aus, SMB ohne Bandbreitenbremse | ✓ |
| `n_power` | WLAN auf maximale Leistung, EEE/Green-Ethernet der Netzwerkkarte aus | ✓ |
| `n_sleep` | Netzwerkadapter nie in den Ruhezustand schicken |  |
| `n_dns` | DNS-Server mit verschlüsselten Anfragen (DoH) |  |
| `n_nagle` | Nagle-Algorithmus aus (TcpAckFrequency/TCPNoDelay) |  |
| `n_exp` | Experimentell: RSC aus, ECN an |  |
| `n_report` | WLAN-Diagnosebericht erstellen und öffnen |  |
| `n_reset` | Netzwerkstack komplett zurücksetzen (Winsock/IP) |  |

</details>

<details><summary><b>Komfort</b> (7)</summary>

| ID | Maßnahme | Standard |
|---|---|:-:|
| `k_explorer` | Explorer: Datei-Endungen zeigen, Start in "Dieser PC", Galerie ausblenden |  |
| `k_taskbar` | Taskleiste: Sekunden in der Uhr, "Task beenden" im Rechtsklick-Menü |  |
| `k_menu` | Klassisches Rechtsklick-Menü wie unter Windows 10 |  |
| `k_longpath` | Lange Dateipfade über 260 Zeichen erlauben |  |
| `k_keys` | Einrastfunktion und andere Tastatur-Hilfen (5x Umschalt) abschalten |  |
| `k_godmode` | God-Mode-Ordner (alle Einstellungen) auf dem Desktop anlegen |  |
| `k_restart` | Explorer neu starten, damit die Änderungen sichtbar werden |  |

</details>

<details><summary><b>Apps</b> (1)</summary>

| ID | Maßnahme | Standard |
|---|---|:-:|
| `x_apps` | Vorinstallierte Apps für alle Benutzer entfernen |  |

</details>

<details><summary><b>NVIDIA</b> (5)</summary>

| ID | Maßnahme | Standard |
|---|---|:-:|
| `nv_base` | Treiberprofil global: Low Latency an, Shader-Cache unbegrenzt, Ansel aus | ✓ |
| `nv_power` | Energieverwaltung der Grafikkarte (global) |  |
| `nv_dlss` | DLSS: neueste installierte DLSS-Version und Preset erzwingen (Super Resolution + Ray Reconstruction) |  |
| `nv_tex` | Texturfilterung - Qualität: Hohe Leistung |  |
| `nv_gui` | NVIDIA Profile Inspector öffnen (Einstellungen pro Spiel von Hand) |  |

</details>

<details><summary><b>Remote Desktop</b> (3)</summary>

| ID | Maßnahme | Standard |
|---|---|:-:|
| `r_host` | Dieser PC als RDP-Ziel: 60 FPS, Grafikkarte, H.264/AVC 444 mit Hardware-Kodierung, UDP, Umleitungen |  |
| `r_client` | Dieser PC als RDP-Client: UDP sicherstellen, optimierte .rdp-Datei auf dem Desktop |  |
| `r_check` | Prüfung: RDP-Einstellungen, Umleitungen und letzte Sitzungen (UDP/TCP, AVC 444, Hardware-Kodierung) | ✓ |

</details>

<details><summary><b>Komponenten</b> (3)</summary>

| ID | Maßnahme | Standard |
|---|---|:-:|
| `hw_check` | Prüfung: PCIe-Lanes/-Generation, MSI, geteilte IRQs, Resizable BAR, RAM-Takt (ändert nichts) | ✓ |
| `hw_msi` | Message Signaled Interrupts (MSI) für die Grafikkarte einschalten |  |
| `hw_timer` | Timer-Anfragen wieder global wirken lassen (GlobalTimerResolutionRequests) |  |

</details>

Ob eine Maßnahme zutrifft, entscheidet das Skript zur Laufzeit (z. B. SysMain nur mit SSD, keine öffentlichen DNS-Server auf Domänenrechnern, Energieeinstellungen auf Laptops nur mit „Laptop wie Desktop“).

## Herunterladen und starten

1. `PcOptimierung.exe` (oder die ZIP) unter [Releases](https://github.com/maggodaggo/pc-optimierung/releases/latest) herunterladen. Optional SHA-256 mit `SHA256SUMS.txt` vergleichen:
   `Get-FileHash .\PcOptimierung.exe -Algorithm SHA256`
2. Starten – Windows fragt nach Administratorrechten (erforderlich).
3. **SmartScreen:** Die EXE ist nicht signiert, daher kann „Der Computer wurde durch Windows geschützt“ erscheinen. **Weitere Informationen → Trotzdem ausführen** – nur, wenn du sie aus diesem Repository geladen hast.
4. Haftungsausschluss akzeptieren und dem Assistenten folgen. **Tipp:** zuerst einen **Probelauf** machen.

Voraussetzungen: Windows 10/11 (x64), Windows PowerShell 5.1 und .NET Framework 4.8 (beides in Windows enthalten), Administratorrechte.

### Wo liegen die Dateien?

| Pfad | Inhalt |
|---|---|
| `%ProgramData%\PcOptimierung\PC_Optimierung_Konsole.ps1` | Das eingebettete Skript (wird bei jedem Start geschrieben; Ordner nur für Administratoren/SYSTEM beschreibbar) |
| `%ProgramData%\PcOptimierung\Sicherungen\<yyyyMMdd_HHmmss>\` | Ein Ordner je Lauf: `log.txt`, `Rueckgaengig.cmd`, `.reg`-Sicherungen, Berichte, Offene Punkte |
| `%ProgramData%\PcOptimierung\Einstellungen\` | Gespeicherte Auswahl und Offene Punkte je Rechner |

Protokoll, Berichte und die Rückfragen im Konsolenfenster stammen aus dem Skript und sind **deutsch**; Oberfläche, Maßnahmentitel und -beschreibungen gibt es auf Deutsch und Englisch.

## Skript ohne Oberfläche nutzen

```powershell
# Textmenü (als Administrator)
powershell -NoProfile -ExecutionPolicy RemoteSigned -File .\PC_Optimierung_Konsole.ps1
# Probelauf
powershell -NoProfile -ExecutionPolicy RemoteSigned -File .\PC_Optimierung_Konsole.ps1 -DryRun
```

Wurde die Datei heruntergeladen, blockiert Windows sie ggf.: `Unblock-File .\PC_Optimierung_Konsole.ps1`. Das Textmenü bietet zusätzlich Treiber-/Firmware-Suche, Vergleichslauf, Offene Punkte, Skript signieren und die Prüfung der Ordnerrechte.

### Befehlszeile (von der Oberfläche genutzt)

| Parameter | Bedeutung |
|---|---|
| `-ListJson <Datei>` | Alle Maßnahmen (inkl. Grund, warum eine entfällt) und Systemdaten als JSON schreiben, dann beenden |
| `-Run "restore,c_temp,n_dns"` | Diese Maßnahmen ausführen (Reihenfolge = Tabelle im Skript, `repair` zuletzt) |
| `-ChoiceMap "n_dns=2;nv_power=1"` | Option je Maßnahme (1-basiert) |
| `-Unattended` | Rückfragen in den Maßnahmen sofort mit der sicheren Vorgabe (Nein) beantworten |
| `-DryRun` | Nichts ändern, nur protokollieren |
| `-ResultJson <Datei>` | Ergebnis (Zusammenfassung je Maßnahme, Offene Punkte, Sicherungsordner, Neustart nötig) als JSON |
| `-Analysis` / `-Undo <yyyyMMdd_HHmmss>` | Systemanalyse / Lauf zurücknehmen |
| `-LaptopAsDesktop`, `-SaveCats "A|B"`, `-NoSaveAnswers` | Laptop wie Desktop; Auswahl nur für diese Bereiche / gar nicht speichern |

## Datenschutz

Keine Telemetrie. Verbindungen gibt es nur bei den jeweiligen Maßnahmen (winget-Quellen, Schwachstellen-Datenbanken, Download von NVIDIA Profile Inspector, DNS-Anbieter nach Wahl) – siehe [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md). Protokolle und Berichte enthalten Rechnername, Benutzerpfade und die Softwareliste; sie bleiben auf deinem Rechner.

## Selbst bauen

Die EXE wird unter Linux mit Mono und MinGW gebaut (wie im GitHub-Workflow):

```bash
sudo apt-get install mono-complete binutils-mingw-w64-x86-64 gcc-mingw-w64-x86-64 python3
./build.sh                                   # -> out/PcOptimierung.exe
PCOPT_MOCK=1 PCOPT_SELFTEST=1 mono out/PcOptimierung.exe   # Selbsttest
PCOPT_MOCK=1 mono out/PcOptimierung.exe                    # Oberfläche mit simuliertem Skript (für Screenshots)
```

`build.sh` liest die Maßnahmentabelle aus dem Skript (`tools/extract_tweaks.py`, prüft, dass `repair` zuletzt steht) und bricht ab, wenn eine englische Übersetzung fehlt (`tools/ui_en.py`, `tools/tweaks_en.py`).

## Haftungsausschluss

Unentgeltlich unter der MIT-Lizenz bereitgestellt, **ohne Gewähr**. Die Haftung ist im gesetzlich zulässigen Umfang ausgeschlossen – Einzelheiten in [DISCLAIMER.md](DISCLAIMER.md). Keine Verbindung zu Microsoft, NVIDIA oder anderen genannten Herstellern.

## Lizenz

[MIT](LICENSE) © 2026 maggodaggo
