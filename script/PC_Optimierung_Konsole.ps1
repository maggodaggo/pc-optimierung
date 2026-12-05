#Requires -Version 5.1
<#
    PC_Optimierung_Konsole.ps1  -  Version 3.4  -  Windows 11 (24H2 / 25H2), läuft auch unter Windows 10
    Reines PowerShell-Skript mit Textmenü (ohne Fenster). Maßnahmen wie die Fenster-Version (Stand 3.1;
    Offene-Punkte-Bericht, Rückgängig-Menü und die erweiterte Analyse gibt es bisher nur hier).

    Aufbau (Abschnittsnummern stehen als Überschrift im Skript - mit Strg+F "#  4.7" usw. springen)
      1  Start / Rechte                          5  Sicherheit, Signatur, Virenscanner
      2  Hilfsfunktionen                         6  Systemanalyse (ändert nichts)
         2.1 Protokoll, Offene Punkte            7  Treiber- und Firmware-Suche (installiert nichts)
         2.2 Probelauf (Dry Run)                 8  Ablaufsteuerung (Vergleichslauf, Ausführung)
         2.3 Rückfragen, Prozesse, Registry,     9  Menü
             Gruppenrichtlinie, Dienste, Autostart  9.1 Gespeicherte Auswahl
      3  Systemerkennung                            9.2 Offene Punkte, Rückgängig, Sicherungen
      4  Maßnahmen (Tabelle steuert das Menü)       9.3 Hauptmenü
         4.1 Wartung        4.6 Dienste       4.11 Apps                 10 Start
         4.2 winget         4.7 Leistung      4.12 NVIDIA
         4.3 Inventar/Scan  4.8 Spiele/Grafik 4.13 Remote Desktop
         4.4 Aufräumen      4.9 Netzwerk      4.14 Komponenten
         4.5 Datenschutz    4.10 Komfort

    Grundsätze
      - Jede Registry-, Dienst- und Energieplan-Änderung wird VORHER gesichert und als
        Zeile in  Sicherungen\<Zeitstempel>\Rueckgaengig.cmd  geschrieben.
      - Defender/Virenschutz, Windows Update und die Windows-Suche werden nicht angefasst.
      - Läuft das Skript erhöht unter einem ANDEREN Konto (z. B. einem separaten Admin-Konto), gelten die
        Benutzereinstellungen trotzdem für den angemeldeten Benutzer (dessen Registry-Zweig).

    Sicherheit und Datenschutz (sachliche Beschreibung, keine Aussage zur Rechtskonformität; Menü I)
      - Keine Kennwörter oder Anmeldedaten gespeichert; optionaler NVD-API-Key DPAPI-verschlüsselt (nur Konto).
      - Verbindungen nur bei den jeweiligen Funktionen: winget-Quellen; NVD/NIST (Programmnamen + Versionen),
        FIRST (CVE-Nummern), GitHub, CISA; DigiCert (Zeitstempel). Keine Telemetrie.
      - Berichte/Protokolle enthalten Rechnername, Benutzerpfade, Softwareliste und Schwachstellen.
      - Schutzsenkende Optionen (HVCI aus, RDP-Zwischenablage/-Laufwerke) nur nach Rückfrage.
      - Skriptordner sollte nur für Administratoren änderbar sein (Prüfung beim Start); automatisches
        Neusignieren nur dann, sonst nach Bestätigung des SHA-256.
      - Ob der Einsatz Richtlinien/Vorgaben (DSGVO, NIS2 …) entspricht, beurteilt die verantwortliche IT.

    Im Menü: Maßnahmen der Standardauswahl laufen ohne Rückfrage, alles Optionale wird
    einzeln mit J/N abgefragt (Eingabe = Nein).

    Lizenz: MIT - Nutzung auf eigene Gefahr, ohne Gewähr (siehe LICENSE und DISCLAIMER.md im Projekt).

    Neu in 3.4.0
      - Systemreparatur (DISM /RestoreHealth + SFC /scannow) steht jetzt am Ende der Maßnahmentabelle und läuft damit
           in jedem Lauf (Vergleichslauf, GUI, mehrere Bereiche) immer ZULETZT - nach allen anderen Änderungen.
           DISM und SFC laufen getrennt mit Exitcode-Auswertung; SFC-Befunde ([SR]-Zeilen aus CBS.log) landen als
           sfc_details.txt im Sicherungsordner, Neustartbedarf wird erkannt.
      - Rueckgaengig.cmd wird als UTF-8 (chcp 65001) geschrieben - Pfade/Werte mit Umlauten werden korrekt zurückgesetzt
           (bisher ASCII: Umlaute wurden zu '?'). Ältere Sicherungen bleiben lesbar.
      - Rücknahmezeilen für Zeichenketten: Backslash am Ende (z. B. Ordnerpfade) und Anführungszeichen werden für reg.exe
           korrekt maskiert; REG_MULTI_SZ wird jetzt gesichert; negative QWORD-Werte als vorzeichenlose Zahl.
      - Dienste: Offlinedateien (CscService) bleiben auf Domänenrechnern unverändert.
      - Wiederherstellungspunkt: ein vorhandener Wert SystemRestorePointCreationFrequency wird danach wiederhergestellt (bisher gelöscht).
      - DNS mit DoH setzt zusätzlich die IPv6-Server des gewählten Anbieters (mit DoH-Vorlage).
      - Laptops werden standardmäßig wieder geschont ($script:LaptopWieDesktop = $false); Umschalten per -LaptopAsDesktop.
      - Stapel-/GUI-Schnittstelle (für PC-Optimierung.exe): -ListJson, -Run, -ChoiceMap, -ResultJson, -Unattended,
           -Analysis, -Undo, -SaveCats. Ohne diese Parameter bleibt das Textmenü unverändert.
      - -Unattended: Rückfragen innerhalb der Schritte werden ohne Warten mit der sicheren Vorgabe beantwortet
           (J/N = Nein); lange laufende Programme (cleanmgr, DISM) werden dabei nicht mehr abgebrochen.
      - Start mit -DryRun wirkt wieder (der Parameter wurde bisher von der gleichnamigen Zustandsvariable überschrieben).
      - Signaturblock entfernt (wird beim Signieren über Menü Z neu erzeugt); Datei als UTF-8 mit BOM gespeichert,
           damit Windows PowerShell 5.1 die Umlaute richtig liest.

    Neu in 3.3.2
      - Rückfragen mit Zeitlimit (J/N, R/D/N, winget-Modus) nehmen Eingabe wieder an, auch nachdem winget/DISM im
           selben Fenster lief: die Konsole bleibt danach u. U. im VT-Eingabemodus, Enter kam dann ohne Tastencode an
           und wurde ignoriert. Tasten werden jetzt über Read-ConsoleKey vereinheitlicht (auch Esc = abbrechen).

    Neu in 3.3.1
      - winget-Modul: Ist im Fenster noch eine alte Version von Microsoft.WinGet.Client geladen, wird das Modul nicht
           mehr versucht, NICHT mehr repariert (Registrierung/Repair-WinGetPackageManager halfen dort nie) und NICHT
           mehr 30 Tage als defekt gemerkt - diesmal Textausgabe, Hinweis: Skript in neuem Fenster starten.
           Ältere Modulversionen werden zum Entfernen angeboten (solange sie nicht geladen sind).
           Der Merker "Modul defekt" gilt nur noch für dieselbe Modul- und App-Installer-Version; alte Merker verfallen.
      - winget-Fehlercodes im Klartext, z. B. 0x8A15002B (kein anwendbares Update) mit Hinweis auf Neuinstallation
           bzw. winget pin add.

    Neu in 3.3
      - Offenes vom letzten Mal zuerst: Maßnahmen, die mit Fehler oder Warnung endeten, Handarbeit aus der
           Systemanalyse und ein ausstehender Neustart werden je Rechner in Einstellungen\Offen_<PC>.json gemerkt.
           Beim nächsten Start kommt vor dem Menü die Frage, ob diese Punkte zuerst erledigt werden sollen:
           [J] alle wiederholen  [A] auswählen  [E] als erledigt markieren  [S] später.
           Läuft eine gemerkte Maßnahme fehlerfrei durch, verschwindet sie automatisch; Handarbeit wird bei der
           nächsten Systemanalyse abgehakt, wenn sie nicht mehr auffällt; der Neustart nach einem echten Neustart.
           Prüf-Maßnahmen (Komponenten, RDP-Prüfung, Übersicht, Scan, Tausch) werden nur bei Fehlern gemerkt,
           ihre Warnungen sind Befunde. Im Probelauf wird nichts gemerkt. Jederzeit erneut über O -> [W].

    Neu in 3.2
      - O  Offene Punkte: sammelt während der Sitzung Fehler, Warnungen, übersprungene Maßnahmen (mit Grund),
           Handarbeit (z. B. BIOS/XMP aus der Analyse), Neustart-Bedarf, nicht ausgeführte Standardmaßnahmen und
           bewusst abgewählte Optionen; Anzeige im Menü und Export als Offene_Punkte_<PC>.txt im Sicherungsordner.
           Beim Beenden (0) wird der Bericht automatisch geschrieben.
      - U  Rückgängig: frühere Läufe auflisten, Rueckgaengig.cmd ansehen und ausführen; alte Sicherungsordner
           aufräumen (die letzten $script:SicherungenBehalten bleiben, der aktuelle Lauf nie)
      - S  Systemanalyse zusätzlich: Ereignisse der letzten 30 Tage (unerwartete Abschaltungen, Bluescreens,
           WHEA-Hardwarefehler, Datenträger-/NTFS-Fehler), SSD-Verschleiß und -Temperatur, Secure Boot, TPM,
           Akkuverschleiß bei Laptops, Größe des Sicherungsordners
      - Menü gegliedert (Analyse / Optimieren / Hardware / Werkzeuge), Abschnitte durchnummeriert

    Neu in 3.1
      - V  NVIDIA        : Treiberprofil über NVIDIA Profile Inspector (GitHub Orbmu2k/nvidiaProfileInspector,
                           feste Version mit SHA-256-Prüfung): Low Latency, Shader-Cache, Energieverwaltung, DLSS-Override
      - R  Remote Desktop: 60 FPS, Grafikkarte + H.264/AVC 444 mit Hardware-Kodierung, UDP, .rdp-Vorlage, Prüfung
      - H  Komponenten   : PCIe-Lanes/-Generation, MSI-Interrupts, geteilte IRQs, RAM-Takt, ReBAR
                           (Grundlage: GitHub valleyofdoom/PC-Tuning)
      - T  Autostart     : zusätzlich RunOnce, Policies\Run, Autostart-Ordner, Anmeldeaufgaben und rundll32 mit fehlender DLL
      - Start ohne '-ExecutionPolicy Bypass', Winget-Aufgabe ohne versteckte PowerShell (weniger Virenscanner-Alarm)
      - Z  Skript signieren (selbstsigniertes Zertifikat, Eintrag als vertrauenswürdig, .cer für GPO/ePO),
           Signaturprüfung beim Start, Anzeige im Menü, Hinweis vor dem ersten Schritt
      - X  Trellix-Protokolle nach Meldungen zu diesem Skript durchsuchen
      - Unterprozesse starten minimiert statt versteckt
      - Auswahl merken: J/N-Antworten und Auswahlnummern je Rechner in Einstellungen\Auswahl_<PC>.json;
           beim Start: wie bestätigt verwenden oder neu auswählen (Menü M zum Umschalten/Löschen)
      - Laufende Uhr bei cleanmgr/DISM (Esc = abbrechen, Rückfrage nach 15/30 Min.), Schritt x/y mit Startzeit und Dauer
      - cleanmgr ohne die langsame Windows-Update-Bereinigung (macht der WinSxS-Schritt)
      - winget: Updates einzeln; laufende Programme schließen und erneut versuchen (danach wieder starten),
                erst über die vorhandene Version installieren (--force), notfalls deinstallieren und die
                winget-Version installieren (immer mit Rückfrage); Deinstallation bei 0x8A150014 erneut mit
                Quelle, Namen und Produktcode
      - winget-Modul: ist Microsoft.WinGet.Client nicht nutzbar (z. B. 0x800706BA, COM-Server nicht erreichbar),
                einmal pro Lauf App-Installer neu registrieren, danach nach Rückfrage Repair-WinGetPackageManager;
                erst dann Textausgabe. Unter SYSTEM direkt Textausgabe (nur Hinweis)
      - 6  Winget: S  Schwachstellen-Scan (NVD, CVE.org/CISA Vulnrichment, FIRST EPSS, CISA KEV; Zwischenspeicher je Tag,
                optional NVD-API-Key) mit Behebung je Programm: Update, ältere Doppelinstallation entfernen, Tausch gegen
                winget-Paket oder Deinstallation; Bericht als TXT/CSV
           T  normal installierte Programme, die winget nicht zuordnet, gegen ein passendes winget-Paket tauschen
           T  nach jeder Deinstallation: verwaisten Deinstallationseintrag entfernen (automatisch, als .reg gesichert),
              versionsbezogene Registry-Schlüssel der alten Version nach Rückfrage entfernen
           V  Übersicht aller Programme: winget ja/nein, Installer-Typ, Bereich, Installationsdatum, Updates (CSV)
      - Rückfragen in den Schritten mit Zeitlimit ($script:AskTimeout, Standard 30 s, Restzeit in der Titelleiste),
           danach gilt Nein bzw. die Vorgabe - unbeaufsichtigte Läufe bleiben nicht hängen
      - I  Sicherheits- und Datenschutzhinweis (beim ersten Start je Version), Prüfung der Ordnerrechte mit Absicherung,
           Auto-Signatur nur bei geschütztem Ordner (sonst SHA-256 bestätigen), NVD-API-Key per DPAPI verschlüsselt,
           neue Signaturzertifikate mit nicht exportierbarem Schlüssel
      - 2  Aufräumen: verwaiste Registry-Einträge (Deinstallationseinträge nach Rückfrage, App-Pfade, SharedDLLs,
           Installer-Ordner) mit .reg-Sicherung - Standardauswahl, läuft damit auch bei A (ALLES)
      - Laptops können wie Desktops behandelt werden (Energieplan, Geräte-Stromsparen, Throttling, Prozessor):
        $script:LaptopWieDesktop = $true bzw. Start mit -LaptopAsDesktop (ab 3.4.0 standardmäßig aus)
      - Y  Vergleichslauf: alle Maßnahmen (inkl. winget-Updates, Schwachstellen-Scan S, Tausch T), jede Rückfrage mit
           Ja (Behebung R, winget A), wahlweise als Probelauf oder echt (Bestätigung ALLES); Zusammenfassung je
           Maßnahme mit Vergleich zur gespeicherten Auswahl, Datei Vergleich_alles_Ja_<PC>.txt
      - P  Probelauf (Dry Run): Menü P oder Start mit -DryRun - alle verändernden Befehle werden nur protokolliert
           (Registry, Dienste, Dateien, Programme, winget, msiexec, Netzwerk, Zertifikate); Liste in Probelauf_<PC>.txt
      - R  Remote Desktop: Umleitungen (Zwischenablage, Laufwerke, Drucker, Audio, Mikrofon, Kamera, PnP, COM/LPT)
                in der Prüfung; als Ziel gesperrte Umleitungen nach Rückfrage freigeben; .rdp-Datei mit
                Umleitungen (Laufwerke, Drucker, Mikrofon/Kamera, PnP abgefragt), Smartcard, Passkeys, Win-Tasten
      - Richtlinienwerte, die Windows gegen direktes Schreiben schützt (z. B. Dsh\AllowNewsAndInterests,
                "nicht autorisierter Vorgang"), werden über die lokale Gruppenrichtlinie (Registry.pol) gesetzt
#>
[CmdletBinding()]
param(
    [switch]$DryRun,
    # --- Stapel-/GUI-Schnittstelle (PC-Optimierung.exe); ohne diese Parameter startet das Textmenü ---
    [string]$ListJson,        # Maßnahmentabelle + Systemdaten als JSON schreiben und beenden
    [string]$Run,             # Maßnahmen-IDs, durch Komma getrennt (Reihenfolge = Tabelle, Systemreparatur zuletzt)
    [string]$ChoiceMap,       # Auswahl je Maßnahme mit Optionen: 'n_dns=2;nv_profile=1' (1-basiert)
    [string]$ResultJson,      # Ergebnis (Zusammenfassung, Offene Punkte, Sicherungsordner) als JSON
    [string]$Undo,            # Sicherungsordner (yyyyMMdd_HHmmss) zurücknehmen
    [switch]$Analysis,        # nur Systemanalyse (ändert nichts)
    [switch]$Unattended,      # Rückfragen in den Schritten ohne Warten mit der sicheren Vorgabe (Nein) beantworten
    [switch]$LaptopAsDesktop, # Laptops wie Desktops behandeln
    [switch]$NoSaveAnswers,   # Auswahl aus -Run nicht als gespeicherte Antworten übernehmen
    [string]$SaveCats         # nur Antworten dieser Bereiche speichern ('Aufräumen|Leistung'); leer = alle
)

$ErrorActionPreference = 'Continue'
$script:StartDryRun     = [bool]$DryRun
$script:StartUnattended = [bool]$Unattended
$script:Version   = '3.4.0'
$script:Root      = Split-Path -Parent $MyInvocation.MyCommand.Path
$script:Self      = $MyInvocation.MyCommand.Path
$script:OutDir    = $null
$script:NeedReboot = $false

# ======================================================================================
#  1  START / RECHTE
# ======================================================================================
$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    # Bewusst OHNE '-ExecutionPolicy Bypass': dieses Muster lösen Virenscanner (Trellix u. a.) gern aus.
    # Blockiert die Ausführungsrichtlinie, bleibt das Fenster offen (-NoExit), damit die Meldung lesbar ist.
    # Abhilfe dann: Skript signieren (Menü Z) oder einmalig  Unblock-File .\PC_Optimierung_Konsole.ps1
    $psArgs = @('-NoLogo', '-NoProfile', '-NoExit', '-File', ('"' + $MyInvocation.MyCommand.Path + '"'))
    foreach ($bp in $PSBoundParameters.GetEnumerator()) {
        if ($bp.Value -is [System.Management.Automation.SwitchParameter]) { if ($bp.Value.IsPresent) { $psArgs += ('-' + $bp.Key) } }
        else { $psArgs += ('-' + $bp.Key); $psArgs += ('"' + ([string]$bp.Value).Replace('"', '') + '"') }
    }
    try { Start-Process -FilePath (Get-Process -Id $PID).Path -ArgumentList $psArgs -Verb RunAs }
    catch { Write-Host 'Administratorrechte wurden nicht erteilt - Abbruch.' -ForegroundColor Red; Start-Sleep -Seconds 3 }
    exit
}

# ======================================================================================
#  2  HILFSFUNKTIONEN
# ======================================================================================
# --------------------------------------------------------- 2.1 Protokoll, Offene Punkte ---
function Write-Log {
    param([string]$Text = '', [ValidateSet('Info', 'Ok', 'Warn', 'Err', 'Head', 'Dry')][string]$Level = 'Info')
    $prefix = switch ($Level) { 'Ok' { '  [OK]   ' } 'Warn' { '  [WARN] ' } 'Err' { '  [FEHLER] ' } 'Dry' { '  [PROBE] ' } 'Head' { '' } default { '  ' } }
    $line = $prefix + $Text
    if ($Level -eq 'Head') { $line = "`r`n===== " + $Text + ' =====' }
    $color = switch ($Level) { 'Ok' { 'Green' } 'Warn' { 'Yellow' } 'Err' { 'Red' } 'Head' { 'Cyan' } 'Dry' { 'Magenta' } default { 'Gray' } }
    Write-Host $line -ForegroundColor $color
    if ($script:OutDir) { Add-Content -LiteralPath (Join-Path $script:OutDir 'log.txt') -Value $line -Encoding UTF8 }
    # Warnungen und Fehler landen zusätzlich in den Offenen Punkten (Menü O)
    if ($Level -eq 'Warn') { Add-Todo 'Warnung' $Text }
    elseif ($Level -eq 'Err') { Add-Todo 'Fehler' $Text }
}

# --- Offene Punkte -----------------------------------------------------------------------
# Sammelt während der Sitzung alles, was nicht (vollständig) umgesetzt wurde oder Handarbeit braucht.
# Arten: Fehler, Manuell (Handarbeit, z. B. BIOS), Warnung, Neustart, Übersprungen (entfällt auf diesem Gerät), Hinweis.
# Dazu im Bericht berechnet: Standardmaßnahmen, die in dieser Sitzung nicht liefen, und bewusst abgewählte Optionen.
$script:SessionStart = Get-Date
$script:Todo     = [System.Collections.Generic.List[object]]::new()
$script:TodoKeys = New-Object 'System.Collections.Generic.HashSet[string]'
$script:TodoCtx  = ''       # aktueller Bereich (Maßnahme bzw. Menüpunkt), unter dem Warnungen einsortiert werden
$script:TodoMute = $false   # während Zusammenfassungen/Berichten nichts sammeln
$script:DoneIds  = New-Object 'System.Collections.Generic.HashSet[string]'
$script:Declined = [ordered]@{}   # Id -> Maßnahme, die in Select-Section mit Nein beantwortet wurde

$script:TodoId    = ''      # Id der gerade laufenden Maßnahme
$script:RunIssues = $null   # Fehler/Warnungen der gerade laufenden Maßnahme (für "Offen vom letzten Mal")

function Add-Todo {
    param([string]$Art, [string]$Text, [string]$Bereich = $script:TodoCtx)
    if ($script:TodoMute -or -not $Text) { return }
    $t = ($Text -replace '\s+', ' ').Trim()
    if (-not $t) { return }
    if (-not $Bereich) { $Bereich = 'Allgemein' }
    # Mitschnitt je Maßnahme unabhängig von der Doppel-Prüfung: derselbe Fehler beim zweiten Versuch zählt wieder
    if ($null -ne $script:RunIssues -and ($Art -eq 'Fehler' -or $Art -eq 'Warnung')) { $script:RunIssues.Add([pscustomobject]@{ Art = $Art; Text = $t }) }
    if (-not $script:TodoKeys.Add($Art + '|' + $Bereich + '|' + $t)) { return }
    $script:Todo.Add([pscustomobject]@{ Zeit = Get-Date; Art = $Art; Bereich = $Bereich; Text = $t; Probe = [bool]$script:DryRun; Id = $script:TodoId })
}

# Ablaufspur nur ins Protokoll (mit Uhrzeit): Menüwahl, Start/Ende eines Laufs - damit sich nach einem Hänger oder
# geschlossenen Fenster nachvollziehen lässt, wo das Skript zuletzt war.
function Write-Trace {
    param([string]$Text)
    try { Add-Content -LiteralPath (Join-Path (Get-OutDir) 'log.txt') -Value ('  [' + (Get-Date -Format 'HH:mm:ss') + '] ' + $Text) -Encoding UTF8 } catch { }
}

function Get-OutDir {
    if (-not $script:OutDir) {
        $dir = Join-Path $script:Root ('Sicherungen\' + (Get-Date -Format 'yyyyMMdd_HHmmss'))
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
        $script:OutDir = $dir
        $undo = Join-Path $dir 'Rueckgaengig.cmd'
        # UTF-8 ohne BOM + chcp 65001, damit Pfade und Werte mit Umlauten unverändert zurückgeschrieben werden
        [IO.File]::WriteAllText($undo, ((@(
            '@echo off',
            'chcp 65001 >nul',
            'REM Macht die Aenderungen dieses Laufs rueckgaengig. Als Administrator ausfuehren, danach neu starten.',
            'REM Einzelne Zeilen koennen auch einzeln in einer Admin-Eingabeaufforderung ausgefuehrt werden.'
        ) -join "`r`n") + "`r`n"), (New-Object System.Text.UTF8Encoding($false)))
    }
    return $script:OutDir
}

# ======================================================================================
#  2.2  PROBELAUF (Dry Run): zeigt, was passieren würde, ohne etwas zu verändern
#  Umsetzung: Für die Dauer des Probelaufs ersetzen Stellvertreter-Funktionen alle verändernden Befehle
#  (Cmdlets, externe Programme, Dateischreiben außerhalb des Sicherungsordners). Lesende Aufrufe laufen echt.
# ======================================================================================
$script:DryRun = $false
$script:DryActions = New-Object System.Collections.Generic.List[string]
$script:DryNames = @()

function Add-DryAction {
    param([string]$Text)
    $script:DryActions.Add($Text)
    Write-Log $Text Dry
}

# Schreiben/Löschen erlaubt nur im Sicherungsordner dieses Laufs und im Zwischenspeicher des Scans.
function Test-DryAllowed {
    param([string]$Path)
    if (-not $Path) { return $false }
    try { $full = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path) } catch { $full = $Path }
    foreach ($r in @($script:OutDir, $script:VulnDir)) { if ($r -and $full.StartsWith($r, [StringComparison]::OrdinalIgnoreCase)) { return $true } }
    return $false
}

function Enable-DryRun {
    if ($script:DryRun) { return }
    $script:DryRun = $true
    $script:DryActions.Clear()
    $defs = @{}
    # --- Cmdlets, die etwas verändern: nur protokollieren (Argumente und Pipeline-Eingabe) ---
    $cmdlets = 'Stop-Service', 'Start-Service', 'Set-Service', 'Restart-Service', 'Stop-Process', 'Remove-AppxPackage', 'Remove-AppxProvisionedPackage',
        'Add-AppxPackage', 'Set-ItemProperty', 'New-ItemProperty', 'Remove-ItemProperty', 'Clear-RecycleBin', 'Checkpoint-Computer', 'Import-Certificate',
        'Set-AuthenticodeSignature', 'New-SelfSignedCertificate', 'Export-PfxCertificate', 'Enable-NetFirewallRule', 'Disable-NetFirewallRule', 'Set-NetFirewallRule',
        'Set-DnsClientServerAddress', 'Add-DnsClientDohServerAddress', 'Set-DnsClientDohServerAddress', 'Set-NetAdapterAdvancedProperty', 'Set-NetAdapterPowerManagement',
        'Set-NetOffloadGlobalSetting', 'Set-NetTCPSetting', 'Disable-PnpDevice', 'Enable-PnpDevice', 'Repair-WinGetPackageManager', 'Install-Module', 'Uninstall-Module',
        'Disable-ScheduledTask', 'Enable-ScheduledTask', 'Unregister-ScheduledTask', 'Register-ScheduledTask', 'Move-Item', 'Rename-Item', 'Set-Acl',
        'Disable-MMAgent', 'Enable-MMAgent', 'Set-MpPreference', 'Optimize-Volume', 'Set-Date', 'Restart-Computer', 'Stop-Computer'
    foreach ($c in $cmdlets) {
        $defs[$c] = [scriptblock]::Create(@"
`$pi = @(`$input)
`$d = (@(`$args | ForEach-Object { if (`$_ -is [array]) { (`$_ -join ',') } else { [string]`$_ } }) -join ' ')
if (`$pi.Count -gt 0) { `$d += ' <- ' + ((`$pi | Select-Object -First 5 | ForEach-Object { if (`$_.PackageFullName) { `$_.PackageFullName } elseif (`$_.Name) { [string]`$_.Name } else { [string]`$_ } }) -join ', ') + `$(if (`$pi.Count -gt 5) { ' (+' + (`$pi.Count - 5) + ')' } else { '' }) }
Add-DryAction ('würde ausführen: $c ' + `$d)
"@)
    }
    # --- Externe Programme: lesende Aufrufe echt, alles andere nur protokollieren ---
    $exe = [ordered]@{
        'powercfg' = '^[/-](l|list|q|query|getactivescheme|a|availablesleepstates|requests|devicequery|export)\b'
        'netsh' = '\bshow\b'; 'schtasks' = '/query\b'; 'sc' = '^(query|qc|queryex|qdescription|qfailure)\b'; 'reg' = '^(query|export)\b'
        'fsutil' = '(\bquery\b|^fsinfo\b)'; 'bcdedit' = '^(/enum\b|$)'; 'ipconfig' = '^(/all\b|$)'; 'certutil' = '^-(dump|verify|store)\b'
        'sfc' = '/verifyonly\b'; 'dism' = '/(get-|checkhealth|scanhealth|analyzecomponentstore)'; 'pnputil' = '/enum'; 'wevtutil' = '^(qe|gl|el)\b'
        'vssadmin' = '^list\b'; 'defrag' = '/a\b'; 'gpupdate' = '^$x^'; 'icacls' = '^$x^'; 'msiexec' = '^$x^'; 'cmd' = '^$x^'; 'cleanmgr' = '^$x^'; 'rundll32' = '^$x^'
    }
    foreach ($n in $exe.Keys) {
        $sb = [scriptblock]::Create(@"
`$a = (@(`$args | ForEach-Object { [string]`$_ }) -join ' ').Trim()
if (`$a -match '(?i)$($exe[$n])') {
    `$app = Get-Command -Name '$n.exe' -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (`$app) { & `$app.Source @args }
}
else { `$global:LASTEXITCODE = 0; Add-DryAction ('würde ausführen: $n ' + `$a) }
"@)
        $defs[$n] = $sb; $defs[$n + '.exe'] = $sb
    }
    # --- Start-Process: winget nur lesend echt, sonst Schein-Prozess mit Exitcode 0 ---
    $defs['Start-Process'] = {
        [CmdletBinding()] param([Alias('Path')][string]$FilePath, [object]$ArgumentList, [switch]$Wait, [switch]$PassThru, [switch]$NoNewWindow, [string]$WindowStyle, [string]$Verb, [string]$WorkingDirectory)
        $a = (@($ArgumentList | ForEach-Object { [string]$_ }) -join ' ').Trim()
        $leaf = [IO.Path]::GetFileNameWithoutExtension([string]$FilePath)
        if ($leaf -match '^(winget|AppInstallerCLI)$' -and $a -match '(?i)^(list|search|show|source|--info|--version)\b') {
            $p = @{} + $PSBoundParameters; return (Microsoft.PowerShell.Management\Start-Process @p)
        }
        Add-DryAction ('würde starten: ' + $FilePath + ' ' + $a)
        if ($PassThru) {
            $o = [pscustomobject]@{ ExitCode = 0; Id = 0; HasExited = $true; Handle = [IntPtr]::Zero; MainWindowHandle = [IntPtr]::Zero }
            $o | Add-Member -MemberType ScriptMethod -Name WaitForExit -Value { param($ms) $true } -Force
            $o | Add-Member -MemberType ScriptMethod -Name Kill -Value { } -Force
            $o | Add-Member -MemberType ScriptMethod -Name Refresh -Value { } -Force
            return $o
        }
    }
    # --- Dateien: Schreiben/Löschen nur im Sicherungsordner bzw. Scan-Zwischenspeicher ---
    $defs['Set-Content'] = {
        [CmdletBinding()] param([Alias('Path')][string]$LiteralPath, [Parameter(ValueFromPipeline = $true)][object[]]$Value, [object]$Encoding, [switch]$Force, [switch]$NoNewline)
        begin { $buf = [System.Collections.Generic.List[object]]::new() }
        process { foreach ($v in @($Value)) { $buf.Add($v) } }
        end {
            if (Test-DryAllowed $LiteralPath) { $p = @{ LiteralPath = $LiteralPath; Value = $buf.ToArray() }; if ($Encoding) { $p.Encoding = $Encoding }; if ($NoNewline) { $p.NoNewline = $true }; Microsoft.PowerShell.Management\Set-Content @p }
            else { Add-DryAction ('würde Datei schreiben: ' + $LiteralPath) }
        }
    }
    $defs['Add-Content'] = {
        [CmdletBinding()] param([Alias('Path')][string]$LiteralPath, [Parameter(ValueFromPipeline = $true)][object[]]$Value, [object]$Encoding)
        begin { $buf = [System.Collections.Generic.List[object]]::new() }
        process { foreach ($v in @($Value)) { $buf.Add($v) } }
        end {
            if (Test-DryAllowed $LiteralPath) { $p = @{ LiteralPath = $LiteralPath; Value = $buf.ToArray() }; if ($Encoding) { $p.Encoding = $Encoding }; Microsoft.PowerShell.Management\Add-Content @p }
            else { Add-DryAction ('würde Datei ergänzen: ' + $LiteralPath) }
        }
    }
    $defs['Remove-Item'] = {
        [CmdletBinding()] param([Parameter(ValueFromPipelineByPropertyName = $true)][Alias('Path', 'PSPath', 'FullName')][string[]]$LiteralPath, [switch]$Recurse, [switch]$Force)
        begin { $items = New-Object System.Collections.Generic.List[string] }
        process { foreach ($x in @($LiteralPath)) { if ($x) { $items.Add(($x -replace '^Microsoft\.PowerShell\.Core\\FileSystem::', '')) } } }
        end {
            $ok = @($items | Where-Object { Test-DryAllowed $_ }); $no = @($items | Where-Object { -not (Test-DryAllowed $_) })
            if ($ok.Count) { Microsoft.PowerShell.Management\Remove-Item -LiteralPath $ok -Recurse:$Recurse -Force:$Force -ErrorAction SilentlyContinue }
            if ($no.Count -eq 1) { Add-DryAction ('würde löschen: ' + $no[0]) }
            elseif ($no.Count -gt 1) {
                $bytes = 0; foreach ($f in $no) { try { $it = Get-Item -LiteralPath $f -Force -ErrorAction Stop; if ($it -is [IO.FileInfo]) { $bytes += $it.Length } else { $bytes += [long](Get-ChildItem -LiteralPath $f -Recurse -Force -File -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum } } catch { } }
                Add-DryAction ('würde löschen: ' + $no.Count + ' Elemente (' + [math]::Round($bytes / 1MB, 1) + ' MB) in ' + (Split-Path -Parent $no[0]))
            }
        }
    }
    $defs['Copy-Item'] = {
        [CmdletBinding()] param([Alias('Path')][string]$LiteralPath, [string]$Destination, [switch]$Force, [switch]$Recurse)
        if (Test-DryAllowed $Destination) { Microsoft.PowerShell.Management\Copy-Item -LiteralPath $LiteralPath -Destination $Destination -Force:$Force -Recurse:$Recurse }
        else { Add-DryAction ('würde kopieren: ' + $LiteralPath + ' -> ' + $Destination) }
    }
    $defs['Invoke-WebRequest'] = {
        [CmdletBinding()] param([string]$Uri, [string]$OutFile, [switch]$UseBasicParsing, [int]$TimeoutSec, [object]$Headers)
        if ($OutFile -and -not (Test-DryAllowed $OutFile)) { Add-DryAction ('würde herunterladen: ' + $Uri + ' -> ' + $OutFile); return }
        $p = @{} + $PSBoundParameters; Microsoft.PowerShell.Utility\Invoke-WebRequest @p
    }
    foreach ($k in $defs.Keys) { Set-Item -Path ('function:global:' + $k) -Value $defs[$k] }
    $script:DryNames = @($defs.Keys)
    Write-Log 'PROBELAUF AKTIV - es wird nichts verändert. Lesende Abfragen laufen echt; Protokoll und Berichte entstehen im Sicherungsordner.' Dry
}

function Disable-DryRun {
    if (-not $script:DryRun) { return }
    foreach ($k in $script:DryNames) { Microsoft.PowerShell.Management\Remove-Item -Path ('function:\' + $k) -Force -ErrorAction SilentlyContinue }
    $script:DryNames = @(); $script:DryRun = $false
    $script:TodoMute = $true
    try { Write-Log 'Probelauf beendet - Änderungen werden wieder ausgeführt.' Warn } finally { $script:TodoMute = $false }
}

# ------------------------------- 2.3 Rückfragen, Prozesse, Registry, Gruppenrichtlinie, Dienste ---

function Add-Undo {
    param([string]$Line)
    if ($script:DryRun) { return }
    $script:ChangeCount++
    [IO.File]::AppendAllText((Join-Path (Get-OutDir) 'Rueckgaengig.cmd'), ($Line + "`r`n"), (New-Object System.Text.UTF8Encoding($false)))
}

# Laptops wie Desktops behandeln: Energieplan "Ultimative Leistung", Geräte-Stromsparen aus, Power-Throttling aus und
# volle Prozessor-Einstellungen auch auf Laptops ($false = auf Laptops Akkulaufzeit und Wärme schonen).
# Ab 3.4.0 standardmäßig $false (sichere Vorgabe für alle Geräte); Start mit -LaptopAsDesktop schaltet es ein.
$script:LaptopWieDesktop = [bool]$LaptopAsDesktop

# Menü U räumt alte Sicherungsordner auf und behält die neuesten so viele (der aktuelle Lauf zählt nicht mit).
$script:SicherungenBehalten = 10
function Test-LaptopLimits { return ($script:Sys.IsLaptop -and -not $script:LaptopWieDesktop) }
function Write-LaptopNote { if ($script:Sys.IsLaptop) { Write-Log 'Laptop erkannt - wird trotzdem angewendet (kürzere Akkulaufzeit, mehr Wärme). Umschalten: $script:LaptopWieDesktop im Skriptkopf bzw. -LaptopAsDesktop.' } }

# Rückfragen innerhalb der Schritte warten höchstens so lange, dann gilt die Vorgabe (bei J/N immer Nein).
# 0 = ohne Zeitlimit. Sobald getippt wird, läuft keine Zeit mehr ab.
$script:AskTimeout = 30

# Liest eine Taste und vereinheitlicht sie: 'Enter', 'Back', 'Esc', ein einzelnes Zeichen oder '' (ignorieren).
# Nach winget/DISM im selben Fenster kann die Konsole im VT-Eingabemodus bleiben: Tasten kommen dann ohne
# Tastencode (Key = 0) nur als Zeichen an - Enter als CR, Rücktaste als DEL, Pfeil-/Funktionstasten als ESC-Folgen.
function Read-ConsoleKey {
    $k = [Console]::ReadKey($true)
    $c = [int]$k.KeyChar
    if ($k.Key -eq 'Enter' -or $c -eq 13) { return 'Enter' }
    if ($k.Key -eq 'Backspace' -or $c -eq 8 -or $c -eq 127) { return 'Back' }
    if ($k.Key -eq 'Escape' -or $c -eq 27) {
        # einzelnes Esc oder Beginn einer ESC-Folge? Folgen kommen am Stück und werden komplett verworfen
        Start-Sleep -Milliseconds 30
        if (-not [Console]::KeyAvailable) { return 'Esc' }
        $i = 0
        while ([Console]::KeyAvailable -and $i -lt 32) {
            $n = [int][Console]::ReadKey($true).KeyChar; $i++
            if ($i -gt 1 -and $n -ge 64 -and $n -le 126) { break }   # Schlusszeichen der Folge (nach '[' bzw. 'O')
        }
        return ''
    }
    if ($c -ge 32) { return [string]$k.KeyChar }
    return ''
}

# Eingabe mit Zeitlimit; Restzeit steht in der Titelleiste. Ohne interaktive Konsole: normales Read-Host.
function Read-HostTimed {
    param([string]$Prompt, [string]$Default = '', [int]$Seconds = $script:AskTimeout)
    if ($script:AutoYes) { $a = Get-AutoAnswer $Prompt $Default; Write-Host ($Prompt + ': ' + $a + '   (automatisch)') -ForegroundColor DarkGray; return $a }
    if ($script:Unattended) { Write-Log ($Prompt.Trim() + ': ' + $(if ($Default) { $Default } else { '(leer)' }) + '   (unbeaufsichtigt - Vorgabe)'); return $Default }
    $interactive = $true
    try { [void][Console]::KeyAvailable } catch { $interactive = $false }
    if ($Seconds -le 0 -or -not $interactive) { $r = [string](Read-Host $Prompt); if ($r.Trim()) { return $r } else { return $Default } }
    Write-Host ($Prompt + ' (' + $Seconds + ' s, dann ' + $(if ($Default) { $Default } else { 'Eingabe' }) + '): ') -NoNewline
    $title = $Host.UI.RawUI.WindowTitle
    $buf = ''; $typed = $false; $end = (Get-Date).AddSeconds($Seconds); $shown = -1
    try {
        while ($true) {
            if ([Console]::KeyAvailable) {
                $k = Read-ConsoleKey
                if ($k -eq 'Enter') { Write-Host ''; break }
                if ($k -eq 'Back') { if ($buf.Length -gt 0) { $buf = $buf.Substring(0, $buf.Length - 1); Write-Host "`b `b" -NoNewline }; continue }
                if ($k.Length -eq 1) { $buf += $k; $typed = $true; Write-Host $k -NoNewline }
                continue
            }
            if (-not $typed) {
                $left = [int][math]::Ceiling(($end - (Get-Date)).TotalSeconds)
                if ($left -le 0) { Write-Host ($(if ($Default) { $Default } else { '' }) + '   (Zeit abgelaufen)') -ForegroundColor DarkGray; return $Default }
                if ($left -ne $shown) { $shown = $left; try { $Host.UI.RawUI.WindowTitle = 'Antwort in ' + $left + ' s - sonst ' + $(if ($Default) { $Default } else { 'Vorgabe' }) } catch { } }
            }
            Start-Sleep -Milliseconds 150
        }
    }
    finally { try { $Host.UI.RawUI.WindowTitle = $title } catch { } }
    if ($buf.Trim()) { return $buf } else { return $Default }
}

function Confirm-Ask {
    param([string]$Text)
    Write-Host ''
    if ($script:AutoYes) { Write-Host ($Text + ' [J/N]: J   (automatisch)') -ForegroundColor DarkGray; return $true }
    if ($script:Unattended) { Write-Log ($Text.Trim() + ' [J/N]: N   (unbeaufsichtigt - sichere Vorgabe)'); return $false }
    return ((Read-HostTimed ($Text + ' [J/N]') 'N') -match '^[jJyY]')
}

# --- Prozesse -------------------------------------------------------------------------
function Format-Dauer {
    param([TimeSpan]$T)
    if ($T.TotalHours -ge 1) { return ('{0}:{1:00}:{2:00}' -f [int][math]::Floor($T.TotalHours), $T.Minutes, $T.Seconds) }
    return ('{0}:{1:00}' -f [int][math]::Floor($T.TotalMinutes), $T.Seconds)
}

# Beendet einen Prozess samt Unterprozessen (z. B. cleanmgr -> dismhost).
function Stop-ProcTree {
    param([int]$Id)
    foreach ($c in @(Get-CimInstance Win32_Process -Filter ('ParentProcessId=' + $Id) -ErrorAction SilentlyContinue)) { Stop-ProcTree ([int]$c.ProcessId) }
    Stop-Process -Id $Id -Force -ErrorAction SilentlyContinue
}

# Startet ein Programm minimiert und wartet auf das Ende (cleanmgr, DISM-Bereinigung).
# Zeigt dabei eine laufende Uhr und welche Unterprozesse arbeiten; Esc bricht nach Rückfrage ab.
# -TimeoutMin: nach so vielen Minuten wird gefragt, ob weiter gewartet werden soll.
function Invoke-Proc {
    param([string]$File, [string]$Arguments = '', [int]$TimeoutMin = 0)
    try {
        $sp = @{ FilePath = $File; PassThru = $true; WindowStyle = 'Minimized' }   # nicht 'Hidden' - versteckte Unterprozesse werten Virenscanner als verdächtig
        if ($Arguments) { $sp.ArgumentList = $Arguments }
        $p = Start-Process @sp
        $null = $p.Handle   # sonst liefert ExitCode nach dem Warten nichts
    }
    catch { Write-Log ($File + ': ' + $_.Exception.Message) Warn; return -1 }
    $name = [IO.Path]::GetFileNameWithoutExtension($File)
    $sw = [Diagnostics.Stopwatch]::StartNew()
    $limit = $TimeoutMin * 60
    $keys = $true
    try { [void][Console]::KeyAvailable } catch { $keys = $false }
    $kids = ''; $tick = 0
    while (-not $p.WaitForExit(1000)) {
        if (($tick++ % 5) -eq 0) {
            $k = @(Get-CimInstance Win32_Process -Filter ('ParentProcessId=' + $p.Id) -ErrorAction SilentlyContinue | ForEach-Object { $_.Name -replace '\.exe$', '' } | Select-Object -Unique)
            $kids = $(if ($k.Count -gt 0) { ' > ' + ($k -join ', ') } else { '' })
        }
        $line = '  läuft seit ' + (Format-Dauer $sw.Elapsed) + '  [' + $name + $kids + ']' + $(if ($keys) { '   Esc = abbrechen' } else { '' })
        Write-Host ("`r" + $line.PadRight(78)) -NoNewline -ForegroundColor DarkGray
        $stop = $false
        if ($keys) {
            try {
                while ([Console]::KeyAvailable) {
                    if ((Read-ConsoleKey) -eq 'Esc') { Write-Host ''; $stop = Confirm-Ask ('    ' + $name + ' abbrechen und mit dem nächsten Schritt weitermachen?') }
                }
            }
            catch { $keys = $false }
        }
        if (-not $stop -and $limit -gt 0 -and $sw.Elapsed.TotalSeconds -ge $limit) {
            Write-Host ''
            # unbeaufsichtigt nie abbrechen (sonst würde "Nein" cleanmgr/DISM mitten im Lauf beenden)
            if ($script:Unattended) { $limit += $TimeoutMin * 60; Write-Log ($name + ' läuft schon ' + (Format-Dauer $sw.Elapsed) + ' - es wird weiter gewartet (unbeaufsichtigt).') }
            elseif (Confirm-Ask ('    ' + $name + ' läuft schon ' + (Format-Dauer $sw.Elapsed) + '. Weiter warten? (N = beenden und weitermachen)')) { $limit += $TimeoutMin * 60 }
            else { $stop = $true }
        }
        if ($stop) {
            Stop-ProcTree $p.Id
            Write-Log ($name + ' nach ' + (Format-Dauer $sw.Elapsed) + ' abgebrochen') Warn
            return -2
        }
    }
    Write-Host ("`r" + ('  ' + $name + ' fertig nach ' + (Format-Dauer $sw.Elapsed)).PadRight(78)) -ForegroundColor DarkGray
    return $p.ExitCode
}

# Führt eine Befehlskette mit sichtbarer Ausgabe direkt in dieser Konsole aus (DISM, SFC, winget).
function Invoke-Cmd {
    param([string]$Title, [string]$Command)
    Write-Log ($Title + ' ...')
    & cmd.exe /c $Command
}

# --- Registry -------------------------------------------------------------------------
# Akzeptiert HKLM\..., HKCU\... oder ausgeschriebene HKEY_...-Pfade.
# HKCU wird auf den Zweig des angemeldeten Benutzers umgebogen (siehe Abschnitt 3).
function Resolve-RegKey {
    param([string]$Key)
    if ($Key -match '^HKCU\\(.*)$') { return ($script:User.Hive + '\' + $matches[1]) }
    if ($Key -match '^HKEY_CURRENT_USER\\(.*)$') { return ($script:User.Hive + '\' + $matches[1]) }
    if ($Key -match '^HKLM\\(.*)$') { return ('HKEY_LOCAL_MACHINE\' + $matches[1]) }
    return $Key
}

function Get-RegRaw {
    param([string]$Key, [string]$Name)
    $ps = 'Registry::' + (Resolve-RegKey $Key)
    if (-not (Test-Path -LiteralPath $ps)) { return $null }
    $k = Get-Item -LiteralPath $ps -ErrorAction SilentlyContinue
    if (-not $k) { return $null }
    if ($k.GetValueNames() -notcontains $Name) { return $null }
    return [pscustomobject]@{
        Value = $k.GetValue($Name, $null, 'DoNotExpandEnvironmentNames')
        Kind  = [string]$k.GetValueKind($Name)
    }
}

function Get-RegValue {
    param([string]$Key, [string]$Name)
    $r = Get-RegRaw $Key $Name
    if ($r) { return $r.Value }
    return $null
}

# Maskiert einen Wert für ein Argument in Anführungszeichen in einer .cmd-Zeile (reg.exe):
# % -> %% (Batch), Anführungszeichen -> \" und davor stehende Backslashes verdoppelt, Backslashes am Ende verdoppelt
# (sonst wird aus "C:\Pfad\" ein maskiertes Anführungszeichen und die Zeile bricht).
function ConvertTo-RegArg {
    param([string]$Text)
    $v = [regex]::Replace($Text, '(\\*)"', { param($m) $m.Groups[1].Value + $m.Groups[1].Value + '\"' })
    $v = [regex]::Replace($v, '(\\+)$', { param($m) $m.Groups[1].Value + $m.Groups[1].Value })
    return $v.Replace('%', '%%')
}

function ConvertTo-UndoLine {
    param([string]$FullKey, [string]$Name, $Old)
    $kq = '"' + (ConvertTo-RegArg $FullKey) + '"'
    $nq = '/v "' + (ConvertTo-RegArg $Name) + '"'
    if (-not $Old) { return ('reg delete ' + $kq + ' ' + $nq + ' /f') }
    switch ($Old.Kind) {
        'DWord' { $u = [BitConverter]::ToUInt32([BitConverter]::GetBytes([int]$Old.Value), 0); return ('reg add ' + $kq + ' ' + $nq + ' /t REG_DWORD /d ' + $u + ' /f') }
        'QWord' { $u = [BitConverter]::ToUInt64([BitConverter]::GetBytes([long]$Old.Value), 0); return ('reg add ' + $kq + ' ' + $nq + ' /t REG_QWORD /d ' + $u + ' /f') }
        'Binary' { $h = -join ($Old.Value | ForEach-Object { $_.ToString('X2') }); return ('reg add ' + $kq + ' ' + $nq + ' /t REG_BINARY /d ' + $h + ' /f') }
        'MultiString' {
            # reg.exe trennt die Einträge mit \0 (Standard-Trennzeichen)
            $v = (@($Old.Value) | ForEach-Object { ConvertTo-RegArg ([string]$_) }) -join '\0'
            return ('reg add ' + $kq + ' ' + $nq + ' /t REG_MULTI_SZ /d "' + $v + '" /f')
        }
        default {
            $t = 'REG_SZ'; if ($Old.Kind -eq 'ExpandString') { $t = 'REG_EXPAND_SZ' }
            return ('reg add ' + $kq + ' ' + $nq + ' /t ' + $t + ' /d "' + (ConvertTo-RegArg ([string]$Old.Value)) + '" /f')
        }
    }
}

# Setzt einen Wert, merkt sich den alten Zustand in Rueckgaengig.cmd, schreibt nur bei Änderung.
function Set-Reg {
    param(
        [string]$Key, [string]$Name, $Value,
        [ValidateSet('DWord', 'String', 'QWord', 'Binary', 'ExpandString')][string]$Type = 'DWord'
    )
    $full = Resolve-RegKey $Key
    try {
        if ($Type -eq 'DWord') { $Value = [int]$Value }
        if ($Type -eq 'QWord') { $Value = [long]$Value }
        if ($Type -eq 'Binary') { $Value = [byte[]]$Value }
        $old = Get-RegRaw $full $Name
        if ($old -and $old.Kind -eq $Type) {
            if ($Type -eq 'Binary') { if ((-join $old.Value) -eq (-join $Value)) { return } }
            elseif ([string]$old.Value -eq [string]$Value) { return }
        }
        if ($script:DryRun) { Add-DryAction ('würde Registry setzen: ' + $full + '\' + $Name + ' = ' + $(if ($Type -eq 'Binary') { '(binär)' } else { [string]$Value }) + ' [' + $Type + ']' + $(if ($old) { '  (bisher ' + [string]$old.Value + ')' } else { '  (neu)' })); return }
        Add-Undo (ConvertTo-UndoLine $full $Name $old)
        [Microsoft.Win32.Registry]::SetValue($full, $Name, $Value, [Microsoft.Win32.RegistryValueKind]::$Type)
    }
    catch {
        $ex = $_.Exception; while ($ex.InnerException) { $ex = $ex.InnerException }
        $denied = ($ex -is [UnauthorizedAccessException]) -or ($ex -is [Security.SecurityException])
        if ($denied -and $full -like 'HKEY_LOCAL_MACHINE\SOFTWARE\Policies\*' -and ($Type -eq 'DWord' -or $Type -eq 'String')) {
            # Von Windows geschützter Richtlinienwert (z. B. UCPD) -> über die lokale Gruppenrichtlinie setzen
            Write-Log ($Name + ': direktes Schreiben gesperrt - setze den Wert über die lokale Gruppenrichtlinie ...')
            try {
                Set-LocalPolicy $full $Name $Value $Type
                if ([string](Get-RegValue $full $Name) -eq [string]$Value) { Write-Log ($Name + ' über lokale Gruppenrichtlinie gesetzt') Ok }
                else { Write-Log ($Name + ' in der lokalen Gruppenrichtlinie eingetragen - wirkt nach dem nächsten Richtlinienabgleich bzw. Neustart') Warn }
            }
            catch { Write-Log ('nicht gesetzt: ' + $Name + ' in ' + $full + ' (auch über lokale Gruppenrichtlinie nicht: ' + $_.Exception.Message + ')') Warn }
        }
        else { Write-Log ('nicht gesetzt: ' + $Name + ' in ' + $full + ' (' + $ex.Message + ')') Warn }
    }
}

# --- Lokale Gruppenrichtlinie (Registry.pol) ---------------------------------------------------------
# Manche Richtlinienwerte schützt Windows gegen direktes Schreiben (z. B. Dsh\AllowNewsAndInterests über den
# Treiber UCPD - "nicht autorisierter Vorgang" trotz Adminrechten). Über die lokale Gruppenrichtlinie schreibt
# der Gruppenrichtliniendienst den Wert selbst; das ist der vorgesehene Weg und wird nicht blockiert.
$script:GpRoot = Join-Path $env:SystemRoot 'System32\GroupPolicy'
$script:GpRegCse = '[{35378EAC-683F-11D2-A89A-00C04FA372D7}{0F6B957D-509E-11D1-A7CC-0000F87571E3}]'

function Read-RegPol {
    param([string]$Path)
    $list = [System.Collections.Generic.List[object]]::new()
    if (-not (Test-Path -LiteralPath $Path)) { return $list }
    $b = [IO.File]::ReadAllBytes($Path)
    if ($b.Length -lt 8 -or [Text.Encoding]::ASCII.GetString($b, 0, 4) -ne 'PReg') { throw ('Registry.pol hat ein unbekanntes Format: ' + $Path) }
    $i = 8
    while ($i + 1 -lt $b.Length) {
        if ($b[$i] -ne 0x5B) { throw 'Registry.pol beschädigt (erwartet [)' }
        $i += 2
        $s = $i; while (-not ($b[$i] -eq 0 -and $b[$i + 1] -eq 0)) { $i += 2 }; $key = [Text.Encoding]::Unicode.GetString($b, $s, $i - $s); $i += 4   # \0 und ;
        $s = $i; while (-not ($b[$i] -eq 0 -and $b[$i + 1] -eq 0)) { $i += 2 }; $name = [Text.Encoding]::Unicode.GetString($b, $s, $i - $s); $i += 4
        $type = [BitConverter]::ToUInt32($b, $i); $i += 6
        $size = [BitConverter]::ToUInt32($b, $i); $i += 6
        $data = New-Object byte[] $size; if ($size -gt 0) { [Array]::Copy($b, $i, $data, 0, $size) }; $i += $size
        if ($b[$i] -ne 0x5D) { throw 'Registry.pol beschädigt (erwartet ])' }
        $i += 2
        $list.Add([pscustomobject]@{ Key = $key; Name = $name; Type = $type; Data = $data })
    }
    return $list
}

function Write-RegPol {
    param([string]$Path, $Entries)
    $ms = New-Object IO.MemoryStream
    $w = { param([byte[]]$x) $ms.Write($x, 0, $x.Length) }
    $u = { param([string]$t) [Text.Encoding]::Unicode.GetBytes($t) }
    & $w ([Text.Encoding]::ASCII.GetBytes('PReg')); & $w ([BitConverter]::GetBytes([uint32]1))
    foreach ($e in $Entries) {
        & $w (& $u '['); & $w (& $u ($e.Key + [char]0 + ';')); & $w (& $u ($e.Name + [char]0 + ';'))
        & $w ([BitConverter]::GetBytes([uint32]$e.Type)); & $w (& $u ';')
        & $w ([BitConverter]::GetBytes([uint32]$e.Data.Length)); & $w (& $u ';')
        & $w ([byte[]]$e.Data); & $w (& $u ']')
    }
    $dir = Split-Path -Parent $Path
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    [IO.File]::WriteAllBytes($Path, $ms.ToArray())
}

# gpt.ini: Maschinen-Version erhöhen (untere 16 Bit) und die Registry-Erweiterung eintragen, sonst wendet
# der Gruppenrichtliniendienst die geänderte Registry.pol nicht an.
function Update-GptIni {
    param([string]$Root)
    $ini = Join-Path $Root 'gpt.ini'
    $lines = @(); if (Test-Path -LiteralPath $ini) { $lines = @(Get-Content -LiteralPath $ini -Encoding $(if ($PSVersionTable.PSVersion.Major -ge 7) { 'Ansi' } else { 'Default' })) }
    if (-not ($lines | Where-Object { $_ -match '^\s*\[General\]' })) { $lines = @('[General]') + $lines }
    $ver = 0; $ext = ''
    foreach ($l in $lines) {
        if ($l -match '^\s*Version\s*=\s*(\d+)') { $ver = [uint32]$Matches[1] }
        if ($l -match '^\s*gPCMachineExtensionNames\s*=\s*(.*)$') { $ext = $Matches[1].Trim() }
    }
    $machine = ($ver -band 0xFFFF) + 1; if ($machine -gt 0xFFFF) { $machine = 1 }
    $ver = ($ver -band 0xFFFF0000) -bor $machine
    $groups = @([regex]::Matches($ext, '\[[^\]]+\]') | ForEach-Object { $_.Value })
    if ($groups -notcontains $script:GpRegCse) { $groups += $script:GpRegCse }
    $ext = (@($groups | Sort-Object -Unique) -join '')
    $out = @(); $seenV = $false; $seenE = $false
    foreach ($l in $lines) {
        if ($l -match '^\s*Version\s*=') { $out += ('Version=' + $ver); $seenV = $true }
        elseif ($l -match '^\s*gPCMachineExtensionNames\s*=') { $out += ('gPCMachineExtensionNames=' + $ext); $seenE = $true }
        else { $out += $l }
    }
    $gi = [array]::IndexOf(@($out | ForEach-Object { $_.Trim() }), '[General]')
    $add = @(); if (-not $seenE) { $add += ('gPCMachineExtensionNames=' + $ext) }; if (-not $seenV) { $add += ('Version=' + $ver) }
    if ($add.Count -gt 0) { $out = @($out[0..$gi]) + $add + @($(if ($gi + 1 -lt $out.Count) { $out[($gi + 1)..($out.Count - 1)] })) }
    Set-Content -LiteralPath $ini -Value $out -Encoding $(if ($PSVersionTable.PSVersion.Major -ge 7) { 'Ansi' } else { 'Default' })
}

# Setzt einen Computer-Richtlinienwert (HKLM\SOFTWARE\Policies\...) über die lokale Gruppenrichtlinie.
function Set-LocalPolicy {
    param([string]$Key, [string]$Name, $Value, [string]$Type = 'DWord', [switch]$NoApply)
    if ($script:DryRun) { Add-DryAction ('würde lokale Gruppenrichtlinie setzen: ' + $Key + '\' + $Name + ' = ' + [string]$Value); return }
    $sub = ($Key -replace '^(HKLM|HKEY_LOCAL_MACHINE)\\', '')
    switch ($Type) {
        'DWord'  { $t = 4; $data = [BitConverter]::GetBytes([int]$Value) }
        'String' { $t = 1; $data = [Text.Encoding]::Unicode.GetBytes([string]$Value + [char]0) }
        default  { throw ('Typ ' + $Type + ' wird für die lokale Richtlinie nicht unterstützt') }
    }
    $pol = Join-Path $script:GpRoot 'Machine\Registry.pol'
    $entries = @(Read-RegPol $pol | Where-Object { -not ($_.Key -eq $sub -and $_.Name -eq $Name) })
    $entries += [pscustomobject]@{ Key = $sub; Name = $Name; Type = $t; Data = $data }
    if (Test-Path -LiteralPath $pol) { Copy-Item -LiteralPath $pol -Destination (Join-Path (Get-OutDir) 'Registry.pol.vorher') -Force -ErrorAction SilentlyContinue }
    Write-RegPol $pol $entries
    Update-GptIni $script:GpRoot
    Add-Undo ('REM Lokale Richtlinie ' + $sub + '\' + $Name + ': gpedit.msc > Computerkonfiguration > Administrative Vorlagen - Einstellung auf "Nicht konfiguriert" (oder Registry.pol.vorher zurückkopieren), dann gpupdate /target:computer /force')
    if (-not $NoApply) { & gpupdate.exe /target:computer *> $null }
}

# Mehrere Werte auf einmal: jede Zeile  Schlüssel, Name, Wert [, Typ]
function Set-RegRows {
    param([object[]]$Rows)
    foreach ($r in $Rows) {
        $type = 'DWord'; if ($r.Count -ge 4) { $type = $r[3] }
        Set-Reg $r[0] $r[1] $r[2] $type
    }
}

# --- Dienste, Aufgaben, Energie ---------------------------------------------------------
function Set-Svc {
    param([string]$Name, [ValidateSet('disabled', 'demand', 'auto')][string]$Target)
    $key = 'HKLM:\SYSTEM\CurrentControlSet\Services\' + $Name
    if (-not (Test-Path -LiteralPath $key)) { return }
    $p = Get-ItemProperty -LiteralPath $key -ErrorAction SilentlyContinue
    $orig = switch ([int]$p.Start) { 0 { 'boot' } 1 { 'system' } 2 { 'auto' } 3 { 'demand' } 4 { 'disabled' } default { 'demand' } }
    if ($orig -eq 'auto' -and $p.DelayedAutostart -eq 1) { $orig = 'delayed-auto' }
    if ($orig -eq $Target) { return }
    & sc.exe config $Name start= $Target *> $null
    if ($LASTEXITCODE -ne 0) { Write-Log ($Name + ' konnte nicht geändert werden (geschützt)') Warn; return }
    Add-Undo ('sc config "' + $Name + '" start= ' + $orig)
    Write-Log ($Name + ': ' + $orig + ' -> ' + $Target) Ok
    if ($Target -eq 'disabled') { & sc.exe stop $Name *> $null }
}

function Disable-Task {
    param([string]$Path)
    & schtasks.exe /Query /TN $Path *> $null
    if ($LASTEXITCODE -ne 0) { return }
    & schtasks.exe /Change /TN $Path /Disable *> $null
    if ($LASTEXITCODE -eq 0) { Add-Undo ('schtasks /Change /TN "' + $Path + '" /Enable') }
}

function Get-ActivePlan {
    $o = (& powercfg.exe /getactivescheme | Out-String)
    $guid = $null; $name = ''
    if ($o -match '([0-9a-fA-F]{8}-([0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12})') { $guid = $matches[1] }
    if ($o -match '\((.+)\)') { $name = $matches[1] }
    return [pscustomobject]@{ Guid = $guid; Name = $name }
}

# Sichert den aktiven Energieplan einmal pro Lauf.
function Backup-PowerPlan {
    if ($script:PlanSaved) { return }
    $script:PlanSaved = $true
    $plan = Get-ActivePlan
    if (-not $plan.Guid) { return }
    $file = Join-Path (Get-OutDir) 'Energieplan_vorher.pow'
    & powercfg.exe /export $file $plan.Guid *> $null
    Add-Undo ('REM Energieplan: vorheriger Plan "' + $plan.Name + '" - Export liegt in Energieplan_vorher.pow (powercfg /import)')
    Add-Undo ('powercfg /setactive ' + $plan.Guid)
}

function Set-Power {
    param([string]$Sub, [string]$Setting, [int]$Value, [switch]$AcOnly)
    Backup-PowerPlan
    & powercfg.exe /setacvalueindex SCHEME_CURRENT $Sub $Setting $Value *> $null
    if (-not $AcOnly) { & powercfg.exe /setdcvalueindex SCHEME_CURRENT $Sub $Setting $Value *> $null }
}

function Remove-Tree {
    param([string]$Path)
    if (-not $Path -or -not (Test-Path -LiteralPath $Path)) { return }
    Get-ChildItem -LiteralPath $Path -Force -ErrorAction SilentlyContinue |
        Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
}

function Get-FreeGB {
    try { return [math]::Round((Get-PSDrive -Name ($env:SystemDrive.TrimEnd(':'))).Free / 1GB, 2) } catch { return 0 }
}

function Open-Url {
    param([string]$Url)
    # explorer.exe reicht die Adresse an die nicht erhöhte Shell weiter -> Browser läuft ohne Adminrechte
    if (-not $script:User.Other) { Start-Process -FilePath 'explorer.exe' -ArgumentList ('"' + $Url + '"') }
}

# --- Autostart-Einträge -----------------------------------------------------------------
# Test-Path, das bei Anführungszeichen o. ä. im Text (Autostart-Befehle mit Parametern) nicht stolpert
function Test-PathSafe {
    param([string]$Path)
    if (-not $Path -or $Path.IndexOfAny([IO.Path]::GetInvalidPathChars()) -ge 0 -or $Path -match '["<>|*?]') { return $false }
    return [bool](Test-Path -LiteralPath $Path -ErrorAction SilentlyContinue)
}

function Get-ExePath {
    param([string]$Cmd)
    $c = [Environment]::ExpandEnvironmentVariables($Cmd.Trim())
    if ($c -match '^"([^"]+)"') { return $matches[1] }
    if (Test-PathSafe $c) { return $c }
    if ($c -match '^(.+?\.(exe|bat|cmd|com|scr|lnk))(\s|$)') { return $matches[1] }
    return ($c -split '\s+')[0]
}

function Get-AutoEntries {
    $list = @()
    $keys = @(
        'HKCU\Software\Microsoft\Windows\CurrentVersion\Run',
        'HKCU\Software\Microsoft\Windows\CurrentVersion\RunOnce',
        'HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer\Run',
        'HKLM\Software\Microsoft\Windows\CurrentVersion\Run',
        'HKLM\Software\Microsoft\Windows\CurrentVersion\RunOnce',
        'HKLM\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer\Run',
        'HKLM\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Run',
        'HKLM\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\RunOnce'
    )
    foreach ($k in $keys) {
        $full = Resolve-RegKey $k
        $item = Get-Item -LiteralPath ('Registry::' + $full) -ErrorAction SilentlyContinue
        if (-not $item) { continue }
        foreach ($n in $item.GetValueNames()) {
            if (-not $n) { continue }
            $v = [string]$item.GetValue($n, '', 'DoNotExpandEnvironmentNames')
            if (-not $v.Trim()) { continue }
            $list += [pscustomobject]@{ Kind = 'Reg'; Source = $k; Key = $full; Name = $n; Command = $v; Exe = (Get-ExePath $v) }
        }
    }
    $full = Resolve-RegKey 'HKCU\Software\Microsoft\Windows NT\CurrentVersion\Windows'
    $wk = Get-Item -LiteralPath ('Registry::' + $full) -ErrorAction SilentlyContinue
    if ($wk) {
        foreach ($n in 'Load', 'Run') {
            $v = [string]$wk.GetValue($n, '', 'DoNotExpandEnvironmentNames')
            if ($v.Trim()) { $list += [pscustomobject]@{ Kind = 'Reg'; Source = 'HKCU\...\Windows NT\CurrentVersion\Windows'; Key = $full; Name = $n; Command = $v; Exe = (Get-ExePath $v) } }
        }
    }
    # Verknüpfungen in den Autostart-Ordnern (angemeldeter Benutzer + alle Benutzer)
    $folders = @()
    if ($script:User.AppData) { $folders += (Join-Path $script:User.AppData 'Microsoft\Windows\Start Menu\Programs\Startup') }
    $folders += (Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs\StartUp')
    $sh = $null
    try { $sh = New-Object -ComObject WScript.Shell } catch { }
    foreach ($f in $folders) {
        if (-not (Test-Path -LiteralPath $f)) { continue }
        foreach ($lnk in @(Get-ChildItem -LiteralPath $f -Filter '*.lnk' -File -ErrorAction SilentlyContinue)) {
            $target = ''
            if ($sh) { try { $target = [string]$sh.CreateShortcut($lnk.FullName).TargetPath } catch { } }
            $list += [pscustomobject]@{ Kind = 'Lnk'; Source = $f; Key = $lnk.FullName; Name = $lnk.Name; Command = $target; Exe = $target }
        }
    }
    # Geplante Aufgaben, die bei Anmeldung oder Systemstart laufen (ohne Windows-eigene Aufgaben)
    try {
        foreach ($t in @(Get-ScheduledTask -ErrorAction Stop | Where-Object { $_.State -ne 'Disabled' -and $_.TaskPath -notlike '\Microsoft\*' })) {
            $atStart = $false
            foreach ($tr in @($t.Triggers)) { if ($tr -and $tr.CimClass.CimClassName -match 'Logon|Boot') { $atStart = $true } }
            if (-not $atStart) { continue }
            foreach ($a in @($t.Actions)) {
                if (-not $a.Execute) { continue }
                $cmd = ([string]$a.Execute).Trim('"') + ' ' + [string]$a.Arguments
                $list += [pscustomobject]@{ Kind = 'Task'; Source = 'Aufgabenplanung'; Key = ($t.TaskPath + $t.TaskName); Name = ($t.TaskPath + $t.TaskName); Command = $cmd.Trim(); Exe = (Get-ExePath $cmd) }
            }
        }
    }
    catch { }
    return $list
}

# Liefert die fehlende Datei eines Autostart-Eintrags oder $null.
# Erkennt auch  rundll32.exe <fehlende.dll>,Einsprung  - die häufigste Ursache leerer Fehlermeldungen beim Start.
function Get-DeadTarget {
    param($Entry)
    $p = $Entry.Exe
    if (-not $p) { return $null }
    $p = [Environment]::ExpandEnvironmentVariables($p)
    if ((Split-Path -Leaf $p) -match '^rundll32(\.exe)?$') {
        $c = [Environment]::ExpandEnvironmentVariables([string]$Entry.Command)
        if ($c -match 'rundll32(?:\.exe)?"?\s+"?([^",]+\.(dll|cpl|ocx))') {
            $dll = $matches[1].Trim()
            if ($dll -notmatch '[\\/]') { $dll = Join-Path ($env:SystemRoot + '\System32') $dll }
            if (-not (Test-PathSafe $dll)) { return $dll }
        }
        return $null
    }
    if ($p -notmatch '[\\/]') { return $null }
    if ($p -match '\\WindowsApps\\') { return $null }
    if (-not (Test-PathSafe $p)) { return $p }
    return $null
}

function Test-DeadEntry {
    param($Entry)
    return [bool](Get-DeadTarget $Entry)
}

# ======================================================================================
#  3  SYSTEMERKENNUNG
# ======================================================================================
function Initialize-User {
    $cur = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
    $u = @{
        Sid = $cur; Hive = 'HKEY_CURRENT_USER'; Other = $false
        Name = ($env:USERDOMAIN + '\' + $env:USERNAME)
        Profile = $env:USERPROFILE; AppData = $env:APPDATA; LocalAppData = $env:LOCALAPPDATA
        Desktop = [Environment]::GetFolderPath('Desktop')
    }
    try {
        $session = (Get-Process -Id $PID).SessionId
        $ex = Get-CimInstance Win32_Process -Filter "Name='explorer.exe'" -ErrorAction Stop |
            Where-Object { $_.SessionId -eq $session } | Select-Object -First 1
        if ($ex) {
            $sid = (Invoke-CimMethod -InputObject $ex -MethodName GetOwnerSid).Sid
            $hive = 'HKEY_USERS\' + $sid
            if ($sid -and $sid -ne $cur -and (Test-Path -LiteralPath ('Registry::' + $hive))) {
                $ve = Get-ItemProperty -LiteralPath ('Registry::' + $hive + '\Volatile Environment') -ErrorAction Stop
                $u.Sid = $sid; $u.Hive = $hive; $u.Other = $true
                $u.Name = ($ve.USERDOMAIN + '\' + $ve.USERNAME)
                $u.Profile = $ve.USERPROFILE; $u.AppData = $ve.APPDATA; $u.LocalAppData = $ve.LOCALAPPDATA
                $u.Desktop = Join-Path $ve.USERPROFILE 'Desktop'
                $sf = Get-ItemProperty -LiteralPath ('Registry::' + $hive + '\Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders') -ErrorAction SilentlyContinue
                if ($sf -and $sf.Desktop) { $u.Desktop = ([string]$sf.Desktop) -ireplace '%USERPROFILE%', $ve.USERPROFILE.Replace('$', '$$') }
            }
        }
    }
    catch { }
    $script:User = $u
}

function Initialize-Sys {
    $cs   = Get-CimInstance Win32_ComputerSystem -ErrorAction SilentlyContinue
    $cpu  = Get-CimInstance Win32_Processor -ErrorAction SilentlyContinue | Select-Object -First 1
    $gpus = @(Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue)
    $enc  = Get-CimInstance Win32_SystemEnclosure -ErrorAction SilentlyContinue | Select-Object -First 1
    $cv   = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction SilentlyContinue

    $mobile = @(8, 9, 10, 11, 12, 14, 18, 21, 30, 31, 32)
    $isLaptop = $false
    if ($enc -and $enc.ChassisTypes) { foreach ($c in $enc.ChassisTypes) { if ($mobile -contains [int]$c) { $isLaptop = $true } } }

    $media = '?'
    try {
        $nr = (Get-Partition -DriveLetter ($env:SystemDrive.TrimEnd(':')) -ErrorAction Stop).DiskNumber
        $media = [string](Get-PhysicalDisk -ErrorAction Stop | Where-Object { $_.DeviceId -eq [string]$nr } | Select-Object -First 1).MediaType
    }
    catch { }

    $script:Sys = @{
        Model    = (([string]$cs.Manufacturer + ' ' + [string]$cs.Model).Trim())
        Cpu      = ([string]$cpu.Name).Trim() -replace '\s+', ' '
        RamGB    = [math]::Round($cs.TotalPhysicalMemory / 1GB)
        Gpu      = (($gpus | ForEach-Object { $_.Name }) -join ' + ')
        IsLaptop = $isLaptop
        IsDomain = [bool]$cs.PartOfDomain
        SysMedia = $media
        Build    = [int]$cv.CurrentBuild
        OsText   = ([string]$cv.ProductName -replace 'Windows 10', $(if ([int]$cv.CurrentBuild -ge 22000) { 'Windows 11' } else { 'Windows 10' })) + ' ' + [string]$cv.DisplayVersion + ' (Build ' + [string]$cv.CurrentBuild + '.' + [string]$cv.UBR + ')'
        # Ryzen 9 X3D mit zwei CCDs brauchen Core-Parking, damit Spiele auf den Cache-Kernen landen
        IsDualCcdX3D = ([string]$cpu.Name -match 'Ryzen 9 \d9[05]0X3D')
        HasNvidia = [bool]($gpus | Where-Object { $_.Name -match 'NVIDIA' })
        HasWinget = [bool](Get-Command winget.exe -ErrorAction SilentlyContinue)
        EditionId = [string]$cv.EditionID
    }
}

# ======================================================================================
#  4  MASSNAHMEN
#     Eine Tabelle steuert das Menü.
#     On = in der Standardauswahl enthalten.  SkipIf liefert einen Grund-Text, wenn die
#     Maßnahme auf diesem Gerät nicht sinnvoll ist.
# ======================================================================================
$script:Tweaks = [System.Collections.Generic.List[object]]::new()
function Add-Tweak {
    param(
        [string]$Id, [string]$Cat, [string]$Title, [string]$Hint = '', [bool]$On = $false,
        [scriptblock]$Do, [scriptblock]$SkipIf = $null, [string[]]$Choices = $null
    )
    $script:Tweaks.Add([pscustomobject]@{
            Id = $Id; Cat = $Cat; Title = $Title; Hint = $Hint; On = $On; Do = $Do; SkipIf = $SkipIf
            Choices = $Choices; Choice = $null
        })
}

$CatBackup  = 'Wartung'
$CatClean   = 'Aufräumen'
$CatPrivacy = 'Datenschutz'
$CatSvc     = 'Dienste'
$CatPerf    = 'Leistung'
$CatGame    = 'Spiele / Grafik'
$CatNet     = 'Netzwerk'
$CatComfort = 'Komfort'
$CatApps    = 'Apps'

$ADV = 'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'

# ---------------------------------------------------------------------- 4.1 WARTUNG ---
Add-Tweak -Id 'restore' -Cat $CatBackup -On $true -Title 'Wiederherstellungspunkt + Registry-Sicherung' `
    -Hint 'Läuft immer zuerst. Zusätzlich wird jede einzelne Änderung in Rueckgaengig.cmd protokolliert.' -Do {
    $out = Get-OutDir
    $freq = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SystemRestore'
    $freqOld = (Get-ItemProperty -Path $freq -Name SystemRestorePointCreationFrequency -ErrorAction SilentlyContinue).SystemRestorePointCreationFrequency
    try {
        New-ItemProperty -Path $freq -Name SystemRestorePointCreationFrequency -Value 0 -PropertyType DWord -Force | Out-Null
        Enable-ComputerRestore -Drive ($env:SystemDrive + '\') -ErrorAction SilentlyContinue
        Checkpoint-Computer -Description 'Vor PC-Optimierung' -RestorePointType MODIFY_SETTINGS -ErrorAction Stop -WarningAction SilentlyContinue
        Write-Log 'Wiederherstellungspunkt erstellt' Ok
    }
    catch { Write-Log ('Wiederherstellungspunkt nicht erstellt (Computerschutz aktiv?): ' + $_.Exception.Message) Warn }
    finally {
        if ($null -ne $freqOld) { New-ItemProperty -Path $freq -Name SystemRestorePointCreationFrequency -Value $freqOld -PropertyType DWord -Force | Out-Null }
        else { Remove-ItemProperty -Path $freq -Name SystemRestorePointCreationFrequency -ErrorAction SilentlyContinue }
    }
    $exports = @{
        'HKLM_Policies'        = 'HKLM\SOFTWARE\Policies'
        'HKCU_Policies'        = 'HKCU\Software\Policies'
        'HKCU_ContentDelivery' = 'HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'
        'HKCU_ExplorerAdvanced' = $ADV
        'HKCU_Desktop'         = 'HKCU\Control Panel\Desktop'
        'HKLM_GraphicsDrivers' = 'HKLM\SYSTEM\CurrentControlSet\Control\GraphicsDrivers'
        'HKLM_Tcpip_Parameters' = 'HKLM\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters'
    }
    foreach ($n in $exports.Keys) { & reg.exe export (Resolve-RegKey $exports[$n]) (Join-Path $out ($n + '.reg')) /y *> $null }
    Write-Log ('Registry-Sicherungen in ' + $out) Ok
}

# ------------------------------------------------------------------------ 4.2 WINGET ---
# --- winget: Updates einzeln, laufende Programme schließen, notfalls neu installieren ---
# Fehlercodes aus winget-cli (src/AppInstallerSharedLib/Public/AppInstallerErrors.h)
$script:WgInUse  = @('0x8A150101', '0x8A150103', '0x8A150111')   # Paket / Datei / von Anwendung in Benutzung
$script:WgReboot = @('0x8A150109', '0x8A15010A')                 # erfolgreich, Neustart nötig
$script:WgSkip   = @('0x8A15004F', '0x8A150050', '0x8A150068', '0x8A150061', '0x8A15010D')   # nicht neuer, Version unbekannt, angeheftet, schon installiert
$script:WgNoFix  = @('0x8A15003A', '0x8A15010F', '0x8A15001B', '0x8A15001C', '0x8A150105', '0x8A15010C', '0x8A150077')   # Richtlinie, Platte voll, abgebrochen

function Get-WingetHex { param([int]$Code) return ('0x{0:X8}' -f $Code) }

# Häufige winget-Fehlercodes im Klartext (für Protokoll und Offene Punkte)
function Get-WingetCodeText {
    param([string]$Hex)
    switch ($Hex) {
        '0x8A15002B' { return 'kein anwendbares Update: Installer-Art, Architektur oder Installationsbereich (Benutzer/Rechner) der installierten Version passt nicht zum winget-Paket' }
        '0x8A150014' { return 'Paket nicht gefunden' }
        '0x8A150011' { return 'Hashwert des Installers passt nicht (Hersteller hat die Datei getauscht) - später erneut versuchen' }
        '0x8A150101' { return 'Paket wird gerade verwendet' }
        '0x8A150103' { return 'Datei wird gerade verwendet' }
        '0x8A150111' { return 'von einer laufenden Anwendung verwendet' }
        '0x8A150107' { return 'Installer meldet: andere Installation läuft gerade' }
        '0x8A15010B' { return 'Installer meldet: Programm ist bereits installiert' }
        '0x8A15010C' { return 'Installer meldet: kein Speicherplatz' }
        '0x8A150105' { return 'Installer wurde abgebrochen' }
        '0x8A15003A' { return 'durch Richtlinie gesperrt' }
        '0xFFFFFFFF' { return 'winget.exe nicht gefunden' }
    }
    return ''
}

function Invoke-Winget {
    param([string[]]$WgArgs)
    if (-not $script:DryRun -and @($WgArgs)[0] -match '^(install|upgrade|uninstall)$') { $script:ChangeCount++ }
    $exe = [string](Get-Command winget.exe -ErrorAction SilentlyContinue).Source
    if (-not $exe) { return -1 }
    $p = Start-Process -FilePath $exe -ArgumentList $WgArgs -NoNewWindow -Wait -PassThru
    return [int]$p.ExitCode
}

# Liste der verfügbaren Updates: über das Modul Microsoft.WinGet.Client, falls installiert, sonst aus der Textausgabe.
# Das Modul spricht winget über einen COM-Server an (WindowsPackageManagerServer.exe aus dem App-Installer).
# Zustand je Lauf: $null = noch nicht geprüft, $true = nutzbar, $false = Textausgabe verwenden.
# Repariert wird höchstens einmal pro Lauf.
$script:WgModuleOk    = $null
$script:WgKnownBroken = $null
$script:WgRepairTried = $false

# Lädt die HÖCHSTE installierte Version des Moduls (sonst nimmt PowerShell u. U. eine alte, z. B. 1.10 neben 1.29)
# und warnt, wenn das Modul älter ist als winget selbst - dann passt die COM-Schnittstelle nicht (0x800706BA).
$script:WgNoRepairWhy = ''     # gesetzt, wenn eine Reparatur sinnlos wäre (altes Modul geladen / Modul älter als winget)
$script:WgOldAsked    = $false
function Import-WgModule {
    $all = @(Get-Module -ListAvailable -Name Microsoft.WinGet.Client -ErrorAction SilentlyContinue | Sort-Object Version -Descending)
    if ($all.Count -eq 0) { throw 'Modul Microsoft.WinGet.Client nicht installiert' }
    $top = $all[0]
    $loaded = Get-Module -Name Microsoft.WinGet.Client
    if ($loaded -and $loaded.Version -lt $top.Version) {
        # Ein Binärmodul lässt sich im laufenden Fenster nicht entladen. Das alte Modul passt nicht zum aktuellen
        # winget (COM-Fehler 0x800706BA) - also gar nicht erst versuchen, NICHT reparieren und NICHT als defekt merken.
        $script:WgNoRepairWhy = 'in diesem Fenster ist noch das alte Modul ' + $loaded.Version + ' geladen (installiert ist ' + $top.Version + ')'
        Write-Log ('winget-Modul: ' + $script:WgNoRepairWhy + ' - diesmal Textausgabe. Abhilfe: Skript in einem NEUEN PowerShell-Fenster starten.') Warn
        throw ('WGOLD: ' + $script:WgNoRepairWhy)
    }
    # Ältere Versionen neben der neuesten: PowerShell lädt sonst u. U. die alte (z. B. per Autoload aus dem
    # Benutzer-Modulordner, der in PSModulePath vor dem AllUsers-Ordner steht). Löschen geht nur, solange sie nicht geladen ist.
    if ($all.Count -gt 1 -and -not $script:WgOldAsked) {
        $script:WgOldAsked = $true
        $old = @($all | Select-Object -Skip 1)
        Write-Log ('Ältere Versionen von Microsoft.WinGet.Client vorhanden: ' + (($old | ForEach-Object { [string]$_.Version + ' (' + $_.ModuleBase + ')' }) -join ', '))
        if (Confirm-Ask ('    Ältere Modulversion(en) ' + (($old | ForEach-Object { [string]$_.Version }) -join ', ') + ' entfernen? Neueste ' + $top.Version + ' bleibt.')) {
            foreach ($m in $old) {
                $done = $false
                try { Uninstall-Module -Name Microsoft.WinGet.Client -RequiredVersion $m.Version -Force -ErrorAction Stop; $done = $true } catch { }
                if (-not $done -and (Test-Path -LiteralPath $m.ModuleBase)) {
                    try { Remove-Item -LiteralPath $m.ModuleBase -Recurse -Force -ErrorAction Stop; $done = $true }
                    catch { Write-Log ('Version ' + $m.Version + ' nicht entfernbar (' + $_.Exception.Message + ') - Ordner von Hand löschen: ' + $m.ModuleBase) Warn }
                }
                if ($done -and -not $script:DryRun) { Write-Log ('Modulversion ' + $m.Version + ' entfernt') Ok }
            }
        }
    }
    if (-not $loaded) { Import-Module -Name $top.Path -ErrorAction Stop }
    if ($script:WgVerChecked) { return }
    $script:WgVerChecked = $true
    $ai = Get-AppxPackage -Name Microsoft.DesktopAppInstaller -ErrorAction SilentlyContinue | Sort-Object Version -Descending | Select-Object -First 1
    if ($ai) {
        $av = [version]$ai.Version
        if ($top.Version.Major -lt $av.Major -or ($top.Version.Major -eq $av.Major -and $top.Version.Minor -lt $av.Minor)) {
            $script:WgNoRepairWhy = 'Modul ' + $top.Version + ' ist älter als winget ' + $av + ' - Update: Install-Module Microsoft.WinGet.Client -Scope AllUsers -Force -AllowClobber, danach Skript in neuem Fenster starten'
            Write-Log ('Modul Microsoft.WinGet.Client ' + $top.Version + ' ist älter als winget ' + $av + ' - Update: Install-Module Microsoft.WinGet.Client -Scope AllUsers -Force -AllowClobber (danach Skript neu starten)') Warn
        }
    }
}

# Aktuelle Versionen von Modul und App-Installer (für den Merker "Modul defekt")
function Get-WgVersionStamp {
    $m = @(Get-Module -ListAvailable -Name Microsoft.WinGet.Client -ErrorAction SilentlyContinue | Sort-Object Version -Descending | Select-Object -First 1)
    $a = Get-AppxPackage -Name Microsoft.DesktopAppInstaller -ErrorAction SilentlyContinue | Sort-Object Version -Descending | Select-Object -First 1
    return ('Modul ' + $(if ($m) { [string]$m[0].Version } else { '-' }) + ' / App-Installer ' + $(if ($a) { [string]$a.Version } else { '-' }))
}

function Test-RunningAsSystem {
    try { return [Security.Principal.WindowsIdentity]::GetCurrent().IsSystem } catch { return $false }
}

# Übersetzt die COM-Fehlernummer aus der Meldung des Moduls in Klartext.
function Get-WgErrorText {
    param($Err)
    $msg = [string]$Err.Exception.Message
    if ($msg -like 'WGOLD: *') { return $msg.Substring(7) }
    $hex = ''
    if ($msg -match '(-21\d{8})') { $hex = '0x{0:X8}' -f [int]$Matches[1] }
    elseif ($msg -match '(0x8[0-9A-Fa-f]{7})') { $hex = $Matches[1].ToUpper() -replace '^0X', '0x' }
    switch ($hex) {
        '0x800706BA' { return 'COM-Server von winget nicht erreichbar (0x800706BA, RPC-Server nicht verfügbar)' }
        '0x80040154' { return 'COM-Klasse von winget nicht registriert (0x80040154)' }
        '0x80070005' { return 'Zugriff auf den COM-Server von winget verweigert (0x80070005)' }
        '0x80080005' { return 'COM-Server von winget startet nicht (0x80080005)' }
    }
    return $msg
}

function Get-WgModuleUpgrades {
    $list = @()
    foreach ($p in @(Get-WinGetPackage -ErrorAction Stop | Where-Object { $_.IsUpdateAvailable -and $_.Source })) {
        $list += [pscustomobject]@{ Name = [string]$p.Name; Id = [string]$p.Id; Version = [string]$p.InstalledVersion; Available = [string](@($p.AvailableVersions)[0]); Source = [string]$p.Source }
    }
    return $list
}

# Kurzer Test, ob der COM-Weg funktioniert.
function Test-WgModuleCall {
    try { $null = @(Get-WinGetPackage -Id 'Microsoft.AppInstaller' -ErrorAction Stop); return $true } catch { return $false }
}

# Prozesse des App-Installers beenden (COM-Server, winget, App-Installer-Fenster). Sonst scheitern Registrierung und
# Reparatur mit 0x80073D02 ("Ressourcen werden verwendet") - z. B. direkt nach  winget source update.
function Stop-AppInstallerProcesses {
    $own = Get-OwnProcessIds
    $p = @(Get-Process -Name 'WindowsPackageManagerServer', 'winget', 'AppInstallerCLI', 'AppInstaller' -ErrorAction SilentlyContinue | Where-Object { $own -notcontains $_.Id })
    if ($p.Count -eq 0) { return }
    foreach ($x in $p) { try { Stop-Process -Id $x.Id -Force -ErrorAction Stop } catch { } }
    Start-Sleep -Seconds 2
    Write-Log ('App-Installer-Prozesse beendet: ' + (($p | ForEach-Object { $_.ProcessName } | Select-Object -Unique) -join ', '))
}

function Register-AppInstaller {
    Stop-AppInstallerProcesses
    try { Add-AppxPackage -RegisterByFamilyName -MainPackage 'Microsoft.DesktopAppInstaller_8wekyb3d8bbwe' -ForceApplicationShutdown -ErrorAction Stop }
    catch [System.Management.Automation.ParameterBindingException] { Add-AppxPackage -RegisterByFamilyName -MainPackage 'Microsoft.DesktopAppInstaller_8wekyb3d8bbwe' -ErrorAction Stop }
}

# Reparaturversuch: 1) App-Installer für dieses Konto registrieren (ohne Rückfrage, ändert nichts an Programmen)
#                   2) Repair-WinGetPackageManager (lädt/aktualisiert den App-Installer - nur nach Rückfrage)
# Merker je Rechner: Reparatur hat nicht geholfen -> 30 Tage lang direkt die Textausgabe, ohne Fehlversuch und Rückfrage.
$script:WgBrokenFile = Join-Path $script:Root ('Einstellungen\winget_modul_' + $env:COMPUTERNAME + '.txt')
function Test-WgKnownBroken {
    if ($null -ne $script:WgKnownBroken) { return $script:WgKnownBroken }
    $script:WgKnownBroken = $false
    if (Test-Path -LiteralPath $script:WgBrokenFile) {
        $age = (Get-Date) - (Get-Item -LiteralPath $script:WgBrokenFile).LastWriteTime
        # Merker gilt nur für dieselben Versionen von Modul und App-Installer (alte Merker ohne Versionsangabe verfallen)
        $stamp = @(Get-Content -LiteralPath $script:WgBrokenFile -ErrorAction SilentlyContinue | Where-Object { $_ -like 'Versionen: *' }) | Select-Object -First 1
        if ($age.TotalDays -lt 30 -and $stamp -ne ('Versionen: ' + (Get-WgVersionStamp))) {
            Write-Log ('winget-Modul war als nicht nutzbar gemerkt, inzwischen andere Version (' + (Get-WgVersionStamp) + ') - neuer Versuch.')
            Remove-Item -LiteralPath $script:WgBrokenFile -Force -ErrorAction SilentlyContinue
            return $script:WgKnownBroken
        }
        if ($age.TotalDays -lt 30) {
            $script:WgKnownBroken = $true; $script:WgModuleOk = $false
            Write-Log ('winget-Modul ist auf diesem PC nicht nutzbar (festgestellt am ' + (Get-Item -LiteralPath $script:WgBrokenFile).LastWriteTime.ToString('dd.MM.yyyy') + ') - verwende die Textausgabe. Neuer Reparaturversuch: Datei löschen ' + $script:WgBrokenFile)
        }
    }
    return $script:WgKnownBroken
}
function Set-WgKnownBroken {
    param([string]$Why)
    try {
        New-Item -ItemType Directory -Path (Split-Path -Parent $script:WgBrokenFile) -Force | Out-Null
        Set-Content -LiteralPath $script:WgBrokenFile -Value @((Get-Date -Format 'dd.MM.yyyy HH:mm'), ('Konto: ' + $env:USERDOMAIN + '\' + $env:USERNAME), ('Grund: ' + $Why), ('Versionen: ' + (Get-WgVersionStamp))) -Encoding UTF8
        Write-Log 'Gemerkt: die nächsten 30 Tage ohne Reparaturversuch direkt über die Textausgabe (funktional gleichwertig) - neuer Versuch automatisch, sobald Modul oder App-Installer eine andere Version haben.'
    }
    catch { }
}

function Repair-WgModule {
    param([string]$Why)
    if ($script:WgNoRepairWhy) {
        # Ursache ist die Modulversion - Registrierung/Reparatur des App-Installers hilft nicht, Merker wäre falsch
        if (-not $script:WgRepairTried) { Write-Log ('Keine Reparatur des App-Installers: ' + $script:WgNoRepairWhy + '.') }
        $script:WgRepairTried = $true
        return $false
    }
    if ($script:WgRepairTried) { return $false }
    $script:WgRepairTried = $true
    if (Test-RunningAsSystem) {
        Write-Log ('Modul Microsoft.WinGet.Client unter SYSTEM nicht nutzbar (' + $Why + ') - dort wird die Textausgabe verwendet.')
        return $false
    }
    Write-Log ('Modul Microsoft.WinGet.Client nicht nutzbar: ' + $Why) Warn
    if ($script:User.Other) {
        Write-Log ('Wahrscheinliche Ursache: läuft erhöht als ' + $env:USERDOMAIN + '\' + $env:USERNAME + ' - der App-Installer ist für dieses Konto oft nicht (aktuell) registriert.')
    }
    Write-Log 'Reparatur 1/2: App-Installer für dieses Konto registrieren ...'
    try {
        try { Register-AppInstaller }
        catch {
            if ([string]$_.Exception.Message -notmatch '80073D02') { throw }
            Write-Log 'App-Installer noch in Verwendung (0x80073D02) - zweiter Versuch in 5 s ...'
            Start-Sleep -Seconds 5; Register-AppInstaller
        }
        if (Test-WgModuleCall) { Write-Log 'Modul Microsoft.WinGet.Client nach Registrierung nutzbar' Ok; Remove-Item -LiteralPath $script:WgBrokenFile -Force -ErrorAction SilentlyContinue; return $true }
        Write-Log 'Registrierung ausgeführt, COM-Server antwortet weiterhin nicht.'
    }
    catch { Write-Log ('Registrierung nicht möglich: ' + (([string]$_.Exception.Message -split "`r?`n")[0])) }
    if (-not (Get-Command Repair-WinGetPackageManager -ErrorAction SilentlyContinue)) {
        Write-Log 'Repair-WinGetPackageManager fehlt (Modul zu alt). Abhilfe: Install-Module Microsoft.WinGet.Client -Scope AllUsers -Force' Warn
        Set-WgKnownBroken $Why
        return $false
    }
    if (-not (Confirm-Ask '    Reparatur 2/2: winget/App-Installer mit Repair-WinGetPackageManager auf den neuesten Stand bringen (Download, 1-3 Minuten)?')) { Set-WgKnownBroken ($Why + ' (Reparatur 2/2 abgelehnt)'); return $false }
    try {
        Stop-AppInstallerProcesses
        Repair-WinGetPackageManager -Latest -Force -ErrorAction Stop | Out-Null
        if (Test-WgModuleCall) { Write-Log 'Modul Microsoft.WinGet.Client nach Reparatur nutzbar' Ok; Remove-Item -LiteralPath $script:WgBrokenFile -Force -ErrorAction SilentlyContinue; return $true }
        Write-Log 'Reparatur ausgeführt, COM-Server antwortet weiterhin nicht (Virenschutz-Protokoll prüfen, z. B. Menü X).' Warn
    }
    catch { Write-Log ('Repair-WinGetPackageManager fehlgeschlagen: ' + (Get-WgErrorText $_)) Warn }
    Set-WgKnownBroken $Why
    return $false
}

function Get-WingetUpgrades {
    $list = @()
    [void](Test-WgKnownBroken)
    if ($script:WgModuleOk -ne $false -and (Get-Module -ListAvailable -Name Microsoft.WinGet.Client -ErrorAction SilentlyContinue)) {
        $why = ''
        try {
            Import-WgModule
            $r = @(Get-WgModuleUpgrades); $script:WgModuleOk = $true; return $r
        }
        catch { $why = Get-WgErrorText $_ }
        if ((Get-Module -Name Microsoft.WinGet.Client) -and (Repair-WgModule $why)) {
            try { $r = @(Get-WgModuleUpgrades); $script:WgModuleOk = $true; return $r }
            catch { $why = Get-WgErrorText $_ }
        }
        $script:WgModuleOk = $false
        Write-Log ('Modul Microsoft.WinGet.Client nicht nutzbar - lese die Textausgabe (' + $why + ')')
    }
    $enc = [Console]::OutputEncoding
    try {
        [Console]::OutputEncoding = [Text.Encoding]::UTF8
        $raw = @(& winget.exe upgrade --accept-source-agreements --disable-interactivity 2>$null)
    }
    finally { [Console]::OutputEncoding = $enc }
    # Fortschrittsanzeigen arbeiten mit Wagenrücklauf - nur das letzte Stück jeder Zeile zählt
    $lines = @($raw | ForEach-Object { ([string]$_ -split "`r")[-1] })
    $dash = -1
    for ($i = 0; $i -lt $lines.Count; $i++) { if ($lines[$i] -match '^-{10,}') { $dash = $i; break } }
    if ($dash -lt 1) { return $list }
    # Kopfzeile: Name | Id | Version | Verfügbar | Quelle  (Spaltenstart = Position der Überschrift)
    $cols = @([regex]::Matches($lines[$dash - 1], '\S+'))
    if ($cols.Count -lt 5) { return $list }
    $cId = $cols[1].Index; $cVer = $cols[2].Index; $cAv = $cols[3].Index; $cSrc = $cols[4].Index
    for ($i = $dash + 1; $i -lt $lines.Count; $i++) {
        $l = $lines[$i]
        if (-not $l.Trim() -or $l.Length -le $cSrc) { break }
        $id = $l.Substring($cId, $cVer - $cId).Trim()
        if (-not $id -or $id -match '\s') { break }
        if ($id.EndsWith([string][char]0x2026)) { Write-Log ('ID abgeschnitten, übersprungen: ' + $id + ' - Konsolenfenster breiter ziehen und erneut starten') Warn; continue }
        $list += [pscustomobject]@{
            Name = $l.Substring(0, $cId).Trim(); Id = $id
            Version = $l.Substring($cVer, $cAv - $cVer).Trim(); Available = $l.Substring($cAv, $cSrc - $cAv).Trim()
            Source = $l.Substring($cSrc).Trim()
        }
    }
    return $list
}

# Eigene Prozesskette (dieses Fenster, Terminal) - wird nie geschlossen.
function Get-OwnProcessIds {
    $ids = @($PID); $cur = $PID
    for ($n = 0; $n -lt 10; $n++) {
        $p = Get-CimInstance Win32_Process -Filter ('ProcessId=' + $cur) -ErrorAction SilentlyContinue
        if (-not $p -or -not $p.ParentProcessId) { break }
        $cur = [int]$p.ParentProcessId; $ids += $cur
    }
    return $ids
}

# Programmordner eines Pakets aus den Deinstallationseinträgen (InstallLocation bzw. Ordner des Symbols).
function Get-PackageDirs {
    param([string]$Name)
    $dirs = @()
    $n = ($Name -replace '….*$', '').Trim()
    if ($n.Length -lt 3) { return $dirs }
    foreach ($r in 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall', 'HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall', 'HKCU\Software\Microsoft\Windows\CurrentVersion\Uninstall') {
        foreach ($s in @(Get-ChildItem -LiteralPath ('Registry::' + (Resolve-RegKey $r)) -ErrorAction SilentlyContinue)) {
            $p = Get-ItemProperty -LiteralPath $s.PSPath -ErrorAction SilentlyContinue
            if (-not $p -or -not $p.DisplayName -or -not ([string]$p.DisplayName).StartsWith($n, [StringComparison]::OrdinalIgnoreCase)) { continue }
            foreach ($c in @([string]$p.InstallLocation, [string]$p.DisplayIcon)) {
                if (-not $c.Trim()) { continue }
                $c = ([Environment]::ExpandEnvironmentVariables($c.Trim().Trim('"')) -replace ',\s*-?\d+$', '').Trim('"')
                if (-not (Test-PathSafe $c)) { continue }
                if ((Get-Item -LiteralPath $c -ErrorAction SilentlyContinue) -is [IO.FileInfo]) { $c = Split-Path -Parent $c }
                $dirs += $c.TrimEnd('\')
            }
        }
    }
    # Zu allgemeine Ordner verwerfen - sonst würden fremde Programme mit geschlossen
    $bad = @($env:SystemRoot, (Join-Path $env:SystemRoot 'System32'), (Join-Path $env:SystemRoot 'SysWOW64'), $env:ProgramFiles, ${env:ProgramFiles(x86)},
        (Join-Path $env:ProgramFiles 'Common Files'), $env:ProgramData, $script:User.LocalAppData, $script:User.AppData, $script:User.Profile,
        (Join-Path ([string]$script:User.LocalAppData) 'Programs')) | Where-Object { $_ } | ForEach-Object { ([string]$_).TrimEnd('\') }
    return @($dirs | Where-Object { $_ -and $_.Length -gt 3 -and $bad -notcontains $_ } | Select-Object -Unique)
}

# Prozesse des Pakets in DIESER Anmeldesitzung (keine Dienste, keine anderen Benutzer, nie das eigene Fenster).
function Get-PackageProcesses {
    param($Pkg)
    $own = Get-OwnProcessIds
    $sess = (Get-Process -Id $PID).SessionId
    $skip = 'explorer', 'svchost', 'csrss', 'winlogon', 'lsass', 'services', 'smss', 'dwm', 'wininit', 'fontdrvhost', 'sihost', 'ctfmon',
            'conhost', 'powershell', 'pwsh', 'WindowsTerminal', 'OpenConsole', 'winget', 'AppInstallerCLI', 'cmd'
    $procs = @(Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.SessionId -eq $sess -and $own -notcontains $_.Id -and $skip -notcontains $_.ProcessName -and $_.Path })
    $dirs = Get-PackageDirs $Pkg.Name
    $n = ([string]$Pkg.Name -replace '….*$', '').Trim()
    $hit = @()
    if ($dirs.Count -gt 0) {
        foreach ($p in $procs) { foreach ($d in $dirs) { if ($p.Path.StartsWith($d + '\', [StringComparison]::OrdinalIgnoreCase)) { $hit += $p; break } } }
    }
    elseif ($n.Length -ge 5) {
        $hit = @($procs | Where-Object { $_.Product -and ([string]$_.Product -eq $n -or $n.StartsWith([string]$_.Product + ' ')) })
    }
    return @($hit | Sort-Object Id -Unique)
}

# Schließt erst sauber (wie das X am Fenster), wartet 15 s, beendet Hängende nur nach Rückfrage bzw. im Automatikmodus.
# Gibt die Pfade der Programme mit Fenster zurück, damit sie danach wieder gestartet werden können.
function Close-PackageProcesses {
    param([object[]]$Procs, [bool]$Auto)
    if ($script:DryRun) { Add-DryAction ('würde schließen: ' + ((@($Procs) | ForEach-Object { $_.ProcessName + ' (' + $_.Id + ')' }) -join ', ')); return @() }
    $restart = @()
    foreach ($p in $Procs) {
        try {
            if ($p.MainWindowHandle -ne [IntPtr]::Zero) { $restart += $p.Path; [void]$p.CloseMainWindow() }
        }
        catch { }
    }
    $deadline = (Get-Date).AddSeconds(15)
    while ((Get-Date) -lt $deadline) {
        $alive = @($Procs | Where-Object { try { $_.Refresh(); -not $_.HasExited } catch { $false } })
        if ($alive.Count -eq 0) { break }
        Start-Sleep -Milliseconds 500
    }
    $left = @($Procs | Where-Object { try { -not $_.HasExited } catch { $false } })
    if ($left.Count -gt 0) {
        $names = ($left | ForEach-Object { $_.ProcessName + ' (' + $_.Id + ')' }) -join ', '
        if ($Auto -or (Confirm-Ask ('    Läuft noch: ' + $names + '. Hart beenden? Nicht gespeicherte Daten gehen verloren.'))) {
            foreach ($p in $left) { try { Stop-Process -Id $p.Id -Force -ErrorAction Stop } catch { } }
            Start-Sleep -Seconds 2
            Write-Log ('beendet: ' + $names)
        }
    }
    return @($restart | Where-Object { $_ } | Select-Object -Unique)
}

# Startet geschlossene Programme ohne Adminrechte wieder (über explorer.exe wie bei Open-Url).
function Start-AppsAgain {
    param([string[]]$Paths)
    if ($script:DryRun) { Add-DryAction ('würde Programme wieder starten: ' + (@($Paths) -join ', ')); return }
    if ($script:User.Other) { return }
    foreach ($x in @($Paths)) {
        if ($x -and (Test-Path -LiteralPath $x)) { Start-Process -FilePath 'explorer.exe' -ArgumentList ('"' + $x + '"'); Write-Log ('wieder gestartet: ' + (Split-Path -Leaf $x)) }
    }
}

# Schließt die Prozesse eines Pakets nach Rückfrage (bzw. automatisch). $true = es lief nichts mehr bzw. wurde geschlossen.
function Request-ClosePackage {
    param($Pkg, [bool]$Auto, [string]$Why, [ref]$Restart)
    $procs = @(Get-PackageProcesses $Pkg)
    if ($procs.Count -eq 0) { return $true }
    $names = ($procs | ForEach-Object { $_.ProcessName } | Select-Object -Unique) -join ', '
    if (-not $Auto -and -not (Confirm-Ask ('    ' + $Pkg.Name + ' läuft (' + $names + '). Schließen und ' + $Why + '?'))) { return $false }
    $Restart.Value = @($Restart.Value) + @(Close-PackageProcesses $procs $Auto)
    return $true
}

# Produktcodes (MSI-GUIDs) aus den Deinstallationseinträgen mit genau diesem Anzeigenamen.
function Get-PackageProductCodes {
    param([string]$Name)
    $codes = @()
    if (-not $Name -or $Name.EndsWith([string][char]0x2026)) { return $codes }
    foreach ($r in 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall', 'HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall', 'HKCU\Software\Microsoft\Windows\CurrentVersion\Uninstall') {
        foreach ($s in @(Get-ChildItem -LiteralPath ('Registry::' + (Resolve-RegKey $r)) -ErrorAction SilentlyContinue)) {
            if ($s.PSChildName -notmatch '^\{[0-9A-Fa-f-]{36}\}$') { continue }
            $p = Get-ItemProperty -LiteralPath $s.PSPath -ErrorAction SilentlyContinue
            if ($p -and [string]::Equals(([string]$p.DisplayName).Trim(), $Name.Trim(), [StringComparison]::OrdinalIgnoreCase)) { $codes += $s.PSChildName }
        }
    }
    return @($codes | Select-Object -Unique)
}

# --- Registry-Reste nach einer Deinstallation ---------------------------------------
# 1) Deinstallationseintrag, der trotz erfolgreicher Deinstallation stehen bleibt (verwaister Eintrag in "Installierte Apps")
# 2) versionsbezogene Schlüssel der entfernten Version (z. B. HKLM\SOFTWARE\GPL Ghostscript\9.50) - nur nach Rückfrage
# Alles wird vorher als .reg im Sicherungsordner exportiert; Rücknahme steht in Rueckgaengig.cmd (reg import).
function Get-ArpKeyPaths {
    param([string]$Name, [string]$Version)
    $out = @()
    foreach ($r in 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall', 'HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall', 'HKCU\Software\Microsoft\Windows\CurrentVersion\Uninstall') {
        foreach ($s in @(Get-ChildItem -LiteralPath ('Registry::' + (Resolve-RegKey $r)) -ErrorAction SilentlyContinue)) {
            $p = Get-ItemProperty -LiteralPath $s.PSPath -ErrorAction SilentlyContinue
            if ($p -and [string]::Equals(([string]$p.DisplayName).Trim(), $Name.Trim(), [StringComparison]::OrdinalIgnoreCase) -and (-not $Version -or ([string]$p.DisplayVersion).Trim() -eq $Version.Trim())) {
                $out += ($s.Name)   # z. B. HKEY_LOCAL_MACHINE\SOFTWARE\...\Uninstall\{GUID}
            }
        }
    }
    return $out
}

function Remove-RegKeyBackedUp {
    param([string]$Key, [string]$Why)
    $safe = ($Key -replace '^HKEY_[A-Z_]+\\', '' -replace '[^\w\.\-]+', '_'); if ($safe.Length -gt 90) { $safe = $safe.Substring($safe.Length - 90) }
    $file = Join-Path (Get-OutDir) ('Reste_' + $safe + '.reg')
    & reg.exe export $Key $file /y *> $null
    if (-not $script:DryRun -and -not (Test-Path -LiteralPath $file)) { Write-Log ('Sicherung von ' + $Key + ' nicht möglich - Schlüssel bleibt erhalten') Warn; return $false }
    Add-Undo ('reg import "' + $file + '"')
    try { Remove-Item -LiteralPath ('Registry::' + $Key) -Recurse -Force -ErrorAction Stop; if (-not $script:DryRun) { Write-Log ($Why + ' entfernt: ' + $Key + '  (Sicherung: ' + (Split-Path -Leaf $file) + ')') Ok }; return $true }
    catch { Write-Log ($Why + ' konnte nicht entfernt werden: ' + $Key + ' - ' + $_.Exception.Message) Warn; return $false }
}

# Verwaiste Deinstallationseinträge der gerade entfernten Version (automatisch, mit Sicherung)
function Remove-UninstallLeftovers {
    param([string]$Name, [string]$Version)
    if (-not $Name) { return }
    foreach ($k in @(Get-ArpKeyPaths $Name $Version)) {
        Write-Log ('Deinstallationseintrag ist nach der Deinstallation noch vorhanden: ' + $k)
        # Nur entfernen, wenn das Programm wirklich weg ist - sonst würde eine noch vorhandene Installation unsichtbar
        $p = Get-ItemProperty -LiteralPath ('Registry::' + $k) -ErrorAction SilentlyContinue
        $leaf = Split-Path -Leaf $k
        if ($leaf -match '^\{[0-9A-Fa-f-]{36}\}$' -and ($p.WindowsInstaller -eq 1 -or [string]$p.UninstallString -match '(?i)msiexec')) {
            $state = -1; try { $state = (New-Object -ComObject WindowsInstaller.Installer).ProductState($leaf) } catch { }
            if ($state -eq 5) { Write-Log 'Laut Windows Installer ist das Produkt noch installiert - Eintrag bleibt erhalten.' Warn; continue }
        }
        else {
            $exe = ''
            if ([string]$p.UninstallString -match '^\s*"([^"]+)"') { $exe = $Matches[1] } elseif ([string]$p.UninstallString -match '^\s*(.+?\.exe)\b') { $exe = $Matches[1] }
            if ($exe -and (Test-Path -LiteralPath $exe)) { Write-Log ('Deinstallationsprogramm noch vorhanden (' + $exe + ') - Programm vermutlich noch installiert, Eintrag bleibt erhalten.') Warn; continue }
            $loc = [string]$p.InstallLocation
            if ($loc -and (Test-Path -LiteralPath $loc) -and @(Get-ChildItem -LiteralPath $loc -Recurse -File -Force -ErrorAction SilentlyContinue | Select-Object -First 1).Count) { Write-Log ('Programmordner enthält noch Dateien (' + $loc + ') - Eintrag bleibt erhalten.') Warn; continue }
        }
        [void](Remove-RegKeyBackedUp $k 'Verwaister Deinstallationseintrag')
    }
}

# Versionsbezogene Schlüssel der entfernten Version unter Software\<Hersteller/Produkt>\...\<Version>
function Find-VersionLeftovers {
    param($Item)
    $ver = ([regex]::Match([string]$Item.Version, '^\d+(\.\d+)+')).Value
    if (-not $ver) { return @() }
    $vers = @($ver, ($ver -replace '(\.0)+$', '')) | Select-Object -Unique
    $words = @(([string]$Item.Norm) -split ' ' | Where-Object { $_.Length -ge 4 })
    $pub = (([string]$Item.Publisher).ToLowerInvariant() -replace '[^a-z0-9 ]', '' -split ' ')[0]
    if ($pub -and $pub.Length -ge 4) { $words += $pub }
    if ($words.Count -eq 0) { return @() }
    $hit = @()
    $roots = @('HKEY_LOCAL_MACHINE\SOFTWARE', 'HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node', (Resolve-RegKey 'HKCU\Software'))
    foreach ($root in $roots) {
        foreach ($l1 in @(Get-ChildItem -LiteralPath ('Registry::' + $root) -ErrorAction SilentlyContinue)) {
            $n1 = $l1.PSChildName.ToLowerInvariant()
            if ($n1 -match '^(microsoft|classes|policies|wow6432node|windows|clients|registeredapplications)$') { continue }
            if (-not ($words | Where-Object { $n1.Contains($_) })) { continue }
            # bis zwei Ebenen tiefer nach einem Schlüssel mit genau der alten Versionsnummer suchen
            foreach ($l2 in @(Get-ChildItem -LiteralPath $l1.PSPath -ErrorAction SilentlyContinue)) {
                if ($vers -contains $l2.PSChildName) { $hit += $l2.Name; continue }
                foreach ($l3 in @(Get-ChildItem -LiteralPath $l2.PSPath -ErrorAction SilentlyContinue)) {
                    $p2 = $l2.PSChildName.ToLowerInvariant()
                    if ($vers -contains $l3.PSChildName -and ($words | Where-Object { $p2.Contains($_) -or $n1.Contains($_) })) { $hit += $l3.Name }
                }
            }
        }
    }
    return @($hit | Select-Object -Unique)
}

function Remove-VersionLeftovers {
    param($Item)
    $keys = @(Find-VersionLeftovers $Item)
    if ($keys.Count -eq 0) { return }
    Write-Log ('Registry-Reste der entfernten Version ' + $Item.Version + ':')
    foreach ($k in $keys) { Write-Log ('    ' + $k) }
    if (Confirm-Ask ('    Diese ' + $keys.Count + ' Schlüssel der alten Version entfernen? (vorher als .reg gesichert, Einstellungen anderer Versionen bleiben)')) {
        foreach ($k in $keys) { [void](Remove-RegKeyBackedUp $k 'Versionsschlüssel') }
    }
}

# --- Verwaiste Registry-Einträge (sichere Auswahl) ---------------------------------
# Nur Einträge, die nachweislich auf etwas zeigen, das es nicht mehr gibt:
#   - Deinstallationseinträge ohne Programm (MSI: Windows Installer kennt das Produkt nicht; sonst: Deinstaller fehlt
#     UND Programmordner fehlt bzw. ist leer)
#   - App Paths (Programmpfade für Win+R/Start) auf nicht vorhandene .exe
#   - SharedDLLs-Zähler für nicht vorhandene Dateien
#   - Installer\Folders für nicht vorhandene Ordner
# Klassen/COM/Dateizuordnungen werden bewusst NICHT angefasst (zu riskant). Alles wird vorher als .reg gesichert.
function Expand-RegPath {
    param([string]$s)
    $s = [Environment]::ExpandEnvironmentVariables(([string]$s).Trim())
    if ($s -match '^\s*"([^"]+)"') { return $Matches[1] }
    if ($s -match '^\s*(.+?\.(exe|dll|cpl|msc|bat|cmd))\b') { return $Matches[1] }
    return $s.Trim('"')
}

function Get-OrphanUninstallEntries {
    $out = @()
    $wi = $null; try { $wi = New-Object -ComObject WindowsInstaller.Installer } catch { }
    foreach ($r in 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall', 'HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall', 'HKCU\Software\Microsoft\Windows\CurrentVersion\Uninstall') {
        foreach ($s in @(Get-ChildItem -LiteralPath ('Registry::' + (Resolve-RegKey $r)) -ErrorAction SilentlyContinue)) {
            $p = Get-ItemProperty -LiteralPath $s.PSPath -ErrorAction SilentlyContinue
            if (-not $p -or -not $p.DisplayName -or $p.SystemComponent -eq 1 -or $p.ParentKeyName -or -not $p.UninstallString) { continue }
            $leaf = $s.PSChildName; $why = ''
            if ($leaf -match '^\{[0-9A-Fa-f-]{36}\}$' -and ($p.WindowsInstaller -eq 1 -or [string]$p.UninstallString -match '(?i)msiexec')) {
                if ($wi) { try { if ($wi.ProductState($leaf) -eq -1) { $why = 'MSI-Produkt ist Windows Installer unbekannt' } } catch { } }
            }
            else {
                $exe = Expand-RegPath $p.UninstallString
                if ($exe -match '^[A-Za-z]:\\' -and -not (Test-Path -LiteralPath $exe)) {
                    $loc = [Environment]::ExpandEnvironmentVariables([string]$p.InstallLocation).Trim('"')
                    $locHas = ($loc -and (Test-Path -LiteralPath $loc) -and @(Get-ChildItem -LiteralPath $loc -Recurse -File -Force -ErrorAction SilentlyContinue | Select-Object -First 1).Count)
                    if (-not $locHas) { $why = 'Deinstallationsprogramm fehlt (' + $exe + ')' }
                }
            }
            if ($why) { $out += [pscustomobject]@{ Key = $s.Name; Name = [string]$p.DisplayName; Version = [string]$p.DisplayVersion; Why = $why } }
        }
    }
    return $out
}

function Invoke-OrphanRegistryCleanup {
    $total = 0
    # 1) Deinstallationseinträge - erscheinen in "Installierte Apps", daher Liste und Rückfrage
    $arp = @(Get-OrphanUninstallEntries)
    if ($arp.Count -gt 0) {
        Write-Log ('Verwaiste Deinstallationseinträge (Programm nicht mehr vorhanden): ' + $arp.Count)
        foreach ($a in $arp) { Write-Log ('    ' + $a.Name + ' ' + $a.Version + '  - ' + $a.Why) }
        if (Confirm-Ask ('    Diese ' + $arp.Count + ' Einträge aus "Installierte Apps" entfernen? (vorher als .reg gesichert)')) {
            foreach ($a in $arp) { if (Remove-RegKeyBackedUp $a.Key 'Verwaister Deinstallationseintrag') { $total++ } }
        }
    }
    else { Write-Log 'Keine verwaisten Deinstallationseinträge' Ok }
    # 2) App Paths auf fehlende Programme - automatisch
    foreach ($r in 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths', 'HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\App Paths', 'HKCU\Software\Microsoft\Windows\CurrentVersion\App Paths') {
        foreach ($s in @(Get-ChildItem -LiteralPath ('Registry::' + (Resolve-RegKey $r)) -ErrorAction SilentlyContinue)) {
            $d = (Get-ItemProperty -LiteralPath $s.PSPath -ErrorAction SilentlyContinue).'(default)'
            if (-not $d) { continue }
            $exe = Expand-RegPath $d
            if ($exe -match '^[A-Za-z]:\\' -and -not (Test-Path -LiteralPath $exe)) { if (Remove-RegKeyBackedUp $s.Name ('App-Pfad (' + $exe + ' fehlt)')) { $total++ } }
        }
    }
    # 3) SharedDLLs und 4) Installer\Folders: Werte für fehlende Dateien/Ordner - automatisch, Schlüssel vorher gesichert
    $sets = @(
        @{ Keys = @('HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\SharedDLLs', 'HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\SharedDLLs'); What = 'SharedDLLs'; Folder = $false },
        @{ Keys = @('HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Installer\Folders'); What = 'Installer-Ordner'; Folder = $true })
    foreach ($set in $sets) {
        foreach ($k in $set.Keys) {
            $item = Get-Item -LiteralPath ('Registry::' + $k) -ErrorAction SilentlyContinue
            if (-not $item) { continue }
            $gone = @($item.Property | Where-Object { $_ -match '^[A-Za-z]:\\' -and -not (Test-Path -LiteralPath ([Environment]::ExpandEnvironmentVariables($_))) })
            if ($gone.Count -eq 0) { continue }
            $safe = ($k -replace '^HKEY_[A-Z_]+\\', '' -replace '[^\w\.\-]+', '_')
            $file = Join-Path (Get-OutDir) ('Reste_' + $safe + '.reg')
            & reg.exe export $k $file /y *> $null
            if (-not $script:DryRun -and -not (Test-Path -LiteralPath $file)) { Write-Log ('Sicherung von ' + $k + ' nicht möglich - übersprungen') Warn; continue }
            Add-Undo ('reg import "' + $file + '"')
            foreach ($v in $gone) { try { Remove-ItemProperty -LiteralPath ('Registry::' + $k) -Name $v -ErrorAction Stop; $total++ } catch { } }
            if (-not $script:DryRun) { Write-Log ($set.What + ': ' + $gone.Count + ' Einträge für nicht vorhandene ' + $(if ($set.Folder) { 'Ordner' } else { 'Dateien' }) + ' entfernt (Sicherung: ' + (Split-Path -Leaf $file) + ')') Ok }
        }
    }
    if (-not $script:DryRun) { Write-Log ('Verwaiste Registry-Einträge entfernt: ' + $total) $(if ($total) { 'Ok' } else { 'Info' }) }
}

# Ist das Programm (Name + Version) noch in den Deinstallationseinträgen?
function Test-ArpPresent {
    param([string]$Name, [string]$Version)
    foreach ($r in 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall', 'HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall', 'HKCU\Software\Microsoft\Windows\CurrentVersion\Uninstall') {
        foreach ($s in @(Get-ChildItem -LiteralPath ('Registry::' + (Resolve-RegKey $r)) -ErrorAction SilentlyContinue)) {
            $p = Get-ItemProperty -LiteralPath $s.PSPath -ErrorAction SilentlyContinue
            if ($p -and [string]::Equals(([string]$p.DisplayName).Trim(), $Name.Trim(), [StringComparison]::OrdinalIgnoreCase)) {
                if (-not $Version -or ([string]$p.DisplayVersion).Trim() -eq $Version.Trim()) { return $true }
            }
        }
    }
    return $false
}

# Ist der Deinstallationseintrag ein Windows-Installer-Paket (MSI)?
function Test-MsiProduct {
    param([string]$Code)
    foreach ($r in 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall', 'HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall', 'HKCU\Software\Microsoft\Windows\CurrentVersion\Uninstall') {
        $p = Get-ItemProperty -LiteralPath ('Registry::' + (Resolve-RegKey $r) + '\' + $Code) -ErrorAction SilentlyContinue
        if ($p -and ($p.WindowsInstaller -eq 1 -or [string]$p.UninstallString -match '(?i)msiexec')) { return $true }
    }
    return $false
}

# Zeigt aus einem msiexec-Protokoll die eigentliche Fehlerursache. Bei verzögerten Aktionen (im Installationsskript)
# steht nur "INSTALL. Return value 3" am Ende - die Ursache sind dann Zeilen wie "returned actual error code",
# "Error 1xxx" oder "Note: 1: 1xxx" VOR dem Rollback. Rollback-Zeilen und harmlose 2xxx-Hinweise werden ausgeblendet.
function Show-MsiLogError {
    param([string]$Log)
    try { $lines = @(Get-Content -LiteralPath $Log -ErrorAction Stop) } catch { return }
    if ($lines.Count -eq 0) { return }
    $end = $lines.Count - 1
    # Ende = erstes "Return value 3" (danach folgt der Rollback); "Executing op: RollbackInfo" steht schon vorher im Skript
    for ($i = 0; $i -lt $lines.Count; $i++) { if ($lines[$i] -match '(?i)Action start [\d:]+: Rollback\.|Error in rollback') { $end = $i; break } }
    $first3 = -1
    for ($i = 0; $i -le $end; $i++) { if ($lines[$i] -match 'Return value 3|Rückgabewert 3') { $first3 = $i; break } }
    if ($first3 -ge 0 -and $first3 -lt $end) { $end = $first3 }
    $mark = '(?i)returned actual error code|\bError 0x[0-9A-Fa-f]{8}|\bError 1\d{3}\b|\bFehler 1\d{3}\b|Note: 1: 1\d{3}\b|-- Error|-- Fehler|\bException\b|Zugriff verweigert|Access is denied|CAQuietExec.*(fail|error)|Return value 3|Rückgabewert 3'
    $from = 0
    # Harmlose Standard-Hinweise (fast in jedem Protokoll): 2xxx-Notizen, 1402 auf HKCU\...\MS Setup (ACME), 1325 Kurzname
    $benign = '(?i)rollback|Note: 1: 2\d{3}|Note: 1: 1402\b|Note: 1: 1325\b'
    # Meldungen des Herstellers an den Benutzer ("Product: X -- ...") samt Folgezeile (z. B. Liste abhängiger Programme)
    $mark = $mark + '|Product: .+ -- '
    $hit = @()
    for ($i = $from; $i -le $end; $i++) {
        $l = [string]$lines[$i]
        if ($l -match $mark -and $l -notmatch $benign) {
            if ($l -match 'Product: .+ -- ' -and $i + 1 -le $end -and [string]$lines[$i + 1] -and $lines[$i + 1] -notmatch '^MSI \(') { $l = $l.TrimEnd() + ' ' + ([string]$lines[$i + 1]).Trim() }
            $hit += $l
        }
    }
    $hit = @($hit | Select-Object -Last 10)
    if ($hit.Count -le 1) { $hit = @($lines[[math]::Max(0, $end - 25)..$end] | Where-Object { $_.Trim() -and $_ -notmatch '(?i)rollback|Note: 1: 2\d{3}|PROPERTY CHANGE|Property\(' } | Select-Object -Last 12) }
    $act = ''
    foreach ($h in $hit) { if ($h -match '(?:CustomAction|Benutzerdefinierte Aktion)\s+(\S+)\s+returned') { $act = $Matches[1] } }
    if (-not $act) { foreach ($h in $hit) { if ($h -match 'Note: 1: 17\d\d 2: (\S+)') { $act = $Matches[1] } } }
    if (-not $act -and $first3 -ge 0 -and $lines[$first3] -match '(?:Action ended|Aktion beendet)\s+[\d:]+:\s*([^\.\s]+)') { $act = $Matches[1] }
    Write-Log ('Ursache laut Protokoll' + $(if ($act) { ' (gescheiterte Aktion: ' + $act + ')' } else { '' }) + ':')
    foreach ($h in $hit) { $t = ([string]$h).Trim(); if ($t.Length -gt 320) { $t = $t.Substring(0, 320) + '...' }; Write-Log ('    ' + $t) }
    $from = 0; $idx = $end
    # MSI-Fehlernummern (Note: 1: 1925 / Error 1925) in Klartext für die häufigsten Fälle
    $codes = @([regex]::Matches((($hit) -join "`n"), '(?:Note: 1: |Error |Fehler )(1\d{3})') | ForEach-Object { $_.Groups[1].Value } | Select-Object -Unique)
    $known = @{ '1303' = 'keine Rechte auf einen Ordner'; '1316' = 'zwischengespeicherte MSI-Datei passt nicht/fehlt'; '1402' = 'Registry-Schlüssel nicht zugreifbar'; '1603' = 'allgemeiner Fehler'; '1612' = 'Installationsquelle (MSI) nicht verfügbar';
        '1714' = 'alte Version lässt sich nicht entfernen'; '1721' = 'Programm einer benutzerdefinierten Aktion fehlt'; '1722' = 'Programm einer benutzerdefinierten Aktion meldet Fehler'; '1723' = 'DLL einer benutzerdefinierten Aktion fehlt'; '1920' = 'Dienst startet nicht'; '1921' = 'Dienst lässt sich nicht beenden'; '1925' = 'keine ausreichenden Rechte' }
    foreach ($c in $codes) { if ($known.ContainsKey($c)) { Write-Log ('    MSI ' + $c + ': ' + $known[$c]) } }
    # Scheitert eine Prüf-Aktion des Herstellers, verhindert das Paket seine Entfernung bewusst
    if ($act -and @($hit | Where-Object { $_ -match ('CustomAction\s+' + [regex]::Escape($act) + '\s+returned') }).Count -gt 0) {
        Write-Log ('    Die Herstelleraktion "' + $act + '" bricht die Deinstallation ab' + $(if ($act -match '(?i)detect|check|block|prevent|verify|client') { ' - vermutlich, weil ein anderes Programm das Paket noch braucht. Dieses Programm aktualisieren bzw. zuerst entfernen.' } else { '.' })) Warn
    }
}

# MSI direkt still entfernen (msiexec /x /qn) mit Protokoll. winget nutzt bei reinen ARP-Einträgen den hinterlegten
# Deinstallationsbefehl - bei MSI oft  msiexec /I  (Wartungsdialog statt Deinstallation).
# MSI-Hülle um einen fremden Deinstaller (Inno/NSIS), dessen .exe fehlt: liefert den fehlenden Pfad, sonst ''.
# Typisch, wenn mehrere Versionen in denselben Ordner installiert wurden und eine Deinstallation den gemeinsamen
# Ordner samt unins000.exe entfernt hat - die übrigen MSI-Einträge sind dann verwaist.
function Get-MsiMissingUninstaller {
    param([string]$Log)
    try { $t = [string](Get-Content -LiteralPath $Log -Raw -ErrorAction Stop) } catch { return '' }
    if ($t -notmatch '(?i)QuietExec\S*:\s+Error 0x80070002') { return '' }
    foreach ($m in [regex]::Matches($t, '(?i)CustomActionData="([^"]+\.exe)"')) {
        $exe = $m.Groups[1].Value
        if (-not (Test-Path -LiteralPath $exe)) { return $exe }
    }
    return ''
}

# Entfernt die verwaiste MSI-Registrierung: legt kurz einen Platzhalter-Deinstaller an (beendet sich mit 0),
# lässt msiexec die Deinstallation abschließen und löscht den Platzhalter wieder.
function Remove-OrphanMsi {
    param([string]$Code, [string]$Exe)
    if ($script:DryRun) { Add-DryAction ('würde verwaiste MSI-Registrierung ' + $Code + ' mit Platzhalter ' + $Exe + ' entfernen'); return '0x00000000' }
    $dir = Split-Path -Parent $Exe
    $made = -not (Test-Path -LiteralPath $dir)
    $files = @(); if (-not $made) { $files = @(Get-ChildItem -LiteralPath $dir -Recurse -File -ErrorAction SilentlyContinue) }
    Write-Log ('Ordner ' + $dir + ': ' + $(if ($made) { 'existiert nicht mehr' } else { [string]$files.Count + ' Datei(en), Deinstaller fehlt' }))
    try {
        if ($made) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
        Add-Type -TypeDefinition 'public static class OrphanStub { public static int Main(string[] a) { return 0; } }' -OutputAssembly $Exe -OutputType ConsoleApplication -ErrorAction Stop
    }
    catch { Write-Log ('Platzhalter konnte nicht angelegt werden: ' + $_.Exception.Message) Warn; return 'MSI-Platzhalter' }
    $log = Join-Path (Get-OutDir) ('msi_deinstallation_' + $Code.Trim('{', '}') + '_verwaist.log')
    try {
        $p = Start-Process -FilePath 'msiexec.exe' -ArgumentList @('/x', $Code, '/qn', '/norestart', '/l*v', ('"' + $log + '"')) -Wait -PassThru -WindowStyle Minimized -ErrorAction Stop
        $rc = [int]$p.ExitCode
    }
    catch { $rc = -1 }
    finally {
        Remove-Item -LiteralPath $Exe -Force -ErrorAction SilentlyContinue
        if ($made -and -not @(Get-ChildItem -LiteralPath $dir -Force -ErrorAction SilentlyContinue).Count) { Remove-Item -LiteralPath $dir -Force -ErrorAction SilentlyContinue }
    }
    if ($rc -eq 0 -or $rc -eq 3010 -or $rc -eq 1641) { Write-Log 'verwaiste Registrierung entfernt' Ok; return $(if ($rc -eq 0) { '0x00000000' } else { '0x8A150109' }) }
    Write-Log ('msiexec-Exitcode ' + $rc + ' auch mit Platzhalter - Protokoll: ' + $log) Warn
    return ('MSI ' + $rc)
}

function Invoke-MsiUninstall {
    param([string]$Code)
    $log = Join-Path (Get-OutDir) ('msi_deinstallation_' + $Code.Trim('{', '}') + '.log')
    Write-Log ('msiexec /x ' + $Code + ' /qn (Protokoll: ' + $log + ')')
    try { $p = Start-Process -FilePath 'msiexec.exe' -ArgumentList @('/x', $Code, '/qn', '/norestart', '/l*v', ('"' + $log + '"')) -Wait -PassThru -WindowStyle Minimized -ErrorAction Stop }
    catch { Write-Log ('msiexec nicht gestartet: ' + $_.Exception.Message) Warn; return 'MSI-Start' }
    switch ([int]$p.ExitCode) {
        0 { return '0x00000000' }
        3010 { return '0x8A150109' }
        1641 { return '0x8A150109' }
        1605 { return '0x8A150014' }
        1618 { Write-Log 'msiexec: eine andere Installation läuft gerade (1618) - später erneut versuchen' Warn; return 'MSI 1618' }
        1603 {
            Write-Log ('msiexec: schwerer Fehler im Installer (1603) - Protokoll: ' + $log) Warn; Show-MsiLogError $log
            $miss = Get-MsiMissingUninstaller $log
            if ($miss) {
                Write-Log ('Das MSI ruft den Deinstaller ' + $miss + ' auf, der nicht mehr existiert - die Programmdateien wurden bereits von einer anderen Deinstallation entfernt, nur die Registrierung ist übrig.') Warn
                if (Confirm-Ask '    Verwaiste Registrierung entfernen (kurzzeitiger Platzhalter für den fehlenden Deinstaller, danach gelöscht)?') { return (Remove-OrphanMsi $Code $miss) }
            }
            return 'MSI 1603'
        }
        default { Write-Log ('msiexec-Exitcode ' + $p.ExitCode + ' - Protokoll: ' + $log) Warn; return ('MSI ' + $p.ExitCode) }
    }
}

# Deinstallation: winget per ID (mit Version, falls mehrere Versionen installiert sind), per exaktem Namen,
# MSI direkt per Produktcode, zuletzt winget per Produktcode. "Nicht gefunden" und Fehler führen zum nächsten Weg.
function Invoke-WingetUninstall {
    param($Pkg)
    $base = @('uninstall', '--silent', '--accept-source-agreements', '--disable-interactivity')
    $steps = [System.Collections.Generic.List[object]]::new()
    $ell = [string][char]0x2026
    $id = [string]$Pkg.Id
    $ver = $(if ($Pkg.PSObject.Properties['Version']) { [string]$Pkg.Version } else { '' })
    # Strict: weitere Versionen desselben Produkts sind installiert - nie per ID ohne Version deinstallieren,
    # sonst entfernt winget womöglich die neuere Installation.
    $strict = ($Pkg.PSObject.Properties['Strict'] -and $Pkg.Strict)
    if ($id -and -not $id.EndsWith($ell)) {
        $q = @('--id', ('"' + $id + '"'), '--exact')
        if ($Pkg.Source) { $q += @('--source', $Pkg.Source) }
        if ($ver) { $steps.Add(@{ Wg = ($q + @('--version', ('"' + $ver + '"'))) }) }
        if (-not $strict) { $steps.Add(@{ Wg = $q }) }
    }
    $n = [string]$Pkg.Name
    # Start-Process setzt keine Anführungszeichen - Werte mit Leerzeichen selbst einschließen
    if ($n -and -not $n.EndsWith($ell)) {
        if ($ver) { $steps.Add(@{ Wg = @('--name', ('"' + $n + '"'), '--exact', '--version', ('"' + $ver + '"')) }) }
        $steps.Add(@{ Wg = @('--name', ('"' + $n + '"'), '--exact') })
    }
    $codes = @(Get-PackageProductCodes $n); if ($Pkg.PSObject.Properties['ProductCode'] -and $Pkg.ProductCode) { $codes = @($Pkg.ProductCode) + $codes }
    $msi = @($codes | Select-Object -Unique | Where-Object { Test-MsiProduct $_ })
    foreach ($c in @($codes | Select-Object -Unique)) { $steps.Add(@{ Wg = @('--product-code', $c) }) }
    # Reiner ARP-Eintrag (kein winget-Paket) mit MSI: gleich msiexec /x, winget würde nur den hinterlegten Befehl starten
    $arpOnly = (-not $id -or $id -like 'ARP\*' -or $id.EndsWith($ell))
    $i0 = $(if ($arpOnly) { 0 } else { $steps.Count })
    foreach ($c in $msi) { $steps.Insert([math]::Min($i0, $steps.Count), @{ Msi = $c }); $i0++ }
    $last = '0x8A150014'; $cmdFailed = $false
    $wasThere = ($n -and (Test-ArpPresent $n $ver))
    for ($k = 0; $k -lt $steps.Count; $k++) {
        $st = $steps[$k]
        # Ist der Deinstallationsbefehl selbst gescheitert, nicht noch einmal über winget starten - nur noch msiexec
        if ($cmdFailed -and -not $st.Msi) { continue }
        if ($st.Msi) { $u = Invoke-MsiUninstall $st.Msi; $what = 'msiexec /x ' + $st.Msi }
        else { $u = Get-WingetHex (Invoke-Winget ($base + [string[]]$st.Wg)); $what = ([string[]]$st.Wg -join ' ') }
        if ($u -eq '0x00000000' -or $script:WgReboot -contains $u) {
            if ($wasThere -and -not $script:DryRun -and (Test-ArpPresent $n $ver)) {
                Write-Log 'warte, bis das Deinstallationsprogramm fertig ist (max. 60 s) ...'
                for ($w = 0; $w -lt 60 -and (Test-ArpPresent $n $ver); $w++) { Start-Sleep -Seconds 1 }
                if (Test-ArpPresent $n $ver) {
                    if ($script:WgReboot -contains $u) { Write-Log 'Eintrag ist noch vorhanden - die Deinstallation wird mit dem Neustart abgeschlossen' Warn }
                    else { Remove-UninstallLeftovers $n $ver }
                }
            }
            return $u
        }
        # Manche Deinstallationsprogramme melden Erfolg mit eigenem Code (Chrome/Edge: 19 = UNINSTALL_SUCCESSFUL),
        # den winget als Fehler wertet. Entscheidend ist, ob der Eintrag danach weg ist.
        if ($u -ne '0x8A150014' -and $wasThere -and -not $script:DryRun) {
            for ($w = 0; $w -lt 10 -and (Test-ArpPresent $n $ver); $w++) { Start-Sleep -Seconds 1 }
            if (-not (Test-ArpPresent $n $ver)) {
                Write-Log ('Deinstallationsprogramm meldet ' + $u + ', der Eintrag ist aber entfernt - gilt als deinstalliert') Ok
                return '0x00000000'
            }
        }
        $more = $(if ($k -lt $steps.Count - 1) { '  - nächster Versuch' } else { '' })
        if ($u -eq '0x8A150014') { Write-Log ('nicht gefunden mit  ' + $what + $more) }
        else { $last = $u; Write-Log ('fehlgeschlagen (' + $u + ') mit  ' + $what + $more); if ($u -eq '0x8A150030' -or $u -eq 'MSI 1603') { $cmdFailed = $true } }
    }
    return $last
}

# Ein Paket aktualisieren: Update, bei 'in Benutzung' schließen und erneut, sonst nach Rückfrage über die
# vorhandene Version installieren bzw. deinstallieren und neu installieren. Ergebnis wird an $Res angehängt.
function Invoke-WingetPackageUpdate {
    param($p, [bool]$auto, [bool]$simple, $Res)
    $res = $Res
    Write-Log ($p.Name + '  ' + $p.Version + ' -> ' + $p.Available) Head
    $common = @('--id', $p.Id, '--exact', '--silent', '--accept-package-agreements', '--accept-source-agreements', '--disable-interactivity')
    if ($p.Source) { $common += @('--source', $p.Source) }
    $restart = @()

    $hex = Get-WingetHex (Invoke-Winget (@('upgrade') + $common))
    # 1) Programm läuft -> schließen und erneut versuchen
    if ($script:WgInUse -contains $hex -and -not $simple) {
        if (@(Get-PackageProcesses $p).Count -eq 0) { Write-Log 'In Benutzung, aber kein passendes Programm in dieser Sitzung gefunden (Dienst oder anderer Benutzer?).' Warn }
        elseif (Request-ClosePackage $p $auto 'erneut versuchen' ([ref]$restart)) {
            $hex = Get-WingetHex (Invoke-Winget (@('upgrade') + $common))
        }
    }
    # 2) Auswertung
    if ($hex -eq '0x00000000' -or $script:WgReboot -contains $hex) {
        if ($script:WgReboot -contains $hex) { $script:NeedReboot = $true; $res.Add('[OK, Neustart nötig] ' + $p.Name) } else { $res.Add('[OK] ' + $p.Name) }
        Write-Log 'aktualisiert' Ok
    }
    elseif ($script:WgSkip -contains $hex) { $res.Add('[übersprungen ' + $hex + '] ' + $p.Name); Write-Log ('übersprungen (' + $hex + ': nicht neuer, Version unbekannt oder angeheftet)') }
    elseif ($script:WgNoFix -contains $hex -or $simple) { $res.Add('[Fehler ' + $hex + '] ' + $p.Name); $why = Get-WingetCodeText $hex; Write-Log ('fehlgeschlagen (' + $hex + $(if ($why) { ': ' + $why } else { '' }) + ')') Warn }
    else {
        # 3) Update geht nicht -> erst über die vorhandene Version installieren (--force), notfalls deinstallieren
        #    und die winget-Version installieren (immer mit Rückfrage)
        $why = Get-WingetCodeText $hex
        Write-Log ('Update fehlgeschlagen (' + $hex + $(if ($why) { ': ' + $why } else { '' }) + ')') Warn
        if ($hex -eq '0x8A15002B') {
            Write-Log ('    Häufig bei Programmen mit eigenem Updater oder anders installierter Version (z. B. per Hersteller-Setup statt winget). Neuinstallation über winget behebt das meist; wer das Programm lieber selbst aktualisieren lässt: winget pin add --id ' + $p.Id + '  (dann bietet winget es nicht mehr an).')
        }
        if (Confirm-Ask ('    ' + $p.Name + ' mit der winget-Version ' + $p.Available + ' neu installieren (erst darüber, notfalls deinstallieren und neu)? Einstellungen bleiben meist erhalten, Lizenzen/Anpassungen können verloren gehen.')) {
            if (Request-ClosePackage $p $auto 'neu installieren' ([ref]$restart)) {
                Write-Log 'Versuch 1: über die vorhandene Version installieren (--force)'
                $f = Get-WingetHex (Invoke-Winget (@('install') + $common + @('--force')))
                if ($f -eq '0x00000000' -or $script:WgReboot -contains $f) {
                    if ($script:WgReboot -contains $f) { $script:NeedReboot = $true }
                    $res.Add('[neu installiert] ' + $p.Name); Write-Log 'neu installiert (über die vorhandene Version)' Ok
                }
                else {
                    Write-Log ('fehlgeschlagen (' + $f + ') - Versuch 2: deinstallieren und neu installieren') Warn
                    $u = Invoke-WingetUninstall $p
                    if ($u -eq '0x00000000' -or $script:WgReboot -contains $u) {
                        $i = Get-WingetHex (Invoke-Winget (@('install') + $common))
                        if ($i -eq '0x00000000' -or $script:WgReboot -contains $i) {
                            if ($script:WgReboot -contains $i -or $script:WgReboot -contains $u) { $script:NeedReboot = $true }
                            $res.Add('[neu installiert] ' + $p.Name); Write-Log 'neu installiert' Ok
                        }
                        else {
                            $res.Add('[DEINSTALLIERT, Installation fehlgeschlagen ' + $i + '] ' + $p.Name + '  -> winget install --id ' + $p.Id + ' --exact')
                            Write-Log ('Deinstalliert, aber Installation fehlgeschlagen (' + $i + '). Von Hand: winget install --id ' + $p.Id + ' --exact') Err
                        }
                    }
                    elseif ($u -eq '0x8A150014') {
                        $res.Add('[Fehler, Paket zum Deinstallieren nicht gefunden] ' + $p.Name)
                        Write-Log 'winget findet den installierten Eintrag nicht (0x8A150014) - Programm ist unverändert installiert. Von Hand über Einstellungen > Apps deinstallieren.' Warn
                    }
                    else { $res.Add('[Fehler, Deinstallation ' + $u + '] ' + $p.Name); Write-Log ('Deinstallation fehlgeschlagen (' + $u + ') - Programm ist unverändert installiert') Warn }
                }
            }
            else { $res.Add('[Fehler ' + $hex + ', nicht geschlossen] ' + $p.Name) }
        }
        else { $res.Add('[Fehler ' + $hex + '] ' + $p.Name) }
    }
    if ($restart.Count -gt 0) { Start-AppsAgain $restart }
}

function Invoke-WingetUpdates {
    if ($script:UseSaved -and $script:Answers.ContainsKey('winget_modus')) {
        $mode = [string]$script:Answers['winget_modus'].Wahl
        Write-Log ('Vorgehen bei Problemen (gespeichert): ' + $(switch ($mode) { 'A' { 'automatisch schließen' } 'N' { 'nur aktualisieren' } default { 'einzeln nachfragen' } }))
    }
    else {
        $mode = ([string](Read-HostTimed '    Bei Problemen:  [J] einzeln nachfragen (Eingabe)   [A] laufende Programme automatisch schließen   [N] nur aktualisieren' 'J')).Trim().ToUpper()
        if ($mode -ne 'A' -and $mode -ne 'N') { $mode = 'J' }
        Save-Answer 'winget_modus' $true $mode
    }
    $auto = ($mode -eq 'A'); $simple = ($mode -eq 'N')
    if ($script:User.Other) { Write-Log ('Hinweis: läuft unter einem anderen Konto - Programme, die nur für ' + $script:User.Name + ' installiert sind, sieht winget hier nicht.') Warn }
    [void](Invoke-Winget @('source', 'update'))
    $pkgs = @(Get-WingetUpgrades)
    if ($pkgs.Count -eq 0) { Write-Log 'Keine Updates gefunden (oder winget-Ausgabe nicht lesbar - dann  winget upgrade  von Hand prüfen)' Ok; return }
    # winget selbst (App-Installer) zuletzt, sonst bricht der Lauf mittendrin ab
    $pkgs = @($pkgs | Where-Object { $_.Id -ne 'Microsoft.AppInstaller' }) + @($pkgs | Where-Object { $_.Id -eq 'Microsoft.AppInstaller' })
    Write-Log ([string]$pkgs.Count + ' Updates verfügbar:')
    foreach ($p in $pkgs) { Write-Log ('  ' + $p.Name + '  ' + $p.Version + ' -> ' + $p.Available + '  [' + $p.Id + ']') }
    $res = New-Object System.Collections.Generic.List[string]
    foreach ($p in $pkgs) {
        Invoke-WingetPackageUpdate $p $auto $simple $res
    }
    Write-Log 'winget-Ergebnis' Head
    foreach ($r in $res) { Write-Log $r $(if ($r -like '`[OK*' -or $r -like '`[neu*') { 'Ok' } elseif ($r -like '`[über*') { 'Info' } else { 'Warn' }) }
    $file = Join-Path (Get-OutDir) 'winget_Ergebnis.txt'
    Set-Content -LiteralPath $file -Value $res -Encoding UTF8
    Write-Log ('Ergebnis gespeichert: ' + $file) Ok
}

# ======================================================================================
#  4.3  Inventar, winget-Tausch und Schwachstellen-Scan
#  Inventar = Deinstallationseinträge (Name, Version, Hersteller, Produktcode) + winget list (ID, Quelle, Update).
# ======================================================================================
$script:VulnDir = Join-Path $script:Root 'Einstellungen\Schwachstellen'
# Nicht tauschen / nicht über CPE-Suche zuordnen: Laufzeiten, Treiber, SDKs, Updates, Sprachpakete
$script:InvSkip = '(?i)^(Microsoft Visual C\+\+|Microsoft \.NET|Microsoft Windows Desktop Runtime|Microsoft ASP\.NET|Windows Software Development Kit|Windows SDK|Microsoft Update Health|Update for|Security Update|Hotfix)|Redistributable(?! \d)|Runtime -|Treiber|Driver|Chipset|Language Pack|Sprachpaket|\bMUI\b|WinRT Intellisense|Click-to-Run|Microsoft Edge Update|Microsoft Edge WebView2|Teams Machine-Wide|Office 16 Click|Intel\(R\)|Realtek|NVIDIA (Grafiktreiber|Graphics Driver|HD Audio|PhysX|FrameView|USBC)'

# Gleiche Normalisierung für Programm- und Paketnamen: ohne Versionen, Architektur, Klammerzusätze
function Get-NormName {
    param([string]$Name)
    $n = ' ' + $Name.ToLowerInvariant() + ' '
    $n = $n -replace '\((x64|x86|64-bit|32-bit|64 bit|32 bit|arm64|en-us|de-de)[^)]*\)', ' '
    $n = $n -replace '\b(v)?\d+(\.\d+)+[a-z]?\b', ' ' -replace '\b(x64|x86|amd64|win64|win32|64-bit|32-bit|64 bit|32 bit|arm64|version|edition)\b', ' '
    $n = $n -replace '[^\w\+#]+', ' ' -replace '_', ' '
    return ($n -replace '\s+', ' ').Trim()
}

function Get-ArpEntries {
    $list = @()
    foreach ($r in 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall', 'HKLM\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall', 'HKCU\Software\Microsoft\Windows\CurrentVersion\Uninstall') {
        foreach ($s in @(Get-ChildItem -LiteralPath ('Registry::' + (Resolve-RegKey $r)) -ErrorAction SilentlyContinue)) {
            $p = Get-ItemProperty -LiteralPath $s.PSPath -ErrorAction SilentlyContinue
            if (-not $p -or -not $p.DisplayName -or $p.SystemComponent -eq 1 -or $p.ParentKeyName) { continue }
            if ([string]$p.ReleaseType -match 'Update|Hotfix') { continue }
            $list += [pscustomobject]@{
                Name = ([string]$p.DisplayName).Trim(); Version = ([string]$p.DisplayVersion).Trim(); Publisher = ([string]$p.Publisher).Trim()
                ProductCode = $(if ($s.PSChildName -match '^\{[0-9A-Fa-f-]{36}\}$') { $s.PSChildName } else { '' })
                Scope = $(if ($r -like 'HKCU*') { 'Benutzer' } else { 'Computer' })
                Uninstall = [string]$p.UninstallString
                Msi = ($p.WindowsInstaller -eq 1)
                InstallDate = $(if ([string]$p.InstallDate -match '^(\d{4})(\d{2})(\d{2})$') { $Matches[3] + '.' + $Matches[2] + '.' + $Matches[1] } else { '' })
            }
        }
    }
    return @($list | Sort-Object Name, Version -Unique)
}

# Tabelle aus der winget-Textausgabe (list/search): Spalten über die Position der Überschriften.
function Get-WingetTable {
    param([string[]]$WgArgs)
    $enc = [Console]::OutputEncoding
    try { [Console]::OutputEncoding = [Text.Encoding]::UTF8; $raw = @(& winget.exe @WgArgs 2>$null) }
    finally { [Console]::OutputEncoding = $enc }
    $lines = @($raw | ForEach-Object { ([string]$_ -split "`r")[-1] })
    $dash = -1
    for ($i = 0; $i -lt $lines.Count; $i++) { if ($lines[$i] -match '^-{10,}') { $dash = $i; break } }
    $rows = @()
    if ($dash -lt 1) { return $rows }
    $cols = @([regex]::Matches($lines[$dash - 1], '\S+'))
    if ($cols.Count -lt 3) { return $rows }
    $map = @{}
    for ($c = 0; $c -lt $cols.Count; $c++) {
        $w = $cols[$c].Value
        $key = switch -Regex ($w) { '^(Name)$' { 'Name' } '^(ID|Id)$' { 'Id' } '^(Version)$' { 'Version' } '^(Verfügbar|Available)$' { 'Available' } '^(Quelle|Source)$' { 'Source' } '^(Übereinstimmung|Match)$' { 'Match' } default { 'C' + $c } }
        $map[$c] = $key
    }
    if ($map[0] -ne 'Name') { $map[0] = 'Name'; $map[1] = 'Id'; $map[2] = 'Version' }
    for ($i = $dash + 1; $i -lt $lines.Count; $i++) {
        $l = $lines[$i]
        if (-not $l.Trim() -or $l.Length -le $cols[1].Index) { continue }
        $o = [ordered]@{ Name = ''; Id = ''; Version = ''; Available = ''; Source = ''; Match = '' }
        for ($c = 0; $c -lt $cols.Count; $c++) {
            $st = $cols[$c].Index
            if ($st -ge $l.Length) { continue }
            $en = $(if ($c + 1 -lt $cols.Count) { [math]::Min($cols[$c + 1].Index, $l.Length) } else { $l.Length })
            $o[$map[$c]] = $l.Substring($st, $en - $st).Trim()
        }
        if ($o.Id) { $rows += [pscustomobject]$o }
    }
    return $rows
}

# Installierte Pakete laut winget: über das Modul (falls nutzbar), sonst winget list.
function Get-WingetInstalled {
    [void](Test-WgKnownBroken)
    if ($script:WgModuleOk -ne $false -and (Get-Module -ListAvailable -Name Microsoft.WinGet.Client -ErrorAction SilentlyContinue)) {
        try {
            Import-WgModule
            $r = @(Get-WinGetPackage -ErrorAction Stop | ForEach-Object {
                    [pscustomobject]@{ Name = [string]$_.Name; Id = [string]$_.Id; Version = [string]$_.InstalledVersion; Source = [string]$_.Source
                        Available = $(if ($_.IsUpdateAvailable) { [string](@($_.AvailableVersions)[0]) } else { '' }) } })
            $script:WgModuleOk = $true
            return $r
        }
        catch {
            $why = Get-WgErrorText $_
            if ((Get-Module -Name Microsoft.WinGet.Client) -and (Repair-WgModule $why)) {
                try {
                    $r = @(Get-WinGetPackage -ErrorAction Stop | ForEach-Object {
                            [pscustomobject]@{ Name = [string]$_.Name; Id = [string]$_.Id; Version = [string]$_.InstalledVersion; Source = [string]$_.Source
                                Available = $(if ($_.IsUpdateAvailable) { [string](@($_.AvailableVersions)[0]) } else { '' }) } })
                    $script:WgModuleOk = $true
                    return $r
                }
                catch { $why = Get-WgErrorText $_ }
            }
            $script:WgModuleOk = $false
            Write-Log ('winget-Modul nicht nutzbar (' + $why + ') - lese winget list')
        }
    }
    return @(Get-WingetTable @('list', '--accept-source-agreements', '--disable-interactivity'))
}

# Gemeinsames Inventar: jeder Deinstallationseintrag mit passender winget-Zeile (gleicher Name, abgeschnittene Namen per Anfang).
function Get-SoftwareInventory {
    Write-Log 'Inventar: Deinstallationseinträge und winget list werden gelesen ...'
    $arp = @(Get-ArpEntries)
    $wg = @(); if ($script:Sys.HasWinget) { [void](Invoke-Winget @('source', 'update')); $wg = @(Get-WingetInstalled) }
    $script:WgInstalledIds = @($wg | Where-Object { $_.Source } | ForEach-Object { $_.Id })
    $script:WgInstalledRows = $wg
    $ell = [string][char]0x2026
    $inv = foreach ($a in $arp) {
        $m = @($wg | Where-Object { $_.Name -eq $a.Name })
        # Abgeschnittene Namen ("Python 3.14…") nur mit passender Version - sonst landet die ID bei der falschen Installation
        if ($m.Count -eq 0) { $m = @($wg | Where-Object { $_.Name.EndsWith($ell) -and $a.Name.StartsWith($_.Name.TrimEnd($ell).TrimEnd(), [StringComparison]::OrdinalIgnoreCase) -and $_.Version -and (Test-VerMatch $_.Version $a.Version) }) }
        # Das Modul liefert bei zugeordneten Paketen den Katalognamen ("7-Zip" statt "7-Zip 26.06 (x64)"):
        # dann über den normierten Namen, nur bei gleicher Version
        if ($m.Count -eq 0) {
            $an = Get-NormName $a.Name
            $m = @($wg | Where-Object { $_.Version -and (Test-VerMatch $_.Version $a.Version) -and $_.Id -notlike 'ARP\*' -and $_.Id -notlike 'MSIX\*' } | Where-Object {
                    $wn = Get-NormName $_.Name; $wn.Length -ge 3 -and ($wn -eq $an -or $an.StartsWith($wn + ' ') -or $wn.StartsWith($an + ' ')) })
        }
        if ($m.Count -gt 1) { $m2 = @($m | Where-Object { $_.Version -eq $a.Version }); if ($m2.Count -gt 0) { $m = $m2 } }
        $w = $m | Select-Object -First 1
        [pscustomobject]@{
            Name = $a.Name; Version = $a.Version; Publisher = $a.Publisher; ProductCode = $a.ProductCode; Scope = $a.Scope; Norm = (Get-NormName $a.Name); Uninstall = $a.Uninstall; Msi = $a.Msi; InstallDate = $a.InstallDate
            WgId = $(if ($w) { $w.Id } else { '' }); WgSource = $(if ($w) { $w.Source } else { '' }); WgAvailable = $(if ($w) { $w.Available } else { '' })
        }
    }
    Write-Log ([string]@($inv).Count + ' Programme gefunden, davon ' + @($inv | Where-Object { $_.WgSource }).Count + ' einem winget-Paket zugeordnet')
    return @($inv)
}

# Gleiche Version, auch wenn eine Seite mehr Stellen hat (4.8.1 = 4.8.1.610, 26.06 = 26.06.0)
function Test-VerMatch {
    param([string]$A, [string]$B)
    $pa = @([regex]::Matches($A, '\d+') | ForEach-Object { [long]$_.Value }); $pb = @([regex]::Matches($B, '\d+') | ForEach-Object { [long]$_.Value })
    if ($pa.Count -eq 0 -or $pb.Count -eq 0) { return $false }
    for ($i = 0; $i -lt [math]::Min($pa.Count, $pb.Count); $i++) { if ($pa[$i] -ne $pb[$i]) { return $false } }
    return $true
}

function Compare-Ver {
    param([string]$A, [string]$B)
    $pa = @([regex]::Matches($A, '\d+') | ForEach-Object { [long]$_.Value }); $pb = @([regex]::Matches($B, '\d+') | ForEach-Object { [long]$_.Value })
    for ($i = 0; $i -lt [math]::Max($pa.Count, $pb.Count); $i++) {
        $x = $(if ($i -lt $pa.Count) { $pa[$i] } else { 0 }); $y = $(if ($i -lt $pb.Count) { $pb[$i] } else { 0 })
        if ($x -ne $y) { return [math]::Sign($x - $y) }
    }
    return 0
}

# ---------------------------------------------------------------- winget-Tausch -----
# Sucht für Programme, die winget NICHT zuordnet, ein passendes winget-Paket.
# Programme, die normal installiert wurden, aber einem winget-Paket zugeordnet sind, aktualisiert winget ohnehin.
$script:WgSearchCache = @{}
function Find-WingetCandidate {
    param($Item)
    $q = $Item.Norm
    if ($q.Length -lt 3) { return $null }
    if (-not $script:WgSearchCache.ContainsKey($q)) {
        $search = {
            param([string]$term)
            $r = @()
            if ($script:WgModuleOk -eq $true) {
                try { $r = @(Find-WinGetPackage -Name $term -Source winget -MatchOption ContainsCaseInsensitive -ErrorAction Stop | ForEach-Object { [pscustomobject]@{ Name = [string]$_.Name; Id = [string]$_.Id; Version = [string]$_.Version } }) } catch { $r = @() }
            }
            if ($r.Count -eq 0) { $r = @(Get-WingetTable @('search', '--name', $term, '--source', 'winget', '--accept-source-agreements', '--disable-interactivity')) }
            return $r
        }
        $res = @(& $search $q)
        # Nichts gefunden: ohne erstes bzw. letztes Wort erneut ("GPL Ghostscript" -> "Ghostscript", "Specops Gpupdate x64" -> "Specops Gpupdate")
        $w = @($q -split ' ' | Where-Object { $_ })
        if ($res.Count -eq 0 -and $w.Count -ge 2) {
            foreach ($alt in @((($w | Select-Object -Skip 1) -join ' '), (($w | Select-Object -First ($w.Count - 1)) -join ' '))) {
                if ($alt.Length -ge 4 -and $alt -ne $q) { $res = @(& $search $alt); if ($res.Count -gt 0) { break } }
            }
        }
        $script:WgSearchCache[$q] = $res
    }
    $pub = (([string]$Item.Publisher).ToLowerInvariant() -replace '[^a-z0-9 ]', '' -split ' ')[0]
    # Installierte Version: aus DisplayVersion, bei Zusätzen wie "3.14-64" lieber aus dem Namen ("Python 3.14.4")
    $iv = ([regex]::Match([string]$Item.Version, '^\d+(\.\d+)*')).Value
    $nv = ([regex]::Match([string]$Item.Name, '\d+(\.\d+)+')).Value
    if ($nv -and (-not $iv -or [string]$Item.Version -match '[^\d\.]')) { $iv = $nv }
    $mm = { param([string]$v) (@([regex]::Matches($v, '\d+') | Select-Object -First 2 | ForEach-Object { $_.Value }) -join '.') }
    $ivMM = & $mm $iv
    $cands = @()
    foreach ($c in @($script:WgSearchCache[$q])) {
        if (-not $c.Id -or $c.Id.EndsWith([string][char]0x2026)) { continue }
        $cn = Get-NormName $c.Name
        $vendor = ($c.Id.Split('.')[0]).ToLowerInvariant()
        $score = 0
        if ($cn -eq $q) { $score = 3 }
        # Teiltreffer nur, wenn der installierte Name länger ist ("webex meetings" -> "webex"), nie umgekehrt
        # ("python" -> "python launcher" wäre ein anderes Produkt)
        elseif ($cn.Length -ge 3 -and ($q -eq $cn -or $q.StartsWith($cn + ' ') -or $q.EndsWith(' ' + $cn)) -and $pub -and $pub.Length -ge 3 -and ($vendor.Contains($pub) -or $pub.Contains($vendor))) { $score = 2 }
        if ($score -gt 0 -and $pub -and $pub.Length -ge 3 -and $vendor.Contains($pub)) { $score += 1 }
        if ($score -lt 2) { continue }
        # Nie auf eine ältere Version tauschen (z. B. Python 3.14 -> Paket Python.Python.3.0)
        if ($iv -and $c.Version -and (Compare-Ver ([string]$c.Version) $iv) -lt 0) { continue }
        $same = $(if ($ivMM -and (& $mm ([string]$c.Version)) -eq $ivMM) { 1 } else { 0 })
        # Pakete mit Version in der ID (Python.Python.3.13, Microsoft.DotNet.Runtime.8) nur bei gleicher Haupt-/Nebenversion
        if ($same -eq 0 -and $c.Id -match '\.\d+(\.\d+)?$') { continue }
        $cands += [pscustomobject]@{ C = $c; Score = $score; Same = $same }
    }
    if ($cands.Count -eq 0) { return $null }
    # Beste Übereinstimmung; bei Gleichstand gleiche Haupt-/Nebenversion (Python 3.14 -> Python.Python.3.14), dann kürzeste ID
    $pick = $cands | Sort-Object @{ e = { $_.Score }; Descending = $true }, @{ e = { $_.Same }; Descending = $true }, @{ e = { $_.C.Id.Length } } | Select-Object -First 1
    $best = $pick.C; $bestScore = $pick.Score
    return [pscustomobject]@{ Id = $best.Id; Name = $best.Name; Version = $best.Version; Sure = ($bestScore -ge 3) }
}

# Für den Tausch nur Programme, die winget nicht zuordnet - ohne Laufzeiten/Treiber, ohne Microsoft-Programme
# (Windows Update, Store, Edge) und ohne Edge-Web-Apps wie Copilot: deren Deinstallation verweigert Edge (Exitcode 19).
function Test-SwapEligible {
    param($Item)
    if ($Item.WgSource -or $Item.WgId -like 'MSIX\*' -or $Item.Name -match $script:InvSkip) { return $false }
    if ($Item.Publisher -match '^Microsoft') { return $false }
    if ([string]$Item.Uninstall -match '(?i)msedge|\\Edge\\Application|--uninstall-app-id|EdgeWebView') { return $false }
    return $true
}

function Get-WingetSwapList {
    param($Inv)
    $todo = @($Inv | Where-Object { Test-SwapEligible $_ })
    $out = @(); $n = 0
    foreach ($i in $todo) {
        $n++; Write-Host ("`r    winget-Suche " + $n + '/' + $todo.Count + ': ' + $i.Name.PadRight(50).Substring(0, 50)) -NoNewline
        $c = Find-WingetCandidate $i
        if (-not $c) { continue }
        # Paket schon installiert: Nebeninstallation nur, wenn ein ANDERER Eintrag es in neuerer Version hält.
        # Sonst ist es dieselbe Installation (Versionsangaben weichen ab, z. B. 4.8.1 / 4.8.1.610) - nichts zu tun.
        if (@($script:WgInstalledIds) -contains $c.Id) {
            $holder = @($Inv | Where-Object { $_.WgId -eq $c.Id -and $_.Name -ne $i.Name -and (Compare-Ver $_.Version $i.Version) -gt 0 })
            if ($holder.Count -gt 0) { $out += [pscustomobject]@{ Item = $i; Cand = $c; Dup = $true } }
            continue
        }
        $out += [pscustomobject]@{ Item = $i; Cand = $c; Dup = $false }
    }
    if ($todo.Count -gt 0) { Write-Host '' }
    return $out
}

# Alte Installation entfernen, winget-Version installieren (immer nach Rückfrage durch den Aufrufer).
function Invoke-WingetSwap {
    param($Item, $Cand, $Res)
    $pkg = [pscustomobject]@{ Name = $Item.Name; Id = $Item.WgId; Source = ''; ProductCode = $Item.ProductCode; Version = $Item.Version }
    $restart = @()
    if (-not (Request-ClosePackage $pkg $false 'tauschen' ([ref]$restart))) { $Res.Add('[nicht getauscht, läuft noch] ' + $Item.Name); return $false }
    $u = Invoke-WingetUninstall $pkg
    $ok = $false
    if ($u -eq '0x00000000' -or $script:WgReboot -contains $u) {
        Remove-VersionLeftovers $Item
        $ia = @('install', '--id', $Cand.Id, '--exact', '--source', 'winget', '--silent', '--accept-package-agreements', '--accept-source-agreements', '--disable-interactivity')
        $i = Get-WingetHex (Invoke-Winget $ia)
        if ($script:WgSkip -contains $i -or $i -eq '0x8A15002B') { Write-Log ('winget hält das Paket noch für installiert (' + $i + ') - Installation mit --force'); $i = Get-WingetHex (Invoke-Winget ($ia + @('--force'))) }
        if ($i -eq '0x00000000' -or $script:WgReboot -contains $i) {
            if ($script:WgReboot -contains $i -or $script:WgReboot -contains $u) { $script:NeedReboot = $true }
            $Res.Add('[getauscht] ' + $Item.Name + ' -> ' + $Cand.Id); Write-Log ('getauscht: jetzt ' + $Cand.Id + ' (wird künftig über winget aktualisiert)') Ok; $ok = $true
        }
        else {
            $Res.Add('[DEINSTALLIERT, winget-Installation fehlgeschlagen ' + $i + '] ' + $Item.Name + '  -> winget install --id ' + $Cand.Id + ' --exact')
            Write-Log ('Alte Version entfernt, winget-Installation fehlgeschlagen (' + $i + '). Von Hand: winget install --id ' + $Cand.Id + ' --exact') Err
        }
    }
    else { $Res.Add('[Fehler, Deinstallation ' + $u + '] ' + $Item.Name); Write-Log ('Deinstallation fehlgeschlagen (' + $u + ') - unverändert') Warn }
    if ($restart.Count -gt 0) { Start-AppsAgain $restart }
    return $ok
}

# Deinstallieren und per winget neu installieren - erst dieselbe Version, falls winget sie nicht hat die aktuelle.
function Invoke-WingetReinstall {
    param($Item, [string]$WgId, $Res)
    $pkg = [pscustomobject]@{ Name = $Item.Name; Id = $Item.WgId; Source = $Item.WgSource; ProductCode = $Item.ProductCode; Version = $Item.Version }
    $restart = @()
    if (-not (Request-ClosePackage $pkg $false 'neu installieren' ([ref]$restart))) { $Res.Add('[nicht neu installiert, läuft noch] ' + $Item.Name); return $false }
    $u = Invoke-WingetUninstall $pkg
    $ok = $false
    if ($u -eq '0x00000000' -or $script:WgReboot -contains $u) {
        $args0 = @('install', '--id', $WgId, '--exact', '--source', 'winget', '--silent', '--accept-package-agreements', '--accept-source-agreements', '--disable-interactivity')
        $v = ([regex]::Match([string]$Item.Version, '^\d+(\.\d+)*')).Value
        $i = 'keine'
        if ($v) {
            Write-Log ('installiere ' + $WgId + ' ' + $v + ' (gleiche Version)'); $i = Get-WingetHex (Invoke-Winget ($args0 + @('--version', $v)))
            if ($script:WgSkip -contains $i -or $i -eq '0x8A15002B') { $i = Get-WingetHex (Invoke-Winget ($args0 + @('--version', $v, '--force'))) }
        }
        if (-not ($i -eq '0x00000000' -or $script:WgReboot -contains $i)) {
            if ($v) { Write-Log ('Version ' + $v + ' bei winget nicht verfügbar oder fehlgeschlagen (' + $i + ') - installiere die aktuelle') }
            $i = Get-WingetHex (Invoke-Winget $args0)
            if ($script:WgSkip -contains $i -or $i -eq '0x8A15002B') { Write-Log ('winget hält das Paket noch für installiert (' + $i + ') - Installation mit --force'); $i = Get-WingetHex (Invoke-Winget ($args0 + @('--force'))) }
        }
        if ($i -eq '0x00000000' -or $script:WgReboot -contains $i) {
            if ($script:WgReboot -contains $i -or $script:WgReboot -contains $u) { $script:NeedReboot = $true }
            $Res.Add('[neu installiert] ' + $Item.Name + ' -> ' + $WgId); Write-Log ('neu installiert über winget: ' + $WgId) Ok; $ok = $true
        }
        else {
            $Res.Add('[DEINSTALLIERT, Installation fehlgeschlagen ' + $i + '] ' + $Item.Name + '  -> winget install --id ' + $WgId + ' --exact')
            Write-Log ('Deinstalliert, aber Installation fehlgeschlagen (' + $i + '). Von Hand: winget install --id ' + $WgId + ' --exact') Err
        }
    }
    else { $Res.Add('[Fehler, Deinstallation ' + $u + '] ' + $Item.Name); Write-Log ('Deinstallation fehlgeschlagen (' + $u + ') - unverändert') Warn }
    if ($restart.Count -gt 0) { Start-AppsAgain $restart }
    return $ok
}

# ---------------------------------------------------------- Installationsübersicht -----
# Je Programm: winget ja/nein. "ja" = winget erkennt das Programm und kann es aktualisieren - egal, ob es ursprünglich
# über winget oder mit einem normalen Installer installiert wurde. WIE es ursprünglich installiert wurde, speichert
# Windows nicht; angezeigt werden deshalb die belastbaren Merkmale: Zuordnung, Quelle, Installer-Typ, Bereich, Datum.
function Invoke-InstallOverview {
    $inv = @(Get-SoftwareInventory)
    $rows = [System.Collections.Generic.List[object]]::new()
    foreach ($i in $inv) {
        $typ = $(if ($i.Msi) { 'MSI' } elseif ($i.Uninstall -match '(?i)unins\d{3}\.exe') { 'Inno' } elseif ($i.Uninstall -match '(?i)uninst(all)?\.exe|nsis') { 'EXE/NSIS' } elseif ($i.Uninstall) { 'EXE' } else { '-' })
        $rows.Add([pscustomobject]@{
                Programm = $i.Name; Version = $i.Version; Winget = $(if ($i.WgSource) { 'ja' } else { 'nein' }); Quelle = $(if ($i.WgSource) { $i.WgSource } else { '' })
                ID = $(if ($i.WgSource) { $i.WgId } else { '' }); Update = $(if ($i.WgAvailable) { $i.WgAvailable } else { '' }); Typ = $typ; Bereich = $i.Scope
                Installiert = $i.InstallDate; Hersteller = $i.Publisher
            })
    }
    # Store-/MSIX-Pakete, die winget einer Quelle zuordnet, aber ohne Deinstallationseintrag (z. B. aus dem Store)
    foreach ($w in @($script:WgInstalledRows)) {
        if (-not $w.Source -or $w.Id -like 'ARP\*') { continue }
        if (@($inv | Where-Object { $_.WgId -eq $w.Id }).Count -gt 0) { continue }
        if ($w.Id -like 'MSIX\*') { continue }
        $rows.Add([pscustomobject]@{ Programm = $w.Name; Version = $w.Version; Winget = 'ja'; Quelle = $w.Source; ID = $w.Id; Update = $w.Available; Typ = 'Store/MSIX'; Bereich = 'Benutzer'; Installiert = ''; Hersteller = '' })
    }
    $ja = @($rows | Where-Object { $_.Winget -eq 'ja' }); $nein = @($rows | Where-Object { $_.Winget -eq 'nein' })
    Write-Log ('Installierte Programme: ' + $rows.Count + '   winget ja: ' + $ja.Count + '   winget nein: ' + $nein.Count + '   Updates verfügbar: ' + @($rows | Where-Object { $_.Update }).Count) Head
    Write-Log '"winget ja" = winget erkennt das Programm und aktualisiert es (Menü 6 -> U), unabhängig davon, wie es ursprünglich installiert wurde.'
    Write-Log '"winget nein" = nur über den Hersteller aktualisierbar; ob es ein passendes winget-Paket gibt, zeigt Menü 6 -> T.'
    $w1 = 44; $w2 = 18
    $hdr = '  ' + 'Programm'.PadRight($w1) + 'Version'.PadRight($w2) + 'winget'.PadRight(8) + 'Typ'.PadRight(11) + 'Bereich'.PadRight(10) + 'Inst.'.PadRight(12) + 'Quelle / ID / Update'
    foreach ($grp in @(@{ T = 'winget: ja'; L = $ja }, @{ T = 'winget: nein'; L = $nein })) {
        Write-Log ($grp.T + ' (' + @($grp.L).Count + ')') Head
        Write-Host $hdr -ForegroundColor DarkGray
        foreach ($r in @($grp.L | Sort-Object Programm)) {
            $n = [string]$r.Programm; if ($n.Length -gt $w1 - 2) { $n = $n.Substring(0, $w1 - 3) + [char]0x2026 }
            $v = [string]$r.Version; if ($v.Length -gt $w2 - 2) { $v = $v.Substring(0, $w2 - 3) + [char]0x2026 }
            $tail = $(if ($r.Winget -eq 'ja') { $r.Quelle + '  ' + $r.ID + $(if ($r.Update) { '  -> ' + $r.Update } else { '' }) } else { [string]$r.Hersteller })
            Write-Log ($n.PadRight($w1) + $v.PadRight($w2) + ([string]$r.Winget).PadRight(8) + ([string]$r.Typ).PadRight(11) + ([string]$r.Bereich).PadRight(10) + ([string]$r.Installiert).PadRight(12) + $tail) $(if ($r.Update) { 'Warn' } elseif ($r.Winget -eq 'ja') { 'Ok' } else { 'Info' })
        }
    }
    $base = Join-Path (Get-OutDir) ('Programme_winget_' + $env:COMPUTERNAME)
    $rows | Sort-Object Winget, Programm | Export-Csv -LiteralPath ($base + '.csv') -NoTypeInformation -Delimiter ';' -Encoding $(if ($PSVersionTable.PSVersion.Major -ge 7) { 'utf8BOM' } else { 'UTF8' })
    Write-Log ('Liste gespeichert: ' + $base + '.csv') Ok
}

function Invoke-WingetSwapCheck {
    $inv = @(Get-SoftwareInventory)
    if ($script:User.Other) { Write-Log ('Hinweis: läuft unter einem anderen Konto - nur für ' + $script:User.Name + ' installierte Programme fehlen in winget list.') Warn }
    $rep = New-Object System.Collections.Generic.List[string]
    $known = @($inv | Where-Object { $_.WgSource })
    Write-Log ('Bereits über winget aktualisierbar (auch wenn normal installiert): ' + $known.Count + ' Programme') Ok
    Write-Log 'Suche winget-Pakete für die übrigen Programme (kann einige Minuten dauern) ...'
    $swap = @(Get-WingetSwapList $inv)
    $none = @($inv | Where-Object { Test-SwapEligible $_ } | Where-Object { $n = $_.Name; -not ($swap | Where-Object { $_.Item.Name -eq $n }) })
    $ms = @($inv | Where-Object { -not $_.WgSource -and $_.WgId -notlike 'MSIX\*' -and $_.Name -notmatch $script:InvSkip -and -not (Test-SwapEligible $_) })
    $rt = @($inv | Where-Object { -not $_.WgSource -and $_.WgId -notlike 'MSIX\*' -and $_.Name -match $script:InvSkip })
    $other = @($inv | Where-Object { -not $_.WgSource -and $_.WgId -like 'MSIX\*' })
    # Abgleich: jeder Deinstallationseintrag landet in genau einer Gruppe
    $nSwap = @($swap | Where-Object { -not $_.Dup }).Count; $nDup = @($swap | Where-Object { $_.Dup }).Count
    Write-Log ('Abgleich mit "Installierte Apps" (Programme mit Deinstallationseintrag): ' + $inv.Count + ' gesamt') Head
    $sum = @(
        ('  winget-verwaltet (6 -> U, Liste: 6 -> V) ............ ' + $known.Count),
        ('  tauschbar ............................................ ' + $nSwap),
        ('  ältere Nebeninstallationen ........................... ' + $nDup),
        ('  nicht in winget gefunden ............................. ' + $none.Count),
        ('  Microsoft / Edge-Web-Apps (nicht angeboten) .......... ' + $ms.Count),
        ('  Laufzeiten, Treiber, SDKs, Sprachpakete (nicht angeb.) ' + $rt.Count))
    if ($other.Count) { $sum += ('  sonstige (MSIX ohne Quelle) .......................... ' + $other.Count) }
    foreach ($l in $sum) { Write-Log $l }
    Write-Log 'Nicht enthalten: Store-Apps ohne Deinstallationseintrag (stehen in 6 -> V) und Systemkomponenten, die Windows selbst ausblendet.'
    $rep.Add('Abgleich: ' + $inv.Count + ' Programme mit Deinstallationseintrag'); foreach ($l in $sum) { $rep.Add($l) }; $rep.Add('')
    if ($ms.Count -gt 0) { Write-Log ('Nicht zum Tausch angeboten (Microsoft/Edge-Web-App, Aktualisierung über Windows Update, Store bzw. Edge): ' + (($ms | ForEach-Object { $_.Name }) -join ', ')) }
    if ($rt.Count -gt 0) { Write-Log ('Nicht zum Tausch angeboten (Laufzeiten, Treiber, SDKs, Sprachpakete): ' + (($rt | ForEach-Object { $_.Name }) -join ', ')) }
    Write-Log 'Tauschbar: normal installiert, winget kennt ein passendes Paket' Head
    $rep.Add('Tauschbar (normal installiert, winget-Paket vorhanden):')
    if (@($swap | Where-Object { -not $_.Dup }).Count -eq 0) { Write-Log 'keine' Ok; $rep.Add('  keine') }
    foreach ($s in @($swap | Where-Object { -not $_.Dup })) {
        $l = ('  ' + $s.Item.Name + '  ' + $s.Item.Version + '  ->  ' + $s.Cand.Id + '  ' + $s.Cand.Version + '  [' + $(if ($s.Cand.Sure) { 'sicher' } else { 'wahrscheinlich' }) + ']')
        Write-Log $l; $rep.Add($l)
    }
    $dups = @($swap | Where-Object { $_.Dup })
    if ($dups.Count -gt 0) {
        Write-Log 'Ältere Nebeninstallationen (das winget-Paket ist bereits installiert - nur entfernen)' Head
        $rep.Add(''); $rep.Add('Ältere Nebeninstallationen (winget-Paket bereits installiert):')
        foreach ($s in $dups) { $l = '  ' + $s.Item.Name + '  ' + $s.Item.Version + '  (installiert: ' + $s.Cand.Id + ')'; Write-Log $l; $rep.Add($l) }
    }
    Write-Log 'Nicht in winget gefunden (von Hand aktualisieren)' Head
    $rep.Add(''); $rep.Add('Nicht in winget gefunden:')
    foreach ($x in $none) { $l = '  ' + $x.Name + '  ' + $x.Version + $(if ($x.Publisher) { '  (' + $x.Publisher + ')' } else { '' }); Write-Log $l; $rep.Add($l) }
    $rep.Add(''); $rep.Add('Nicht angeboten - Microsoft/Edge-Web-Apps:'); foreach ($x in $ms) { $rep.Add('  ' + $x.Name + '  ' + $x.Version) }
    $rep.Add(''); $rep.Add('Nicht angeboten - Laufzeiten, Treiber, SDKs, Sprachpakete:'); foreach ($x in $rt) { $rep.Add('  ' + $x.Name + '  ' + $x.Version) }
    $rep.Add(''); $rep.Add('winget-verwaltet:'); foreach ($x in $known) { $rep.Add('  ' + $x.Name + '  ' + $x.Version + '  ' + $x.WgId) }
    $file = Join-Path (Get-OutDir) ('winget_Tausch_' + $env:COMPUTERNAME + '.txt')
    Set-Content -LiteralPath $file -Value $rep -Encoding UTF8
    Write-Log ('Bericht gespeichert: ' + $file) Ok
    if ($swap.Count -eq 0) { return }
    $res = New-Object System.Collections.Generic.List[string]
    foreach ($s in $swap) {
        if ($s.Dup) {
            if (Confirm-Ask ('    Ältere Nebeninstallation ' + $s.Item.Name + ' ' + $s.Item.Version + ' deinstallieren? (' + $s.Cand.Id + ' bleibt installiert)')) {
                $u = Invoke-WingetUninstall ([pscustomobject]@{ Name = $s.Item.Name; Id = $s.Item.WgId; Source = ''; ProductCode = $s.Item.ProductCode; Version = $s.Item.Version; Strict = $true })
                if ($u -eq '0x00000000' -or $script:WgReboot -contains $u) { $res.Add('[ältere Version entfernt] ' + $s.Item.Name); Write-Log 'deinstalliert' Ok; Remove-VersionLeftovers $s.Item } else { $res.Add('[Fehler, Deinstallation ' + $u + '] ' + $s.Item.Name) }
            }
        }
        elseif (Confirm-Ask ('    ' + $s.Item.Name + ' ' + $s.Item.Version + ' deinstallieren und als winget-Paket ' + $s.Cand.Id + ' ' + $s.Cand.Version + ' neu installieren? Einstellungen bleiben meist erhalten, Lizenzen/Anpassungen können verloren gehen.')) {
            [void](Invoke-WingetSwap $s.Item $s.Cand $res)
        }
    }
    if ($res.Count -gt 0) { Write-Log 'Tausch-Ergebnis' Head; foreach ($r in $res) { Write-Log $r $(if ($r -match '^\[(getauscht|ältere)') { 'Ok' } else { 'Warn' }) }; Add-Content -LiteralPath $file -Value (@('', 'Ergebnis:') + $res) -Encoding UTF8 }
}

# ----------------------------------------------------------- Schwachstellen-Scan -----
# Quellen (frei nutzbar):
#   NVD (NIST) CVE-API 2.0      - Zuordnung Programm -> CPE, CVEs je Version, CVSS   (optional API-Key: Einstellungen\Schwachstellen\nvd_apikey.txt)
#   CVE.org cvelistV5 (GitHub)  - CVSS der CNA und von CISA (Vulnrichment/SSVC), wenn die NVD noch nicht bewertet hat
#   FIRST EPSS                  - Wahrscheinlichkeit einer Ausnutzung in den nächsten 30 Tagen
#   CISA KEV (+ GitHub-Spiegel) - aktiv ausgenutzte Schwachstellen, Ransomware-Nutzung
# Zwischenspeicher: Einstellungen\Schwachstellen (CPE-Zuordnung dauerhaft, CVE-Abfragen/EPSS/KEV einen Tag).
$script:NvdLast = [datetime]::MinValue
$script:NvdKey = ''
# Bekannte Zuordnungen (Name-Muster -> Hersteller:Produkt in der NVD). Eigene in cpe_zuordnung.json, "-" = nicht prüfen.
$script:CpeKnown = [ordered]@{
    '^7-Zip' = '7-zip:7-zip'; '^Notepad\+\+' = 'notepad-plus-plus:notepad\+\+'; '^VLC media player' = 'videolan:vlc_media_player'
    '^Google Chrome' = 'google:chrome'; '^Mozilla Firefox' = 'mozilla:firefox'; '^Mozilla Thunderbird' = 'mozilla:thunderbird'
    '^Brave' = 'brave:brave'; '^Opera Stable|^Opera \d' = 'opera:opera_browser'; '^Vivaldi' = 'vivaldi:vivaldi'
    '^WinSCP' = 'winscp:winscp'; '^PuTTY' = 'putty:putty'; '^FileZilla' = 'filezilla-project:filezilla_client'; '^WinRAR' = 'rarlab:winrar'
    '^KeePass Password Safe' = 'keepass:keepass'; '^KeePassXC' = 'keepassxc:keepassxc'; '^Wireshark' = 'wireshark:wireshark'
    '^Git( version|$| \d)' = 'git-scm:git'; '^Python \d' = 'python:python'; '^Node\.js' = 'nodejs:node.js'
    '^(OpenSSL|Win64 OpenSSL|Win32 OpenSSL)' = 'openssl:openssl'; '^Zoom' = 'zoom:meetings'; '^TeamViewer' = 'teamviewer:teamviewer'
    '^AnyDesk' = 'anydesk:anydesk'; '^Foxit PDF Reader|^Foxit Reader' = 'foxit:pdf_reader'; '^Adobe Acrobat' = 'adobe:acrobat_reader_dc'
    '^LibreOffice' = 'libreoffice:libreoffice'; '^GIMP' = 'gimp:gimp'; '^Audacity' = 'audacityteam:audacity'; '^OBS Studio' = 'obsproject:obs_studio'
    '^Docker Desktop' = 'docker:desktop'; '^Oracle VirtualBox|^Oracle VM VirtualBox' = 'oracle:vm_virtualbox'; '^VMware Workstation' = 'vmware:workstation'
    '^Microsoft Edge$' = 'microsoft:edge_chromium'; '^Microsoft Visual Studio Code' = 'microsoft:visual_studio_code'; '^PowerShell 7' = 'microsoft:powershell'
    '^Steam$' = 'valvesoftware:steam_client'; '^NVIDIA GeForce Experience' = 'nvidia:geforce_experience'; '^NVIDIA App' = 'nvidia:app'
    '^Greenshot' = 'getgreenshot:greenshot'; '^Notepad3' = 'rizonesoft:notepad3'; '^IrfanView' = 'irfanview:irfanview'; '^HeidiSQL' = 'heidisql:heidisql'
    '^Cisco Webex Meetings' = 'cisco:webex_meetings'; '^Webex$|^Cisco Webex$|^Webex App' = 'cisco:webex_app'; '^Citrix Workspace' = 'citrix:workspace'; '^FortiClient' = 'fortinet:forticlient'
    '^OpenVPN' = 'openvpn:openvpn'; '^WireGuard' = 'wireguard:wireguard'; '^Java \d|^Java\(TM\)' = 'oracle:jre'; '^Eclipse Temurin|^Adoptium' = 'eclipse:temurin'
    '^Apache Tomcat' = 'apache:tomcat'; '^PostgreSQL' = 'postgresql:postgresql'; '^MySQL Server' = 'oracle:mysql'; '^MariaDB' = 'mariadb:mariadb'
}

function Initialize-VulnNet {
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        [Net.WebRequest]::DefaultWebProxy.Credentials = [Net.CredentialCache]::DefaultNetworkCredentials
    }
    catch { }
    New-Item -ItemType Directory -Path $script:VulnDir -Force | Out-Null
    $kf = Join-Path $script:VulnDir 'nvd_apikey.txt'
    $kd = Join-Path $script:VulnDir 'nvd_apikey.dpapi'
    $script:NvdKey = ''
    if (Test-Path -LiteralPath $kf) {
        # Klartext-Key übernehmen, verschlüsselt ablegen (DPAPI, nur dieses Konto) und die Klartextdatei löschen
        try {
            $raw = [string](Get-Content -LiteralPath $kf -Raw -ErrorAction Stop)
            $mk = [regex]::Match($raw, '[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{12}')
            $script:NvdKey = $(if ($mk.Success) { $mk.Value } else { $raw.Trim() })
            if ($script:NvdKey) {
                Set-Content -LiteralPath $kd -Value @((Protect-Secret $script:NvdKey), ('Konto: ' + $env:USERDOMAIN + '\' + $env:USERNAME), ('Verschlüsselt: ' + (Get-Date -Format 'dd.MM.yyyy HH:mm'))) -Encoding UTF8 -ErrorAction Stop
                Remove-Item -LiteralPath $kf -Force -ErrorAction Stop
                Write-Log ('NVD-API-Key verschlüsselt gespeichert (DPAPI, nur ' + $env:USERDOMAIN + '\' + $env:USERNAME + '), Klartextdatei gelöscht') Ok
            }
            else { Write-Log 'nvd_apikey.txt ist leer - Abfrage ohne Key' Warn }
        }
        catch { Write-Log ('NVD-API-Key: ' + $_.Exception.Message) Warn }
    }
    elseif (Test-Path -LiteralPath $kd) {
        $kl = @(Get-Content -LiteralPath $kd -Encoding UTF8 -ErrorAction SilentlyContinue)
        try { $script:NvdKey = Unprotect-Secret ([string]$kl[0]).Trim() }
        catch { Write-Log ('NVD-API-Key ist für ein anderes Konto verschlüsselt (' + (([string]($kl | Where-Object { $_ -like 'Konto:*' } | Select-Object -First 1)) -replace '^Konto:\s*', '') + ') - Abfrage ohne Key. Für dieses Konto: Key erneut als nvd_apikey.txt ablegen.') Warn }
    }
    if ($script:NvdKey) { Write-Log ('NVD-API-Key aktiv (' + $script:NvdKey.Substring(0, [math]::Min(4, $script:NvdKey.Length)) + '...) - schnelle Abfrage') Ok }
    $of = Join-Path $script:VulnDir 'cpe_zuordnung.json'
    if (-not (Test-Path -LiteralPath $of)) {
        $tpl = [ordered]@{ '_Hinweis' = 'Eigene Zuordnungen: "Name-Muster (Regex)": "hersteller:produkt" wie in der NVD (nvd.nist.gov/products/cpe/search), oder "-" = nicht prüfen. Gilt vor der automatischen Suche.'; '^Beispielprogramm' = '-' }
        Set-Content -LiteralPath $of -Value ($tpl | ConvertTo-Json) -Encoding UTF8
    }
}

# Datei-Zwischenspeicher: liefert gespeicherte Daten, solange jünger als MaxAge.
function Get-Cache {
    param([string]$Name, [TimeSpan]$MaxAge)
    $f = Join-Path $script:VulnDir $Name
    if ((Test-Path -LiteralPath $f) -and ((Get-Date) - (Get-Item -LiteralPath $f).LastWriteTime) -lt $MaxAge) {
        try { return (Get-Content -LiteralPath $f -Raw -Encoding UTF8 | ConvertFrom-Json) } catch { }
    }
    return $null
}
function Set-Cache { param([string]$Name, $Data) try { Set-Content -LiteralPath (Join-Path $script:VulnDir $Name) -Value ($Data | ConvertTo-Json -Depth 6 -Compress) -Encoding UTF8 } catch { } }
function Get-SafeName { param([string]$s) return ($s -replace '[^\w\.\-]', '_') }

# NVD-Abfrage mit Wartezeit (ohne Key 5 Anfragen/30 s, mit Key 50) und Wiederholung bei Drosselung.
$script:NvdOffline = $false
function Invoke-Nvd {
    param([string]$Uri)
    if ($script:NvdOffline) { throw 'NVD nicht erreichbar (in diesem Lauf übersprungen)' }
    $gap = $(if ($script:NvdKey) { 0.7 } else { 6.5 })
    $wait = $gap - ((Get-Date) - $script:NvdLast).TotalSeconds
    if ($wait -gt 0) { Start-Sleep -Milliseconds ([int]($wait * 1000)) }
    $h = @{}; if ($script:NvdKey) { $h['apiKey'] = $script:NvdKey }
    for ($t = 1; $t -le 3; $t++) {
        try { $script:NvdLast = Get-Date; return (Invoke-RestMethod -Uri $Uri -Headers $h -TimeoutSec 60 -UseBasicParsing -ErrorAction Stop) }
        catch {
            $code = 0; try { $code = [int]$_.Exception.Response.StatusCode } catch { }
            if (($code -eq 403 -or $code -eq 429 -or $code -eq 503 -or $code -eq 0) -and $t -lt 3) { Start-Sleep -Seconds (15 * $t); continue }
            if ($code -eq 0) { $script:NvdOffline = $true; Write-Host ''; Write-Log ('NVD nicht erreichbar (' + $_.Exception.Message + ') - Proxy/Firewall prüfen; verwende nur gespeicherte Daten') Warn }
            throw
        }
    }
}

# Programm -> NVD-CPE (hersteller:produkt): eigene Zuordnung, bekannte Liste, sonst Suche in der NVD (Ergebnis dauerhaft gemerkt).
function Get-CpeForItem {
    param($Item, $Map, $Own)
    foreach ($k in $Own.Keys) { if ($k -ne '_Hinweis' -and $Item.Name -match $k) { return $(if ($Own[$k] -eq '-') { '' } else { $Own[$k] }) } }
    foreach ($k in $script:CpeKnown.Keys) { if ($Item.Name -match $k) { return $script:CpeKnown[$k] } }
    if ($Item.Name -match $script:InvSkip -or $Item.Publisher -match '^Microsoft' -or $Item.Norm.Length -lt 3) { return '' }
    if ($Map.ContainsKey($Item.Norm)) { return [string]$Map[$Item.Norm] }
    $cpe = ''
    try {
        $r = Invoke-Nvd ('https://services.nvd.nist.gov/rest/json/cpes/2.0?resultsPerPage=200&keywordSearch=' + [uri]::EscapeDataString($Item.Norm))
        $pub = (([string]$Item.Publisher).ToLowerInvariant() -replace '[^a-z0-9 ]', '' -split ' ')[0]
        $words = @($Item.Norm -split ' ' | Where-Object { $_.Length -ge 2 })
        $best = ''; $bestScore = 0
        $seen = @{}
        foreach ($p in @($r.products)) {
            $parts = ([string]$p.cpe.cpeName) -split '(?<!\\):'
            if ($parts.Count -lt 6 -or $parts[2] -ne 'a') { continue }
            $vp = $parts[3] + ':' + $parts[4]
            if ($seen.ContainsKey($vp)) { continue }; $seen[$vp] = 1
            $prod = (($parts[4] -replace '\\', '') -replace '_', ' ').ToLowerInvariant()
            $vend = ($parts[3] -replace '\\', '').ToLowerInvariant()
            $score = 0
            if ($prod -eq $Item.Norm) { $score = 3 }
            elseif (($vend + ' ' + $prod) -eq $Item.Norm -or $prod -eq (($words | Where-Object { $_ -ne $vend }) -join ' ')) { $score = 3 }
            elseif ($words.Count -gt 0 -and ($prod -split ' ' | Where-Object { $words -contains $_ }).Count -eq @($prod -split ' ').Count) { $score = 1 }
            if ($pub -and $pub.Length -ge 3 -and ($vend.Contains($pub) -or $pub.Contains($vend))) { $score += 1 }
            if ($score -gt $bestScore) { $bestScore = $score; $best = $vp }
        }
        if ($bestScore -ge 3) { $cpe = $best }
    }
    catch { Write-Log ('NVD-Suche für ' + $Item.Name + ' fehlgeschlagen: ' + $_.Exception.Message) Warn; return '' }
    $Map[$Item.Norm] = $cpe
    return $cpe
}

function Get-CvssFromNvd {
    param($Metrics)
    $best = 0.0; $ver = ''
    foreach ($n in 'cvssMetricV40', 'cvssMetricV31', 'cvssMetricV30') {
        foreach ($m in @($Metrics.$n)) { if ($m -and [double]$m.cvssData.baseScore -gt $best) { $best = [double]$m.cvssData.baseScore; $ver = $n -replace 'cvssMetricV(\d)(\d)', '$1.$2' } }
    }
    if ($best -eq 0) { foreach ($m in @($Metrics.cvssMetricV2)) { if ($m -and [double]$m.cvssData.baseScore -gt $best) { $best = [double]$m.cvssData.baseScore; $ver = '2.0' } } }
    return @($best, $ver)
}

# Prüft in den NVD-Konfigurationen, ob DIESES Produkt in DIESER Version als verwundbar eingetragen ist.
# Die NVD-Abfrage liefert auch CVEs, in denen das Produkt nur Umgebung ist ("läuft mit OpenSSL", vulnerable=false),
# z. B. CVE-2019-0190 (Apache mod_ssl). Rückgabe: 'ja', 'alle' (NVD nennt keine Versionen) oder $null.
function Test-CveAffects {
    param($Cve, [string]$Cpe, [string]$Version)
    $res = $null
    foreach ($cfg in @($Cve.configurations)) {
        foreach ($node in @($cfg.nodes)) {
            foreach ($m in @($node.cpeMatch)) {
                if (-not $m -or -not $m.vulnerable) { continue }
                $parts = ([string]$m.criteria) -split '(?<!\\):'
                if ($parts.Count -lt 6 -or ($parts[3] + ':' + $parts[4]) -ne $Cpe) { continue }
                $cv = $parts[5]
                $hasRange = ($m.versionStartIncluding -or $m.versionStartExcluding -or $m.versionEndIncluding -or $m.versionEndExcluding)
                if ($cv -ne '*' -and $cv -ne '-') { if ((Compare-Ver $cv $Version) -eq 0 -or (Test-VerMatch $cv $Version)) { return 'ja' } else { continue } }
                if (-not $hasRange) { $res = 'alle'; continue }
                $ok = $true
                if ($m.versionStartIncluding -and (Compare-Ver $Version ([string]$m.versionStartIncluding)) -lt 0) { $ok = $false }
                if ($m.versionStartExcluding -and (Compare-Ver $Version ([string]$m.versionStartExcluding)) -le 0) { $ok = $false }
                if ($m.versionEndIncluding -and (Compare-Ver $Version ([string]$m.versionEndIncluding)) -gt 0) { $ok = $false }
                if ($m.versionEndExcluding -and (Compare-Ver $Version ([string]$m.versionEndExcluding)) -ge 0) { $ok = $false }
                if ($ok) { return 'ja' }
            }
        }
    }
    return $res
}

# CVEs für hersteller:produkt in genau dieser Version (NVD prüft die Versionsbereiche, Test-CveAffects die Rolle).
function Get-NvdCves {
    param([string]$Cpe, [string]$Version)
    $cn = 'cve2_' + (Get-SafeName ($Cpe + '_' + $Version)) + '.json'
    $c = Get-Cache $cn ([TimeSpan]::FromHours(20))
    if ($c -and $c.PSObject.Properties['Items']) { return @($c.Items | Where-Object { $_ }) }
    $v = [uri]::EscapeDataString($Version)
    $uri = 'https://services.nvd.nist.gov/rest/json/cves/2.0?noRejected&resultsPerPage=2000&virtualMatchString=' + [uri]::EscapeDataString('cpe:2.3:a:' + $Cpe) +
        '&versionStart=' + $v + '&versionStartType=including&versionEnd=' + $v + '&versionEndType=including'
    $r = Invoke-Nvd $uri
    $list = @(foreach ($x in @($r.vulnerabilities)) {
            $hit = Test-CveAffects $x.cve $Cpe $Version
            if (-not $hit) { continue }
            $cv = Get-CvssFromNvd $x.cve.metrics
            $d = @($x.cve.descriptions | Where-Object { $_.lang -eq 'en' } | Select-Object -First 1).value
            [pscustomobject]@{ Id = [string]$x.cve.id; Cvss = $cv[0]; CvssVer = $cv[1]; Status = [string]$x.cve.vulnStatus; Text = ([string]$d -replace '\s+', ' '); AllVer = ($hit -eq 'alle') }
        })
    Set-Cache $cn ([pscustomobject]@{ Items = $list })
    return $list
}

# Fehlende CVSS (NVD-Rückstau) und SSVC-Ausnutzung aus dem CVE-Datensatz (CNA + CISA ADP) bei CVE.org/GitHub.
function Get-CveOrgInfo {
    param([string]$Id)
    $cn = 'cveorg_' + $Id + '.json'
    $c = Get-Cache $cn ([TimeSpan]::FromDays(7))
    if ($null -ne $c) { return $c }
    $o = [pscustomobject]@{ Cvss = 0.0; Ssvc = '' }
    if ($Id -match '^CVE-(\d{4})-(\d+)$') {
        $bucket = [string]([math]::Floor([int]$Matches[2] / 1000)) + 'xxx'
        try {
            $j = Invoke-RestMethod -Uri ('https://raw.githubusercontent.com/CVEProject/cvelistV5/main/cves/' + $Matches[1] + '/' + $bucket + '/' + $Id + '.json') -TimeoutSec 30 -UseBasicParsing -ErrorAction Stop
            $conts = @($j.containers.cna) + @($j.containers.adp)
            foreach ($ct in $conts) {
                foreach ($m in @($ct.metrics)) {
                    foreach ($n in 'cvssV4_0', 'cvssV3_1', 'cvssV3_0') { if ($m.$n -and [double]$m.$n.baseScore -gt $o.Cvss) { $o.Cvss = [double]$m.$n.baseScore } }
                    if ($m.other -and $m.other.type -eq 'ssvc') { foreach ($op in @($m.other.content.options)) { if ($op.Exploitation) { $o.Ssvc = [string]$op.Exploitation } } }
                }
            }
        }
        catch { }
    }
    Set-Cache $cn $o
    return $o
}

# CISA KEV: offizielle Datei, sonst Spiegel auf GitHub. Ergebnis: CVE -> Ransomware-Kennzeichen.
function Get-KevMap {
    $c = Get-Cache 'kev.json' ([TimeSpan]::FromHours(20))
    if ($null -eq $c) {
        foreach ($u in 'https://www.cisa.gov/sites/default/files/feeds/known_exploited_vulnerabilities.json', 'https://raw.githubusercontent.com/cisagov/kev-data/develop/known_exploited_vulnerabilities.json') {
            try {
                $j = Invoke-RestMethod -Uri $u -TimeoutSec 60 -UseBasicParsing -ErrorAction Stop
                $c = @($j.vulnerabilities | Where-Object { $_.cveID } | ForEach-Object { [pscustomobject]@{ Id = [string]$_.cveID; Ransom = [string]$_.knownRansomwareCampaignUse } })
                if ($c.Count -gt 100) { Set-Cache 'kev.json' $c; break }
            }
            catch { }
        }
    }
    $m = @{}
    foreach ($x in @($c)) { if ($x.Id) { $m[$x.Id] = $x.Ransom } }
    if ($m.Count -eq 0) { Write-Log 'CISA-KEV-Liste nicht abrufbar - Spalte "ausgenutzt" bleibt leer' Warn }
    return $m
}

# FIRST EPSS für viele CVEs (gebündelt, 80 je Anfrage). Ergebnis: CVE -> Wahrscheinlichkeit 0..1
function Get-EpssMap {
    param([string[]]$Ids)
    $cn = 'epss_' + (Get-Date -Format 'yyyyMMdd') + '.json'
    $m = @{}
    $c = Get-Cache $cn ([TimeSpan]::FromDays(1))
    if ($c) { foreach ($p in $c.PSObject.Properties) { $m[$p.Name] = [double]$p.Value } }
    $need = @($Ids | Where-Object { -not $m.ContainsKey($_) } | Select-Object -Unique)
    for ($i = 0; $i -lt $need.Count; $i += 80) {
        $chunk = $need[$i..([math]::Min($i + 79, $need.Count - 1))]
        try {
            $r = Invoke-RestMethod -Uri ('https://api.first.org/data/v1/epss?cve=' + ($chunk -join ',')) -TimeoutSec 60 -UseBasicParsing -ErrorAction Stop
            foreach ($d in @($r.data)) { $m[[string]$d.cve] = [double]::Parse([string]$d.epss, [Globalization.CultureInfo]::InvariantCulture) }
            foreach ($x in $chunk) { if (-not $m.ContainsKey($x)) { $m[$x] = 0.0 } }
        }
        catch { Write-Log ('EPSS nicht abrufbar: ' + $_.Exception.Message) Warn; break }
    }
    Set-Cache $cn ([pscustomobject]$m)
    return $m
}

function Invoke-VulnScan {
    param([switch]$ReportOnly)
    Initialize-VulnNet
    if (-not $script:NvdKey) { Write-Log ('Ohne NVD-API-Key dauert der erste Lauf länger (5 Anfragen je 30 s). Kostenloser Key: nvd.nist.gov/developers/request-an-api-key -> in ' + (Join-Path $script:VulnDir 'nvd_apikey.txt') + ' speichern.') }
    $inv = @(Get-SoftwareInventory)
    $own = @{}
    try { $j = Get-Content -LiteralPath (Join-Path $script:VulnDir 'cpe_zuordnung.json') -Raw -Encoding UTF8 -ErrorAction Stop | ConvertFrom-Json; foreach ($p in $j.PSObject.Properties) { $own[$p.Name] = [string]$p.Value } } catch { Write-Log 'cpe_zuordnung.json nicht lesbar - wird ignoriert' Warn }
    $map = @{}
    $mc = Get-Cache 'cpe_map.json' ([TimeSpan]::FromDays(30)); if ($mc) { foreach ($p in $mc.PSObject.Properties) { $map[$p.Name] = [string]$p.Value } }
    $kev = Get-KevMap
    Write-Log 'Zuordnung zu NVD-Produkten und CVE-Abfrage je installierter Version ...'
    Write-Log ('Esc = Abfrage abbrechen und mit den bis dahin gefundenen Ergebnissen weitermachen.' + $(if (-not $script:NvdKey) { ' Je NVD-Anfrage ca. 6 s Wartezeit (ohne Key).' } else { '' }))
    $found = @(); $n = 0; $t0 = Get-Date
    $items = @($inv | Where-Object { $_.Version -and $_.WgId -notlike 'MSIX\*' })
    $prog = {
        param([string]$Phase)
        $el = ((Get-Date) - $t0).TotalSeconds
        $eta = $(if ($n -gt 3) { ' noch ca. ' + (Format-Dauer ([TimeSpan]::FromSeconds($el / ($n - 1) * ($items.Count - $n + 1)))) } else { '' })
        Write-Host ("`r    " + $n + '/' + $items.Count + $eta + '  ' + $Phase.PadRight(9) + ' ' + $i.Name.PadRight(45).Substring(0, 45)) -NoNewline
    }
    $aborted = $false
    foreach ($i in $items) {
        try { while ([Console]::KeyAvailable) { if ((Read-ConsoleKey) -eq 'Esc') { $aborted = $true } } } catch { }
        if ($aborted) { Write-Host ''; Write-Log ('Abgebrochen nach ' + ($n) + ' von ' + $items.Count + ' Programmen - Bericht enthält nur diese.') Warn; break }
        $n++
        & $prog 'Zuordnung'
        $cpe = Get-CpeForItem $i $map $own
        if (-not $cpe) { continue }
        $ver = ([regex]::Match($i.Version, '\d+(\.\d+)*')).Value
        if (-not $ver) { continue }
        & $prog 'CVEs'
        try { $cves = @(Get-NvdCves $cpe $ver) } catch { Write-Host ''; Write-Log ('CVE-Abfrage für ' + $i.Name + ' fehlgeschlagen: ' + $_.Exception.Message) Warn; continue }
        if ($cves.Count -gt 0) { $found += [pscustomobject]@{ Item = $i; Cpe = $cpe; Ver = $ver; Cves = $cves } }
    }
    Write-Host ''
    Set-Cache 'cpe_map.json' ([pscustomobject]$map)
    if ($found.Count -eq 0) { Write-Log 'Keine bekannten Schwachstellen für die zugeordneten Programme gefunden.' Ok; Write-Log ('Zugeordnet wurden nur Programme mit eindeutigem NVD-Produkt - Liste: ' + (Join-Path $script:VulnDir 'cpe_map.json')); return }
    $allIds = @($found | ForEach-Object { $_.Cves | ForEach-Object { $_.Id } } | Select-Object -Unique)
    $epss = Get-EpssMap $allIds
    # Ohne NVD-Bewertung: CVSS/SSVC aus dem CVE-Datensatz (höchstens 60 Abrufe je Lauf)
    $fill = 0
    foreach ($f in $found) {
        foreach ($c in $f.Cves) {
            $c | Add-Member -NotePropertyName Epss -NotePropertyValue $(if ($epss.ContainsKey($c.Id)) { $epss[$c.Id] } else { 0.0 }) -Force
            $c | Add-Member -NotePropertyName Kev -NotePropertyValue $kev.ContainsKey($c.Id) -Force
            $c | Add-Member -NotePropertyName Ransom -NotePropertyValue $(if ($kev.ContainsKey($c.Id)) { $kev[$c.Id] -eq 'Known' } else { $false }) -Force
            $c | Add-Member -NotePropertyName Ssvc -NotePropertyValue '' -Force
            if ([double]$c.Cvss -eq 0 -and $fill -lt 60) { $fill++; $o = Get-CveOrgInfo $c.Id; if ($o.Cvss -gt 0) { $c.Cvss = $o.Cvss; $c.CvssVer = 'CNA/CISA' }; $c.Ssvc = $o.Ssvc }
        }
        $f | Add-Member -NotePropertyName MaxCvss -NotePropertyValue ([double](@($f.Cves | Measure-Object Cvss -Maximum).Maximum)) -Force
        $f | Add-Member -NotePropertyName MaxEpss -NotePropertyValue ([double](@($f.Cves | Measure-Object Epss -Maximum).Maximum)) -Force
        $f | Add-Member -NotePropertyName KevCount -NotePropertyValue (@($f.Cves | Where-Object { $_.Kev -or $_.Ssvc -eq 'active' }).Count) -Force
    }
    $found = @($found | Sort-Object @{ e = { $_.KevCount }; Descending = $true }, @{ e = { $_.MaxEpss }; Descending = $true }, @{ e = { $_.MaxCvss }; Descending = $true })
    # Bericht
    $rep = New-Object System.Collections.Generic.List[string]
    $csv = [System.Collections.Generic.List[object]]::new()
    Write-Log ('Bekannte Schwachstellen: ' + $allIds.Count + ' in ' + $found.Count + ' Programm(en)') Head
    $rep.Add('Schwachstellen-Scan ' + $env:COMPUTERNAME + '  ' + (Get-Date -Format 'dd.MM.yyyy HH:mm') + '   Quellen: NVD, CVE.org/CISA Vulnrichment, FIRST EPSS, CISA KEV')
    foreach ($f in $found) {
        $lvl = $(if ($f.KevCount -gt 0 -or $f.MaxCvss -ge 9) { 'Err' } elseif ($f.MaxCvss -ge 7) { 'Warn' } else { 'Info' })
        $line = ($f.Item.Name + '  ' + $f.Item.Version + '   CVEs: ' + $f.Cves.Count + '   max. CVSS: ' + $f.MaxCvss.ToString('0.0') + '   max. EPSS: ' + ($f.MaxEpss * 100).ToString('0.0') + ' %' + $(if ($f.KevCount) { '   AUSGENUTZT: ' + $f.KevCount } else { '' }) + '   [' + $f.Cpe + ']')
        Write-Log $line $lvl; $rep.Add(''); $rep.Add($line)
        $top = @($f.Cves | Sort-Object @{ e = { $_.Kev }; Descending = $true }, @{ e = { $_.Epss }; Descending = $true }, @{ e = { $_.Cvss }; Descending = $true })
        $k = 0
        foreach ($c in $top) {
            $t = ('    ' + $c.Id.PadRight(16) + ' CVSS ' + ([double]$c.Cvss).ToString('0.0').PadLeft(4) + '  EPSS ' + ($c.Epss * 100).ToString('0.00').PadLeft(6) + ' %' + $(if ($c.Kev) { '  KEV' + $(if ($c.Ransom) { '/Ransomware' } else { '' }) } elseif ($c.Ssvc -eq 'active') { '  aktiv ausgenutzt (SSVC)' } else { '' }) + $(if ($c.PSObject.Properties['AllVer'] -and $c.AllVer) { '  [NVD: alle Versionen - prüfen]' } else { '' }) + '  ' + $(if ($c.Text.Length -gt 90) { $c.Text.Substring(0, 90) + '...' } else { $c.Text }))
            if ($k -lt 5) { Write-Log $t }
            $rep.Add($t); $k++
            $csv.Add([pscustomobject]@{ Programm = $f.Item.Name; Version = $f.Item.Version; CPE = $f.Cpe; CVE = $c.Id; CVSS = $c.Cvss; CVSS_Quelle = $c.CvssVer; EPSS = $c.Epss; KEV = $c.Kev; Ransomware = $c.Ransom; SSVC_Ausnutzung = $c.Ssvc; NVD_Status = $c.Status; Beschreibung = $c.Text })
        }
        if ($top.Count -gt 5) { Write-Log ('    ... ' + ($top.Count - 5) + ' weitere im Bericht') }
    }
    $base = Join-Path (Get-OutDir) ('Schwachstellen_' + $env:COMPUTERNAME)
    Set-Content -LiteralPath ($base + '.txt') -Value $rep -Encoding UTF8
    $csv | Export-Csv -LiteralPath ($base + '.csv') -NoTypeInformation -Delimiter ';' -Encoding $(if ($PSVersionTable.PSVersion.Major -ge 7) { 'utf8BOM' } else { 'UTF8' })
    Write-Log ('Bericht gespeichert: ' + $base + '.txt / .csv') Ok
    Write-Log 'Lesehilfe: CVSS = Schwere (0-10), EPSS = Wahrscheinlichkeit einer Ausnutzung in 30 Tagen, KEV = wird nachweislich ausgenutzt. Zuordnung über Produkt und Versionsbereich der NVD - Fehlalarme sind möglich, CVEs vor dem Deinstallieren prüfen.'
    if ($ReportOnly -or -not $script:Sys.HasWinget) { return }
    if (-not (Confirm-Ask '    Betroffene Programme jetzt einzeln behandeln (Update, Tausch gegen winget-Paket oder Deinstallation)?')) { return }
    $res = New-Object System.Collections.Generic.List[string]
    $did = $false
    foreach ($f in $found) {
        $i = $f.Item
        Write-Log ($i.Name + '  ' + $i.Version) Head
        $newer = @($inv | Where-Object { $_.Name -ne $i.Name -and $_.Norm -eq $i.Norm -and (Compare-Ver $_.Version $i.Version) -gt 0 })
        if ($newer.Count -gt 0) {
            Write-Log ('Neuere Version zusätzlich installiert: ' + (($newer | ForEach-Object { $_.Name + ' ' + $_.Version }) -join ', '))
            if (Confirm-Ask ('    Ältere Version ' + $i.Name + ' ' + $i.Version + ' deinstallieren?')) {
                $u = Invoke-WingetUninstall ([pscustomobject]@{ Name = $i.Name; Id = $i.WgId; Source = $i.WgSource; ProductCode = $i.ProductCode; Version = $i.Version; Strict = $true })
                if ($u -eq '0x00000000' -or $script:WgReboot -contains $u) { $res.Add('[ältere Version entfernt] ' + $i.Name); Write-Log 'deinstalliert' Ok } else { $res.Add('[Fehler, Deinstallation ' + $u + '] ' + $i.Name) }
                $did = $true
            }
        }
        elseif ($i.WgSource -and $i.WgAvailable) {
            if (Confirm-Ask ('    Über winget auf ' + $i.WgAvailable + ' aktualisieren?')) {
                Invoke-WingetPackageUpdate ([pscustomobject]@{ Name = $i.Name; Id = $i.WgId; Version = $i.Version; Available = $i.WgAvailable; Source = $i.WgSource }) $false $false $res; $did = $true
            }
        }
        else {
            $cand = $null; if (Test-SwapEligible $i) { $cand = Find-WingetCandidate $i }
            if ($cand -and @($script:WgInstalledIds) -contains $cand.Id) { $cand = $null }
            if ($cand -and (Compare-Ver $cand.Version $i.Version) -gt 0) {
                if (Confirm-Ask ('    Nicht über winget installiert. Deinstallieren und als winget-Paket ' + $cand.Id + ' ' + $cand.Version + ' neu installieren?')) { [void](Invoke-WingetSwap $i $cand $res); $did = $true }
            }
            else {
                Write-Log ('Keine neuere Version über winget' + $(if ($i.WgSource) { ' (installierte Version ist die aktuelle im winget-Katalog)' } else { '' }) + '. Herstellerseite prüfen oder deinstallieren, falls nicht benötigt.') Warn
                $rid = $(if ($i.WgSource -and $i.WgId) { $i.WgId } elseif ($cand) { $cand.Id } else { '' })
                Write-Host ''
                Write-Host ('    Achtung: andere Programme können davon abhängen (z. B. Bibliotheken wie OpenSSL), Fehlalarm möglich - CVEs oben prüfen.') -ForegroundColor Yellow
                $q = '    ' + $i.Name + ' ' + $i.Version + ':  ' + $(if ($rid) { '[R] deinstallieren und per winget neu installieren (' + $rid + ')   ' } else { '' }) + '[D] nur deinstallieren   [N] nichts tun (Eingabe)'
                $w = ([string](Read-HostTimed $q 'N')).Trim().ToUpper()
                if ($w -eq 'R' -and $rid) { [void](Invoke-WingetReinstall $i $rid $res); $did = $true }
                elseif ($w -eq 'D') {
                    $u = Invoke-WingetUninstall ([pscustomobject]@{ Name = $i.Name; Id = $i.WgId; Source = $i.WgSource; ProductCode = $i.ProductCode; Version = $i.Version })
                    if ($u -eq '0x00000000' -or $script:WgReboot -contains $u) { $res.Add('[deinstalliert] ' + $i.Name); Write-Log 'deinstalliert' Ok; if ($script:WgReboot -contains $u) { $script:NeedReboot = $true } } else { $res.Add('[Fehler, Deinstallation ' + $u + '] ' + $i.Name) }
                    $did = $true
                }
            }
        }
    }
    if ($res.Count -gt 0) { Write-Log 'Ergebnis' Head; foreach ($r in $res) { Write-Log $r $(if ($r -match '^\[(OK|neu|getauscht|deinstalliert|ältere)') { 'Ok' } else { 'Warn' }) }; Add-Content -LiteralPath ($base + '.txt') -Value (@('', 'Behandlung:') + $res) -Encoding UTF8 }
    if ($did -and (Confirm-Ask '    Jetzt erneut prüfen (nur Bericht)?')) { Invoke-VulnScan -ReportOnly }
}

Add-Tweak -Id 'winget' -Cat $CatBackup -On $true -Title 'Programme aktualisieren (winget, einzeln mit Schließen/Neuversuch)' `
    -Hint 'Aktualisiert alle über winget bekannten Programme einzeln. Läuft ein Programm, wird es nach Rückfrage geschlossen und danach wieder gestartet; klappt das Update nicht, wird nach Rückfrage erst über die vorhandene Version installiert, notfalls deinstalliert und neu installiert.' `
    -SkipIf { if (-not $script:Sys.HasWinget) { 'winget nicht gefunden (App-Installer im Store aktualisieren)' } } -Do {
    Invoke-WingetUpdates
}

Add-Tweak -Id 'wingettask' -Cat $CatBackup -Title 'Winget-Auto-Update 5 Minuten nach jeder Anmeldung einrichten' `
    -Hint 'Legt die geplante Aufgabe "Winget Auto-Update" an (startet winget direkt in einem sichtbaren Fenster, keine versteckte PowerShell). Entfernen: schtasks /delete /tn "Winget Auto-Update" /f' `
    -SkipIf { if (-not $script:Sys.HasWinget) { 'winget nicht gefunden' } } -Do {
    # Früher: versteckte PowerShell mit höchsten Rechten bei jeder Anmeldung - typisches Persistenzmuster für Virenscanner.
    $wg = [string](Get-Command winget.exe -ErrorAction SilentlyContinue).Source
    if (-not $wg) { Write-Log 'winget.exe nicht gefunden' Warn; return }
    $tr = '"' + $wg + '" upgrade --all --silent --accept-package-agreements --accept-source-agreements --disable-interactivity'
    if ($tr.Length -gt 261) { Write-Log 'Pfad zu winget zu lang für die Aufgabenplanung' Warn; return }
    & schtasks.exe /create /tn 'Winget Auto-Update' /tr $tr /sc onlogon /delay 0005:00 /rl highest /f *> $null
    if ($LASTEXITCODE -eq 0) { Add-Undo 'schtasks /delete /tn "Winget Auto-Update" /f'; Write-Log 'Aufgabe angelegt' Ok }
    else { Write-Log 'Aufgabe konnte nicht angelegt werden' Warn }
}

Add-Tweak -Id 'wingetswap' -Cat $CatBackup -Title 'Normal installierte Programme finden, die sich gegen ein winget-Paket tauschen lassen' `
    -Hint 'Zeigt: bereits über winget aktualisierbar / tauschbar (winget kennt ein passendes Paket) / nicht in winget. Tausch je Programm nur nach Rückfrage: alte Installation entfernen, winget-Version installieren - danach aktualisiert winget das Programm.' `
    -SkipIf { if (-not $script:Sys.HasWinget) { 'winget nicht gefunden' } } -Do {
    Invoke-WingetSwapCheck
}

Add-Tweak -Id 'wingetlist' -Cat $CatBackup -Title 'Installierte Programme: über winget verwaltet ja/nein (mit Typ, Bereich, Datum, Updates)' `
    -Hint 'Nur lesend. "winget ja" = winget erkennt und aktualisiert das Programm, egal wie es installiert wurde; "nein" = nur über den Hersteller. Liste auch als CSV im Sicherungsordner.' `
    -SkipIf { if (-not $script:Sys.HasWinget) { 'winget nicht gefunden' } } -Do {
    Invoke-InstallOverview
}

Add-Tweak -Id 'vulnscan' -Cat $CatBackup -Title 'Schwachstellen-Scan der installierten Programme (NVD, CVE.org/CISA, EPSS, KEV) mit Behebung über winget' `
    -Hint 'Gleicht installierte Programme und Versionen mit bekannten Schwachstellen ab (CVSS, EPSS, aktiv ausgenutzt). Behebung je Programm nach Rückfrage: Update, ältere Doppelinstallation entfernen, Tausch gegen winget-Paket oder Deinstallation. Braucht Internet; erster Lauf ohne NVD-API-Key einige Minuten.' -Do {
    Invoke-VulnScan
}

# Systemreparatur (DISM + SFC): steht bewusst am ENDE der Tabelle (nach 4.14) und läuft damit immer zuletzt.

# -------------------------------------------------------------------- 4.4 AUFRÄUMEN ---
Add-Tweak -Id 'c_temp' -Cat $CatClean -On $true -Title 'Temp-Ordner (nur Dateien älter als 7 Tage)' `
    -Hint 'Benutzer-Temp, Windows\Temp, INetCache. Programme, auf die ein Autostart-Eintrag zeigt, bleiben erhalten.' -Do {
    $cut = (Get-Date).AddDays(-7)
    $keepFiles = @(); $keepDirs = @()
    foreach ($e in @(Get-AutoEntries)) {
        if ($e.Exe -and $e.Exe -match '[\\/]') { $keepFiles += $e.Exe; $keepDirs += (Split-Path -Parent $e.Exe) }
    }
    $roots = @((Join-Path $script:User.LocalAppData 'Temp'), (Join-Path $env:WINDIR 'Temp'), (Join-Path $script:User.LocalAppData 'Microsoft\Windows\INetCache'))
    foreach ($d in $roots) {
        if (-not (Test-Path -LiteralPath $d)) { continue }
        $dirs = @($keepDirs | Where-Object { $_ -and ($_.TrimEnd('\') -ine $d.TrimEnd('\')) })
        Get-ChildItem -LiteralPath $d -Recurse -Force -File -ErrorAction SilentlyContinue |
            Where-Object { $_.LastWriteTime -lt $cut } |
            ForEach-Object {
                $p = $_.FullName; $keep = $false
                foreach ($k in $keepFiles) { if ($p -ieq $k) { $keep = $true } }
                foreach ($k in $dirs) { if ($p.StartsWith($k.TrimEnd('\') + '\', [StringComparison]::OrdinalIgnoreCase)) { $keep = $true } }
                if (-not $keep) { Remove-Item -LiteralPath $p -Force -ErrorAction SilentlyContinue }
            }
        Get-ChildItem -LiteralPath $d -Recurse -Force -Directory -ErrorAction SilentlyContinue |
            Sort-Object { $_.FullName.Length } -Descending |
            ForEach-Object {
                if ($_.LastWriteTime -lt $cut -and -not (Get-ChildItem -LiteralPath $_.FullName -Force -ErrorAction SilentlyContinue)) {
                    Remove-Item -LiteralPath $_.FullName -Force -ErrorAction SilentlyContinue
                }
            }
    }
    Write-Log 'Temp bereinigt' Ok
}

Add-Tweak -Id 'c_wu' -Cat $CatClean -On $true -Title 'Windows-Update-Download-Cache + Delivery-Optimization-Cache' -Do {
    Stop-Service -Name wuauserv, bits -Force -ErrorAction SilentlyContinue
    Remove-Tree (Join-Path $env:WINDIR 'SoftwareDistribution\Download')
    Start-Service -Name bits, wuauserv -ErrorAction SilentlyContinue
    try { Delete-DeliveryOptimizationCache -Force -ErrorAction Stop } catch { }
    Write-Log 'Update-Caches geleert' Ok
}

Add-Tweak -Id 'c_wer' -Cat $CatClean -On $true -Title 'Fehlerberichte und Absturzabbilder' -Do {
    Remove-Tree (Join-Path $env:ProgramData 'Microsoft\Windows\WER\ReportQueue')
    Remove-Tree (Join-Path $env:ProgramData 'Microsoft\Windows\WER\ReportArchive')
    Remove-Tree (Join-Path $script:User.LocalAppData 'CrashDumps')
    Remove-Tree (Join-Path $env:WINDIR 'Minidump')
    Remove-Item -LiteralPath (Join-Path $env:WINDIR 'MEMORY.DMP') -Force -ErrorAction SilentlyContinue
    Write-Log 'Fehlerberichte und Dumps gelöscht' Ok
}

Add-Tweak -Id 'c_cleanmgr' -Cat $CatClean -On $true -Title 'Windows-Datenträgerbereinigung (cleanmgr)' `
    -Hint 'Downloads-Ordner und Papierkorb werden bewusst NICHT ausgewählt. Die langsame Windows-Update-Bereinigung übernimmt der folgende WinSxS-Schritt.' -Do {
    $items = 'Active Setup Temp Folders', 'BranchCache', 'Delivery Optimization Files', 'Diagnostic Data Viewer database files',
    'Downloaded Program Files', 'Internet Cache Files', 'Old ChkDsk Files', 'Setup Log Files', 'System error memory dump files',
    'System error minidump files', 'Temporary Files', 'Temporary Setup Files', 'Thumbnail Cache',
    'Windows Defender', 'Windows Error Reporting Files', 'Windows Upgrade Log Files'
    foreach ($i in $items) {
        $k = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\VolumeCaches\' + $i
        if (Test-Path -LiteralPath $k) { New-ItemProperty -LiteralPath $k -Name StateFlags0099 -Value 2 -PropertyType DWord -Force | Out-Null }
    }
    # "Update Cleanup" (Windows-Update-Bereinigung) kann 30 Minuten und mehr dauern und ist dieselbe Arbeit wie
    # DISM /StartComponentCleanup im nächsten Schritt. Ein von Version 3.0 gesetztes Häkchen wieder entfernen.
    $uc = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\VolumeCaches\Update Cleanup'
    if (Test-Path -LiteralPath $uc) { New-ItemProperty -LiteralPath $uc -Name StateFlags0099 -Value 0 -PropertyType DWord -Force | Out-Null }
    $rc = Invoke-Proc -File 'cleanmgr.exe' -Arguments '/sagerun:99' -TimeoutMin 15
    if ($rc -ne -2) { Write-Log 'Datenträgerbereinigung fertig' Ok }
}

Add-Tweak -Id 'c_winsxs' -Cat $CatClean -On $true -Title 'Komponentenspeicher (WinSxS) bereinigen' -Hint 'Kann einige Minuten dauern.' -Do {
    $rc = Invoke-Proc -File 'dism.exe' -Arguments '/online /Cleanup-Image /StartComponentCleanup /NoRestart' -TimeoutMin 30
    if ($rc -eq 0) { Write-Log 'WinSxS bereinigt' Ok } elseif ($rc -ne -2) { Write-Log ('DISM endete mit Code ' + $rc) Warn }
}

Add-Tweak -Id 'c_dns' -Cat $CatClean -On $true -Title 'DNS-Cache leeren' -Do {
    & ipconfig.exe /flushdns *> $null; Write-Log 'DNS-Cache geleert' Ok
}

Add-Tweak -Id 'c_shader' -Cat $CatClean -Title 'Shader-Caches leeren (NVIDIA, AMD, DirectX)' `
    -Hint 'Sinnvoll nach Treiber-Update oder bei Rucklern. Spiele bauen die Caches neu auf (erster Start dauert länger).' -Do {
    $la = $script:User.LocalAppData
    foreach ($p in 'NVIDIA\DXCache', 'NVIDIA\GLCache', 'NVIDIA\ComputeCache', 'AMD\DxCache', 'AMD\DxcCache', 'AMD\VkCache', 'AMD\GLCache', 'D3DSCache') {
        Remove-Tree (Join-Path $la $p)
    }
    Write-Log 'Shader-Caches geleert' Ok
}

Add-Tweak -Id 'c_teams' -Cat $CatClean -Title 'Microsoft-Teams-Cache leeren' -Hint 'Teams wird beendet, ggf. ist eine neue Anmeldung nötig.' -Do {
    Stop-Process -Name 'ms-teams', 'Teams' -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 2
    foreach ($f in 'Cache', 'blob_storage', 'Application Cache\Cache', 'databases', 'GPUCache', 'IndexedDB', 'Local Storage', 'tmp') {
        Remove-Tree (Join-Path $script:User.AppData ('Microsoft\Teams\' + $f))
    }
    Remove-Tree (Join-Path $script:User.LocalAppData 'Packages\MSTeams_8wekyb3d8bbwe\LocalCache\Microsoft\MSTeams')
    Write-Log 'Teams-Cache geleert' Ok
}

Add-Tweak -Id 'c_browser' -Cat $CatClean -Title 'Browser-Caches (Chrome, Edge, Brave, Firefox - alle Profile)' -Hint 'Browser vorher schließen. Verlauf, Cookies und Kennwörter bleiben erhalten.' -Do {
    foreach ($b in 'Google\Chrome', 'Microsoft\Edge', 'BraveSoftware\Brave-Browser') {
        $ud = Join-Path $script:User.LocalAppData ($b + '\User Data')
        if (-not (Test-Path -LiteralPath $ud)) { continue }
        Get-ChildItem -LiteralPath $ud -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -eq 'Default' -or $_.Name -like 'Profile *' } | ForEach-Object {
            foreach ($c in 'Cache', 'Code Cache', 'GPUCache') { Remove-Tree (Join-Path $_.FullName $c) }
        }
    }
    $ff = Join-Path $script:User.LocalAppData 'Mozilla\Firefox\Profiles'
    if (Test-Path -LiteralPath $ff) { Get-ChildItem -LiteralPath $ff -Directory | ForEach-Object { Remove-Tree (Join-Path $_.FullName 'cache2') } }
    Write-Log 'Browser-Caches geleert' Ok
}

Add-Tweak -Id 'c_bin' -Cat $CatClean -Title 'Papierkorb leeren' -Do {
    Clear-RecycleBin -Force -ErrorAction SilentlyContinue; Write-Log 'Papierkorb geleert' Ok
}

Add-Tweak -Id 'c_reg' -Cat $CatClean -On $true -Title 'Verwaiste Registry-Einträge entfernen (Deinstallationseinträge, App-Pfade, SharedDLLs, Installer-Ordner)' `
    -Hint 'Nur Einträge, die auf nicht mehr vorhandene Programme, Dateien oder Ordner zeigen. Einträge in "Installierte Apps" erst nach Rückfrage; Klassen/COM/Dateizuordnungen werden nicht angefasst. Alles vorher als .reg gesichert.' -Do {
    Invoke-OrphanRegistryCleanup
}

Add-Tweak -Id 'c_dead' -Cat $CatClean -On $true -Title 'Tote Autostart-Einträge suchen (Löschen nur nach Rückfrage)' `
    -Hint 'Run/RunOnce, Policies\Run, Autostart-Ordner, Anmeldeaufgaben, rundll32 mit fehlender DLL. Solche Einträge verursachen Fehlermeldungen bei der Anmeldung.' -Do {
    $dead = @()
    foreach ($e in @(Get-AutoEntries)) {
        $miss = Get-DeadTarget $e
        if ($miss) { $e | Add-Member -NotePropertyName Missing -NotePropertyValue $miss -Force; $dead += $e }
    }
    if ($dead.Count -eq 0) {
        Write-Log 'Keine toten Autostart-Einträge gefunden' Ok
        Write-Log 'Kommt die Meldung trotzdem: Text der Meldung notieren und mit Autoruns (Sysinternals) gegenprüfen - auch Dienste und Explorer-Erweiterungen können die Ursache sein.'
        return
    }
    foreach ($e in $dead) {
        Write-Log ('[' + $e.Kind + '] ' + $e.Name) Warn
        Write-Log ('       Quelle : ' + $e.Source)
        Write-Log ('       Befehl : ' + $e.Command)
        Write-Log ('       fehlt  : ' + $e.Missing)
    }
    if (-not (Confirm-Ask ('Diese ' + $dead.Count + ' Einträge zeigen auf fehlende Dateien. Bereinigen? (Registry: .reg-Sicherung, Verknüpfung: wird in den Sicherungsordner verschoben, Aufgabe: wird nur deaktiviert)'))) { Write-Log 'Nichts geändert'; return }
    $i = 0
    foreach ($e in $dead) {
        $i++
        switch ($e.Kind) {
            'Reg' {
                $bak = Join-Path (Get-OutDir) ('Autostart_vorher_' + $i + '.reg')
                & reg.exe export $e.Key $bak /y *> $null
                Remove-ItemProperty -LiteralPath ('Registry::' + $e.Key) -Name $e.Name -ErrorAction SilentlyContinue
                Add-Undo ('reg import "' + $bak + '"')
                Write-Log ('entfernt: ' + $e.Name) Ok
            }
            'Lnk' {
                $dst = Join-Path (Get-OutDir) ('Autostart_' + $i + '_' + $e.Name)
                try {
                    Move-Item -LiteralPath $e.Key -Destination $dst -Force -ErrorAction Stop
                    Add-Undo ('move /y "' + $dst + '" "' + $e.Key + '"')
                    Write-Log ('Verknüpfung verschoben: ' + $e.Name) Ok
                }
                catch { Write-Log ('nicht verschoben: ' + $e.Name + ' (' + $_.Exception.Message + ')') Warn }
            }
            'Task' {
                Disable-Task $e.Key
                Write-Log ('Aufgabe deaktiviert: ' + $e.Key) Ok
            }
        }
    }
}

# ------------------------------------------------------------------ 4.5 DATENSCHUTZ ---
Add-Tweak -Id 'p_telemetry' -Cat $CatPrivacy -On $true -Title 'Telemetrie auf Minimum, Telemetrie-Dienste und -Aufgaben aus' -Do {
    $dc = 'HKLM\SOFTWARE\Policies\Microsoft\Windows\DataCollection'
    Set-RegRows @(
        @($dc, 'AllowTelemetry', 0), @($dc, 'DoNotShowFeedbackNotifications', 1), @($dc, 'AllowDeviceNameInTelemetry', 0),
        @($dc, 'LimitDiagnosticLogCollection', 1), @($dc, 'LimitDumpCollection', 1), @($dc, 'DisableOneSettingsDownloads', 1),
        @('HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection', 'AllowTelemetry', 0),
        @('HKCU\Software\Microsoft\Siuf\Rules', 'NumberOfSIUFInPeriod', 0)
    )
    $tasks = '\Microsoft\Windows\Application Experience\Microsoft Compatibility Appraiser', '\Microsoft\Windows\Application Experience\ProgramDataUpdater',
    '\Microsoft\Windows\Application Experience\StartupAppTask', '\Microsoft\Windows\Autochk\Proxy',
    '\Microsoft\Windows\Customer Experience Improvement Program\Consolidator', '\Microsoft\Windows\Customer Experience Improvement Program\UsbCeip',
    '\Microsoft\Windows\DiskDiagnostic\Microsoft-Windows-DiskDiagnosticDataCollector', '\Microsoft\Windows\Feedback\Siuf\DmClient',
    '\Microsoft\Windows\Feedback\Siuf\DmClientOnScenarioDownload', '\Microsoft\Windows\Windows Error Reporting\QueueReporting'
    foreach ($t in $tasks) { Disable-Task $t }
    Set-Svc DiagTrack disabled
    Set-Svc dmwappushservice disabled
    Write-Log 'Telemetrie reduziert' Ok
}

Add-Tweak -Id 'p_ads' -Cat $CatPrivacy -On $true -Title 'Werbe-ID, Tracking, App-Vorschläge und Tipps aus' -Do {
    $cdm = 'HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'
    $cc  = 'HKLM\SOFTWARE\Policies\Microsoft\Windows\CloudContent'
    Set-RegRows @(
        @('HKLM\SOFTWARE\Policies\Microsoft\Windows\AdvertisingInfo', 'DisabledByGroupPolicy', 1),
        @('HKCU\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo', 'Enabled', 0),
        @('HKCU\Control Panel\International\User Profile', 'HttpAcceptLanguageOptOut', 1),
        @($ADV, 'Start_TrackProgs', 0),
        @('HKCU\Software\Microsoft\Windows\CurrentVersion\Privacy', 'TailoredExperiencesWithDiagnosticDataEnabled', 0),
        @('HKCU\Software\Microsoft\InputPersonalization', 'RestrictImplicitInkCollection', 1),
        @('HKCU\Software\Microsoft\InputPersonalization', 'RestrictImplicitTextCollection', 1),
        @('HKCU\Software\Microsoft\InputPersonalization\TrainedDataStore', 'HarvestContacts', 0),
        @('HKCU\Software\Microsoft\Personalization\Settings', 'AcceptedPrivacyPolicy', 0),
        @($cc, 'DisableWindowsConsumerFeatures', 1), @($cc, 'DisableSoftLanding', 1), @($cc, 'DisableTailoredExperiencesWithDiagnosticData', 1)
    )
    $names = 'ContentDeliveryAllowed', 'OemPreInstalledAppsEnabled', 'PreInstalledAppsEnabled', 'PreInstalledAppsEverEnabled', 'SilentInstalledAppsEnabled',
    'SoftLandingEnabled', 'SystemPaneSuggestionsEnabled', 'RotatingLockScreenOverlayEnabled', 'SubscribedContent-310093Enabled',
    'SubscribedContent-338387Enabled', 'SubscribedContent-338388Enabled', 'SubscribedContent-338389Enabled', 'SubscribedContent-338393Enabled',
    'SubscribedContent-353694Enabled', 'SubscribedContent-353696Enabled', 'SubscribedContent-353698Enabled'
    foreach ($n in $names) { Set-Reg $cdm $n 0 }
    Write-Log 'Werbung und Vorschläge aus' Ok
}

Add-Tweak -Id 'p_activity' -Cat $CatPrivacy -On $true -Title 'Aktivitätsverlauf aus' -Do {
    $s = 'HKLM\SOFTWARE\Policies\Microsoft\Windows\System'
    Set-RegRows @(@($s, 'EnableActivityFeed', 0), @($s, 'PublishUserActivities', 0), @($s, 'UploadUserActivities', 0))
    Write-Log 'Aktivitätsverlauf aus' Ok
}

Add-Tweak -Id 'p_search' -Cat $CatPrivacy -On $true -Title 'Websuche im Startmenü, Cortana, Copilot, Recall, Widgets aus' `
    -Hint 'Die lokale Windows-Suche bleibt unverändert.' -Do {
    $ss = 'HKCU\Software\Microsoft\Windows\CurrentVersion\SearchSettings'
    $ws = 'HKLM\SOFTWARE\Policies\Microsoft\Windows\Windows Search'
    Set-RegRows @(
        @('HKCU\Software\Policies\Microsoft\Windows\Explorer', 'DisableSearchBoxSuggestions', 1),
        @($ss, 'IsDynamicSearchBoxEnabled', 0), @($ss, 'IsAADCloudSearchEnabled', 0), @($ss, 'IsMSACloudSearchEnabled', 0),
        @($ws, 'AllowCortana', 0), @($ws, 'ConnectedSearchUseWeb', 0), @($ws, 'DisableWebSearch', 1),
        @('HKCU\Software\Policies\Microsoft\Windows\WindowsCopilot', 'TurnOffWindowsCopilot', 1),
        @('HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsCopilot', 'TurnOffWindowsCopilot', 1),
        @('HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsAI', 'DisableAIDataAnalysis', 1),
        @('HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsAI', 'AllowRecallEnablement', 0),
        @('HKCU\Software\Policies\Microsoft\Windows\WindowsAI', 'DisableAIDataAnalysis', 1),
        @('HKLM\SOFTWARE\Policies\Microsoft\Dsh', 'AllowNewsAndInterests', 0)
    )
    Write-Log 'Websuche, Copilot, Recall, Widgets aus' Ok
}

Add-Tweak -Id 'p_wer' -Cat $CatPrivacy -On $true -Title 'Fehlerberichterstattung und P2P-Update-Verteilung aus' -Do {
    Set-RegRows @(
        @('HKLM\SOFTWARE\Policies\Microsoft\Windows\Windows Error Reporting', 'Disabled', 1),
        @('HKLM\SOFTWARE\Microsoft\Windows\Windows Error Reporting', 'Disabled', 1),
        @('HKLM\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization', 'DODownloadMode', 0)
    )
    Write-Log 'Fehlerberichte und P2P-Updates aus' Ok
}

# ---------------------------------------------------------------------- 4.6 DIENSTE ---
Add-Tweak -Id 's_disable' -Cat $CatSvc -On $true -Title 'Deaktivieren: Karten, Demo, Remote-Registry, Fehlerberichte, Insider, Fax ...' `
    -Hint 'MapsBroker, RetailDemo, RemoteRegistry, WerSvc, wisvc, AJRouter, WMPNetworkSvc, Fax, RemoteAccess' -Do {
    foreach ($s in 'MapsBroker', 'RetailDemo', 'RemoteRegistry', 'WerSvc', 'wisvc', 'AJRouter', 'WMPNetworkSvc', 'Fax', 'RemoteAccess') { Set-Svc $s disabled }
}

Add-Tweak -Id 's_manual' -Cat $CatSvc -On $true -Title 'Auf manuell: Xbox, Mixed Reality, Telefon, Smartcard, Hotspot, Standort ...' `
    -Hint 'Starten weiterhin bei Bedarf, belegen aber nicht mehr dauerhaft Speicher.' -Do {
    foreach ($s in 'XblAuthManager', 'XblGameSave', 'XboxGipSvc', 'XboxNetApiSvc', 'TrkWks', 'DoSvc', 'icssvc', 'WpcMonSvc', 'SEMgrSvc', 'PhoneSvc',
        'SCardSvr', 'ScDeviceEnum', 'SmsRouter', 'CscService', 'SharedRealitySvc', 'spectrum', 'perceptionsimulation', 'MixedRealityOpenXRSvc', 'lfsvc') {
        # Offlinedateien werden in Domänen oft für Ordnerumleitung genutzt - dort nicht anfassen
        if ($s -eq 'CscService' -and $script:Sys.IsDomain) { Write-Log 'CscService (Offlinedateien) bleibt - Domänenrechner'; continue }
        Set-Svc $s demand
    }
}

Add-Tweak -Id 's_sysmain' -Cat $CatSvc -Title 'SysMain (Superfetch) deaktivieren' `
    -Hint 'Auf SSDs meist ohne messbaren Vorteil; kann Programmstarts sogar minimal verlangsamen. Hilft nur, wenn SysMain selbst Last erzeugt.' `
    -SkipIf { if ($script:Sys.SysMedia -ne 'SSD') { 'Systemlaufwerk ist keine SSD (' + $script:Sys.SysMedia + ') - SysMain bleibt an' } } -Do { Set-Svc SysMain disabled }

Add-Tweak -Id 's_spooler' -Cat $CatSvc -Title 'Druckerspooler deaktivieren' -Hint 'Nur, wenn nie gedruckt wird (auch kein PDF-Drucker).' -Do { Set-Svc Spooler disabled }

# --------------------------------------------------------------------- 4.7 LEISTUNG ---
Add-Tweak -Id 'f_plan' -Cat $CatPerf -On $true -Title 'Energieplan "Ultimative Leistung"' `
    -SkipIf { if (Test-LaptopLimits) { 'Laptop erkannt - Energieplan bleibt (Akkulaufzeit, Wärme)' } } -Do {
    Write-LaptopNote
    Backup-PowerPlan
    $guid = $null
    $list = (& powercfg.exe /list | Out-String) -split "`r?`n"
    foreach ($l in $list) { if ($l -match 'Ultimat' -and $l -match '([0-9a-fA-F]{8}-([0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12})') { $guid = $matches[1]; break } }
    if (-not $guid) {
        $o = (& powercfg.exe -duplicatescheme e9a42b02-d5df-448d-aa00-03f14749eb61 | Out-String)
        if ($o -match '([0-9a-fA-F]{8}-([0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12})') { $guid = $matches[1] }
    }
    if ($guid) { & powercfg.exe /setactive $guid } else { & powercfg.exe /setactive SCHEME_MIN }
    $act = (& powercfg.exe /getactivescheme | Out-String)
    if (($guid -and $act -match [regex]::Escape($guid)) -or (-not $guid -and $act -match '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c')) {
        Write-Log $(if ($guid) { 'Ultimative Leistung aktiv' } else { 'Höchstleistung aktiv (Ultimative Leistung nicht verfügbar)' }) Ok
    }
    else {
        # Geräte mit Modern Standby (S0) lassen nur den Plan "Ausbalanciert" zu - dann den Energiemodus auf "Beste Leistung"
        & powercfg.exe /overlaysetactive ded574b5-45a0-4f42-8737-46345c09c238 *> $null
        Write-Log 'Energieplan lässt sich hier nicht wechseln (Modern Standby) - Energiemodus auf "Beste Leistung" gesetzt' Ok
    }
}

Add-Tweak -Id 'f_cpu' -Cat $CatPerf -On $true -Title 'Prozessor: volle Taktung, Turbo aggressiv, Core-Parking aus' `
    -Hint 'Min/Max 100 %, aktive Kühlung, Leistungspräferenz, Core-Parking aus. Laptops: nur Max 100 % und Turbo im Netzbetrieb (außer mit -LaptopAsDesktop bzw. Option Laptop wie Desktop).' -Do {
    Write-LaptopNote
    Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Control\Power\PowerSettings\54533251-82be-4824-96c1-47b60b740d00' -ErrorAction SilentlyContinue |
        ForEach-Object { Set-ItemProperty -Path $_.PSPath -Name Attributes -Value 2 -ErrorAction SilentlyContinue }
    Set-Power SUB_PROCESSOR PROCTHROTTLEMAX 100 -AcOnly
    Set-Power SUB_PROCESSOR PERFBOOSTMODE 2 -AcOnly
    if (-not (Test-LaptopLimits)) {
        Set-Power SUB_PROCESSOR PROCTHROTTLEMIN 100
        Set-Power SUB_PROCESSOR PROCTHROTTLEMAX 100
        Set-Power SUB_PROCESSOR PERFBOOSTMODE 2
        Set-Power SUB_PROCESSOR SYSCOOLPOL 1
        Set-Power SUB_PROCESSOR PERFEPP 0
        if ($script:Sys.IsDualCcdX3D) { Write-Log 'Ryzen 9 X3D erkannt: Core-Parking bleibt aktiv (wird für die Kern-Zuordnung in Spielen gebraucht)' }
        else { Set-Power SUB_PROCESSOR CPMINCORES 100 }
    }
    & powercfg.exe /setactive SCHEME_CURRENT *> $null
    Write-Log 'Prozessor-Energieeinstellungen gesetzt (versteckte Optionen sind jetzt in den Energieoptionen sichtbar)' Ok
}

Add-Tweak -Id 'f_devpower' -Cat $CatPerf -On $true -Title 'Geräte-Stromsparen aus: USB-Suspend, PCIe-ASPM, Festplatten-Standby' `
    -Hint 'Verhindert Aussetzer bei USB-Geräten und Latenzspitzen bei NVMe/Grafikkarte. Kostet im Leerlauf ein paar Watt.' `
    -SkipIf { if (Test-LaptopLimits) { 'Laptop erkannt - Stromsparfunktionen bleiben' } } -Do {
    Write-LaptopNote
    Set-Power 2a737441-1930-4402-8d77-b2bebba308a3 48e6b7a6-50f5-4782-a5d4-53bb8f07e226 0
    Set-Power 501a4d13-42af-4429-9fd1-a8218c268e20 ee12f906-d277-404b-b6da-e5fa1a576df5 0
    Set-Power SUB_DISK DISKIDLE 0
    & powercfg.exe /setactive SCHEME_CURRENT *> $null
    Write-Log 'USB-Suspend, PCIe-ASPM und Platten-Standby aus' Ok
}

Add-Tweak -Id 'f_throttle' -Cat $CatPerf -On $true -Title 'Power-Throttling für Hintergrundprogramme aus' `
    -Hint 'Windows bremst sonst Fenster im Hintergrund (EcoQoS) - spürbar bei Rendering, Kompilieren, VMs im Hintergrund.' `
    -SkipIf { if (Test-LaptopLimits) { 'Laptop erkannt - Throttling spart Akku' } } -Do {
    Write-LaptopNote
    Set-Reg 'HKLM\SYSTEM\CurrentControlSet\Control\Power\PowerThrottling' 'PowerThrottlingOff' 1
    $script:NeedReboot = $true; Write-Log 'Power-Throttling aus' Ok
}

Add-Tweak -Id 'f_visual' -Cat $CatPerf -On $true -Title 'Oberfläche beschleunigen: Menüverzögerung, Animationen, Transparenz, Autostart-Verzögerung' -Do {
    Set-RegRows @(
        @('HKCU\Control Panel\Desktop', 'MenuShowDelay', '50', 'String'),
        @('HKCU\Control Panel\Desktop\WindowMetrics', 'MinAnimate', '0', 'String'),
        @($ADV, 'TaskbarAnimations', 0),
        @('HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize', 'EnableTransparency', 0),
        @('HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Serialize', 'StartupDelayInMSec', 0)
    )
    Write-Log 'Oberfläche beschleunigt (voll wirksam nach Ab-/Anmeldung)' Ok
}

Add-Tweak -Id 'f_visualmax' -Cat $CatPerf -Title 'Visuelle Effekte komplett auf "Optimale Leistung"' `
    -Hint 'Schaltet zusätzlich Schatten, Einblenden und Aero Peek ab. Schriftglättung und Miniaturansichten bleiben. Geschmackssache.' -Do {
    Set-RegRows @(
        @('HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects', 'VisualFXSetting', 3),
        @($ADV, 'ListviewAlphaSelect', 0), @($ADV, 'ListviewShadow', 0),
        @('HKCU\Software\Microsoft\Windows\DWM', 'EnableAeroPeek', 0)
    )
    Set-Reg 'HKCU\Control Panel\Desktop' 'UserPreferencesMask' ([byte[]](144, 18, 3, 128, 16, 0, 0, 0)) 'Binary'
    Write-Log 'Visuelle Effekte minimiert (wirksam nach Ab-/Anmeldung)' Ok
}

Add-Tweak -Id 'f_fs' -Cat $CatPerf -On $true -Title 'Dateisystem: Last-Access-Zeitstempel aus, TRIM sicherstellen' -Do {
    & fsutil.exe behavior set disablelastaccess 1 *> $null
    & fsutil.exe behavior set DisableDeleteNotify 0 *> $null
    Add-Undo 'fsutil behavior set disablelastaccess 2'
    Write-Log 'Last-Access aus, TRIM aktiv' Ok
}

Add-Tweak -Id 'f_browserbg' -Cat $CatPerf -On $true -Title 'Edge/Chrome: Start-Boost und Hintergrundbetrieb nach dem Schließen aus' `
    -Hint 'Spart RAM und Hintergrundprozesse. Setzt Richtlinien - der Browser zeigt dann "Von Ihrer Organisation verwaltet".' -Do {
    Set-Reg 'HKLM\SOFTWARE\Policies\Microsoft\Edge' 'StartupBoostEnabled' 0
    Set-Reg 'HKLM\SOFTWARE\Policies\Microsoft\Edge' 'BackgroundModeEnabled' 0
    if ((Test-Path 'HKLM:\SOFTWARE\Google\Chrome') -or (Test-Path 'HKLM:\SOFTWARE\WOW6432Node\Google\Chrome') -or (Test-Path -LiteralPath (Join-Path $script:User.LocalAppData 'Google\Chrome'))) {
        Set-Reg 'HKLM\SOFTWARE\Policies\Google\Chrome' 'BackgroundModeEnabled' 0
    }
    Write-Log 'Browser-Hintergrundbetrieb aus' Ok
}

Add-Tweak -Id 'f_bgapps' -Cat $CatPerf -Title 'Store-Apps im Hintergrund generell verbieten' `
    -Hint 'Achtung: Apps wie WhatsApp, neues Outlook oder Smartphone-Link zeigen dann keine Benachrichtigungen mehr, wenn sie geschlossen sind.' -Do {
    Set-Reg 'HKLM\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy' 'LetAppsRunInBackground' 2
    Write-Log 'Hintergrund-Apps verboten' Ok
}

Add-Tweak -Id 'f_mmcss' -Cat $CatPerf -Title 'Multimedia-Scheduler: mehr CPU-Anteil für Spiele/Audio' `
    -Hint 'SystemResponsiveness 10 statt 20, Task "Games" mit hoher Priorität. Wirkung ist umstritten und meist nicht messbar.' -Do {
    $sp = 'HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile'
    Set-Reg $sp 'SystemResponsiveness' 10
    Set-Reg ($sp + '\Tasks\Games') 'GPU Priority' 8
    Set-Reg ($sp + '\Tasks\Games') 'Priority' 6
    Set-Reg ($sp + '\Tasks\Games') 'Scheduling Category' 'High' 'String'
    $script:NeedReboot = $true; Write-Log 'MMCSS angepasst' Ok
}

Add-Tweak -Id 'f_hiber' -Cat $CatPerf -Title 'Ruhezustand und Schnellstart abschalten' `
    -Hint 'Gibt mehrere GB frei (hiberfil.sys). Jeder Start ist dann ein echter Kaltstart - behebt auch "ewige" Laufzeiten ohne Neustart.' -Do {
    & powercfg.exe /hibernate off
    Add-Undo 'powercfg /hibernate on'
    Write-Log 'Ruhezustand/Schnellstart aus' Ok
}

Add-Tweak -Id 'f_hpet' -Cat $CatPerf -Title 'HPET-Gerät im Geräte-Manager deaktivieren' `
    -Hint 'Windows nutzt ohnehin den TSC; Effekt meist nicht messbar. Die Boot-Konfiguration (bcdedit/BitLocker) wird nicht angefasst.' -Do {
    $bcd = (& bcdedit.exe /enum '{current}' | Out-String)
    if ($bcd -match 'useplatformclock\s+Yes') { Write-Log 'useplatformclock=Yes ist gesetzt - entfernen mit: bcdedit /deletevalue useplatformclock (BitLocker kann den Schlüssel verlangen)' Warn }
    $d = @(Get-PnpDevice -ErrorAction SilentlyContinue | Where-Object { $_.HardwareID -contains 'ACPI\PNP0103' })
    if ($d.Count -eq 0) { Write-Log 'Kein HPET-Gerät gefunden'; return }
    foreach ($x in $d) {
        Disable-PnpDevice -InstanceId $x.InstanceId -Confirm:$false -ErrorAction SilentlyContinue
        if ((Get-PnpDevice -InstanceId $x.InstanceId).Status -ne 'OK') { Write-Log ('HPET deaktiviert: ' + $x.FriendlyName) Ok }
        else { Write-Log ('HPET nicht deaktivierbar: ' + $x.FriendlyName) Warn }
    }
    Add-Undo 'powershell -nop -c "Get-PnpDevice | Where-Object { $_.HardwareID -contains ''ACPI\PNP0103'' } | Enable-PnpDevice -Confirm:$false"'
    $script:NeedReboot = $true
}

Add-Tweak -Id 'f_clearpf' -Cat $CatPerf -Title 'Auslagerungsdatei beim Herunterfahren löschen' `
    -Hint 'Sicherheits-, KEINE Leistungseinstellung: das Herunterfahren dauert dadurch deutlich länger.' -Do {
    Set-Reg 'HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management' 'ClearPageFileAtShutdown' 1
    $script:NeedReboot = $true; Write-Log 'ClearPageFileAtShutdown aktiv' Ok
}

Add-Tweak -Id 'f_trim' -Cat $CatPerf -Title 'Laufwerke jetzt optimieren (TRIM bzw. Defragmentierung)' -Do {
    Invoke-Cmd 'Laufwerke optimieren' 'defrag /C /O /U'
}

# -------------------------------------------------------------- 4.8 SPIELE / GRAFIK ---
Add-Tweak -Id 'g_mode' -Cat $CatGame -On $true -Title 'Spielmodus an, Hintergrundaufzeichnung (Game DVR) aus' `
    -Hint 'Die Xbox Game Bar selbst bleibt nutzbar (Win+G), nur die Daueraufzeichnung im Hintergrund wird abgeschaltet.' -Do {
    Set-RegRows @(
        @('HKCU\Software\Microsoft\GameBar', 'AutoGameModeEnabled', 1),
        @('HKCU\Software\Microsoft\GameBar', 'AllowAutoGameMode', 1),
        @('HKCU\System\GameConfigStore', 'GameDVR_Enabled', 0),
        @('HKCU\Software\Microsoft\Windows\CurrentVersion\GameDVR', 'AppCaptureEnabled', 0)
    )
    Write-Log 'Spielmodus an, Game DVR aus' Ok
}

Add-Tweak -Id 'g_windowed' -Cat $CatGame -On $true -Title 'Optimierungen für Spiele im Fenstermodus + variable Aktualisierungsrate' `
    -Hint 'Entspricht Einstellungen > Anzeige > Grafik. Senkt die Latenz bei DX10/11-Spielen im (randlosen) Fenster.' -Do {
    $key = 'HKCU\Software\Microsoft\DirectX\UserGpuPreferences'
    $cur = [string](Get-RegValue $key 'DirectXUserGlobalSettings')
    $map = [ordered]@{}
    foreach ($pair in ($cur -split ';')) { if ($pair -match '^([^=]+)=(.*)$') { $map[$matches[1]] = $matches[2] } }
    $map['SwapEffectUpgradeEnable'] = '1'
    $map['VRROptimizeEnable'] = '1'
    $new = (($map.Keys | ForEach-Object { $_ + '=' + $map[$_] }) -join ';') + ';'
    Set-Reg $key 'DirectXUserGlobalSettings' $new 'String'
    Write-Log 'Fenstermodus-Optimierung und VRR an' Ok
}

Add-Tweak -Id 'g_hags' -Cat $CatGame -Title 'Hardwarebeschleunigte GPU-Planung (HAGS) aktivieren' `
    -Hint 'Braucht GTX 1000 / RX 5600 oder neuer und aktuellen Treiber. Voraussetzung für DLSS Frame Generation (nur RTX 40/50 - RTX 20/30 haben keine Frame Generation). Neustart nötig.' -Do {
    Set-Reg 'HKLM\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' 'HwSchMode' 2
    $script:NeedReboot = $true; Write-Log 'HAGS aktiviert' Ok
}

Add-Tweak -Id 'g_hvci' -Cat $CatGame -Title 'Speicher-Integrität (Kernisolierung/HVCI) abschalten  -  SICHERHEITSFUNKTION' `
    -Hint 'Bringt in Spielen messbar mehr FPS (typisch 3-10 %), senkt aber den Schutz vor Kernel-Schadcode. Auf Firmenrechnern nicht empfohlen. Neustart nötig.' -Do {
    Set-Reg 'HKLM\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity' 'Enabled' 0
    $script:NeedReboot = $true
    Write-Log 'Speicher-Integrität wird beim nächsten Start abgeschaltet (sofern nicht per Richtlinie/UEFI-Sperre erzwungen)' Ok
}

# --------------------------------------------------------------------- 4.9 NETZWERK ---
function Backup-Network {
    if ($script:NetSaved) { return }
    $script:NetSaved = $true
    $out = Get-OutDir
    & netsh.exe int tcp show global > (Join-Path $out 'tcp_global_vorher.txt') 2>&1
    & ipconfig.exe /all > (Join-Path $out 'ipconfig_vorher.txt') 2>&1
    $csv = Join-Path $out 'NIC_Advanced_vorher.csv'
    Get-NetAdapterAdvancedProperty -ErrorAction SilentlyContinue |
        Select-Object Name, RegistryKeyword, @{ n = 'RegistryValue'; e = { $_.RegistryValue -join '' } } |
        Export-Csv -Path $csv -NoTypeInformation -Encoding $(if ($PSVersionTable.PSVersion.Major -ge 7) { 'utf8BOM' } else { 'UTF8' })
}

Add-Tweak -Id 'n_tcp' -Cat $CatNet -On $true -Title 'TCP auf bewährte Werte: Autotuning normal, RSS an, Heuristik aus' `
    -Hint 'Windows 11 bringt gute Standardwerte mit; hier wird nur sichergestellt, dass kein "Tuning-Tool" sie verstellt hat.' -Do {
    Backup-Network
    & netsh.exe int tcp set global autotuninglevel=normal *> $null
    & netsh.exe int tcp set global rss=enabled *> $null
    & netsh.exe int tcp set heuristics disabled *> $null
    Write-Log 'TCP-Grundwerte gesetzt' Ok
}

Add-Tweak -Id 'n_smb' -Cat $CatNet -On $true -Title 'Netzwerk-Drosselung bei Multimedia aus, SMB ohne Bandbreitenbremse' -Hint 'Hilft bei Netzlaufwerken/NAS und parallelem Streaming.' -Do {
    Set-Reg 'HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' 'NetworkThrottlingIndex' -1
    Set-Reg 'HKLM\SYSTEM\CurrentControlSet\Services\LanmanWorkstation\Parameters' 'DisableBandwidthThrottling' 1
    Set-Reg 'HKLM\SYSTEM\CurrentControlSet\Services\LanmanWorkstation\Parameters' 'DisableLargeMtu' 0
    $script:NeedReboot = $true; Write-Log 'Drosselung aus' Ok
}

Add-Tweak -Id 'n_power' -Cat $CatNet -On $true -Title 'WLAN auf maximale Leistung, EEE/Green-Ethernet der Netzwerkkarte aus' -Do {
    Backup-Network
    Set-Power 19cbb8fa-5279-450e-9fac-8a3d5fedd0c1 12bbebe6-58d6-4636-95bb-3217ef867c1a 0 -AcOnly:(Test-LaptopLimits)
    & powercfg.exe /setactive SCHEME_CURRENT *> $null
    $kw = '*EEE', 'EEELinkAdvertisement', 'EnableGreenEthernet', 'GreenEthernet', 'AdvancedEEE', 'ULPMode', 'PowerSavingMode'
    $n = 0
    Get-NetAdapter -Physical -ErrorAction SilentlyContinue | Get-NetAdapterAdvancedProperty -ErrorAction SilentlyContinue |
        Where-Object { $kw -contains $_.RegistryKeyword -and ([string]($_.RegistryValue -join '')) -ne '0' } | ForEach-Object {
            Write-Log ($_.Name + ': ' + $_.DisplayName + ' -> aus')
            Set-NetAdapterAdvancedProperty -Name $_.Name -RegistryKeyword $_.RegistryKeyword -RegistryValue 0 -ErrorAction SilentlyContinue
            $n++
        }
    if ($n -gt 0) { Add-Undo ('powershell -nop -c "Import-Csv ''' + (Join-Path (Get-OutDir) 'NIC_Advanced_vorher.csv') + ''' | ForEach-Object { Set-NetAdapterAdvancedProperty -Name $_.Name -RegistryKeyword $_.RegistryKeyword -RegistryValue $_.RegistryValue -ErrorAction SilentlyContinue }"') }
    Write-Log 'Stromsparfunktionen der Netzwerkadapter aus' Ok
}

Add-Tweak -Id 'n_sleep' -Cat $CatNet -Title 'Netzwerkadapter nie in den Ruhezustand schicken' -Hint 'Hilft bei LAN-/WLAN-Abbrüchen, kostet auf Laptops Akku. Neustart nötig.' -Do {
    $guids = @(Get-NetAdapter -Physical -ErrorAction SilentlyContinue | ForEach-Object { $_.InterfaceGuid })
    Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e972-e325-11ce-bfc1-08002be10318}' -ErrorAction SilentlyContinue | ForEach-Object {
        $id = (Get-ItemProperty -Path $_.PSPath -ErrorAction SilentlyContinue).NetCfgInstanceId
        if ($id -and $guids -contains $id) { Set-Reg $_.Name 'PnPCapabilities' 24 }
    }
    $script:NeedReboot = $true; Write-Log 'Adapter-Ruhezustand aus' Ok
}

Add-Tweak -Id 'n_dns' -Cat $CatNet -Title 'DNS-Server mit verschlüsselten Anfragen (DoH)' -Choices @('Cloudflare 1.1.1.1', 'Quad9 9.9.9.9 (mit Schadseiten-Filter)', 'Google 8.8.8.8') `
    -Hint 'Gilt für alle aktiven physischen Adapter.' `
    -SkipIf { if ($script:Sys.IsDomain) { 'Rechner ist Domänenmitglied - öffentliche DNS-Server würden die Domänenauflösung brechen' } } -Do {
    param($t)
    $sets = @{
        'Cloudflare' = @('1.1.1.1', '1.0.0.1', 'https://cloudflare-dns.com/dns-query', '2606:4700:4700::1111', '2606:4700:4700::1001')
        'Quad9'      = @('9.9.9.9', '149.112.112.112', 'https://dns.quad9.net/dns-query', '2620:fe::fe', '2620:fe::9')
        'Google'     = @('8.8.8.8', '8.8.4.4', 'https://dns.google/dns-query', '2001:4860:4860::8888', '2001:4860:4860::8844')
    }
    $name = ([string]$t.Choice -split ' ')[0]
    if (-not $sets.ContainsKey($name)) { $name = 'Cloudflare' }
    $s = $sets[$name]
    Backup-Network
    Add-Undo 'powershell -nop -c "Get-NetAdapter -Physical | Where-Object Status -eq ''Up'' | ForEach-Object { Set-DnsClientServerAddress -InterfaceIndex $_.ifIndex -ResetServerAddresses }"'
    foreach ($a in @(Get-NetAdapter -Physical -ErrorAction SilentlyContinue | Where-Object { $_.Status -eq 'Up' })) {
        Set-DnsClientServerAddress -InterfaceIndex $a.ifIndex -ServerAddresses $s[0], $s[1] -ErrorAction SilentlyContinue
        # IPv6-Server dazu, sofern IPv6 auf dem Adapter aktiv ist (sonst bleibt es bei IPv4)
        $v6 = $false
        if (Get-NetAdapterBinding -Name $a.Name -ComponentID ms_tcpip6 -ErrorAction SilentlyContinue | Where-Object { $_.Enabled }) {
            try { Set-DnsClientServerAddress -InterfaceIndex $a.ifIndex -ServerAddresses $s[0], $s[1], $s[3], $s[4] -ErrorAction Stop; $v6 = $true } catch { }
        }
        foreach ($ip in $s[0], $s[1]) {
            $k = 'HKLM\SYSTEM\CurrentControlSet\Services\Dnscache\InterfaceSpecificParameters\' + $a.InterfaceGuid + '\DohInterfaceSettings\Doh\' + $ip
            Set-Reg $k 'DohFlags' 2 'QWord'
            Set-Reg $k 'DohTemplate' $s[2] 'String'
        }
        if ($v6) {
            foreach ($ip in $s[3], $s[4]) {
                $k = 'HKLM\SYSTEM\CurrentControlSet\Services\Dnscache\InterfaceSpecificParameters\' + $a.InterfaceGuid + '\DohInterfaceSettings\Doh6\' + $ip
                Set-Reg $k 'DohFlags' 2 'QWord'
                Set-Reg $k 'DohTemplate' $s[2] 'String'
            }
        }
    }
    Clear-DnsClientCache -ErrorAction SilentlyContinue
    Write-Log ('DNS auf ' + $name + ' mit DoH gesetzt - prüfen unter Einstellungen > Netzwerk > Adapter > DNS-Serverzuweisung') Ok
}

Add-Tweak -Id 'n_nagle' -Cat $CatNet -Title 'Nagle-Algorithmus aus (TcpAckFrequency/TCPNoDelay)' -Hint 'Nur für ältere Online-Spiele mit TCP relevant; die meisten aktuellen Spiele nutzen UDP. Neustart nötig.' -Do {
    Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces' -ErrorAction SilentlyContinue | ForEach-Object {
        Set-Reg $_.Name 'TcpAckFrequency' 1
        Set-Reg $_.Name 'TCPNoDelay' 1
    }
    $script:NeedReboot = $true; Write-Log 'Nagle aus' Ok
}

Add-Tweak -Id 'n_exp' -Cat $CatNet -Title 'Experimentell: RSC aus, ECN an' -Hint 'Für Gigabit-LAN/NAS; etwas mehr CPU-Last.' -Do {
    Set-NetOffloadGlobalSetting -ReceiveSegmentCoalescing Disabled -ErrorAction SilentlyContinue
    & netsh.exe int tcp set global ecncapability=enabled *> $null
    Add-Undo 'powershell -nop -c "Set-NetOffloadGlobalSetting -ReceiveSegmentCoalescing Enabled"'
    Add-Undo 'netsh int tcp set global ecncapability=default'
    Write-Log 'RSC aus, ECN an' Ok
}

Add-Tweak -Id 'n_report' -Cat $CatNet -Title 'WLAN-Diagnosebericht erstellen und öffnen' -Do {
    & netsh.exe wlan show wlanreport *> $null
    $f = Join-Path $env:ProgramData 'Microsoft\Windows\WlanReport\wlan-report-latest.html'
    if (Test-Path -LiteralPath $f) { Copy-Item -LiteralPath $f -Destination (Get-OutDir) -Force; Open-Url $f; Write-Log ('WLAN-Bericht: ' + $f) Ok }
    else { Write-Log 'Kein WLAN-Adapter gefunden' }
}

Add-Tweak -Id 'n_reset' -Cat $CatNet -Title 'Netzwerkstack komplett zurücksetzen (Winsock/IP)' -Hint 'Notfallmaßnahme: setzt auch statische IP-Adressen zurück. Neustart nötig.' -Do {
    & netsh.exe winsock reset *> $null
    & netsh.exe int ip reset (Join-Path (Get-OutDir) 'ip_reset.log') *> $null
    $script:NeedReboot = $true; Write-Log 'Netzwerkstack zurückgesetzt' Ok
}

# --------------------------------------------------------------------- 4.10 KOMFORT ---
Add-Tweak -Id 'k_explorer' -Cat $CatComfort -Title 'Explorer: Datei-Endungen zeigen, Start in "Dieser PC", Galerie ausblenden' -Do {
    Set-Reg $ADV 'HideFileExt' 0
    Set-Reg $ADV 'LaunchTo' 1
    Set-Reg 'HKCU\Software\Classes\CLSID\{e88865ea-0e1c-4e20-9aa6-edcd0212c87c}' 'System.IsPinnedToNameSpaceTree' 0
    Write-Log 'Explorer angepasst' Ok
}
Add-Tweak -Id 'k_taskbar' -Cat $CatComfort -Title 'Taskleiste: Sekunden in der Uhr, "Task beenden" im Rechtsklick-Menü' -Do {
    Set-Reg $ADV 'ShowSecondsInSystemClock' 1
    Set-Reg ($ADV + '\TaskbarDeveloperSettings') 'TaskbarEndTask' 1
    Write-Log 'Taskleiste angepasst' Ok
}
Add-Tweak -Id 'k_menu' -Cat $CatComfort -Title 'Klassisches Rechtsklick-Menü wie unter Windows 10' -Do {
    $k = 'HKCU\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}'
    $full = Resolve-RegKey $k
    if (-not (Test-Path -LiteralPath ('Registry::' + $full + '\InprocServer32'))) {
        [Microsoft.Win32.Registry]::SetValue($full + '\InprocServer32', '', '', [Microsoft.Win32.RegistryValueKind]::String)
        Add-Undo ('reg delete "' + $full + '" /f')
    }
    Write-Log 'Klassisches Kontextmenü aktiv (nach Explorer-Neustart)' Ok
}
Add-Tweak -Id 'k_longpath' -Cat $CatComfort -Title 'Lange Dateipfade über 260 Zeichen erlauben' -Do {
    Set-Reg 'HKLM\SYSTEM\CurrentControlSet\Control\FileSystem' 'LongPathsEnabled' 1; Write-Log 'Lange Pfade erlaubt' Ok
}
Add-Tweak -Id 'k_keys' -Cat $CatComfort -Title 'Einrastfunktion und andere Tastatur-Hilfen (5x Umschalt) abschalten' -Do {
    Set-Reg 'HKCU\Control Panel\Accessibility\StickyKeys' 'Flags' '506' 'String'
    Set-Reg 'HKCU\Control Panel\Accessibility\ToggleKeys' 'Flags' '58' 'String'
    Set-Reg 'HKCU\Control Panel\Accessibility\Keyboard Response' 'Flags' '122' 'String'
    Write-Log 'Tastatur-Hilfen aus' Ok
}
Add-Tweak -Id 'k_godmode' -Cat $CatComfort -Title 'God-Mode-Ordner (alle Einstellungen) auf dem Desktop anlegen' -Do {
    New-Item -ItemType Directory -Path (Join-Path $script:User.Desktop 'GodMode.{ED7BA470-8E54-465E-825C-99712043E01C}') -Force -ErrorAction SilentlyContinue | Out-Null
    Write-Log 'God Mode angelegt' Ok
}
Add-Tweak -Id 'k_restart' -Cat $CatComfort -Title 'Explorer neu starten, damit die Änderungen sichtbar werden' -Do {
    # Windows startet die Shell selbst neu - mit normalen Rechten. Ein eigenes "start explorer"
    # aus dem Admin-Kontext würde eine zweite, erhöhte Instanz erzeugen.
    Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 4
    if (-not (Get-Process -Name explorer -ErrorAction SilentlyContinue)) { Write-Log 'Shell startet nicht von selbst: Strg+Umschalt+Esc > Neuen Task ausführen > explorer.exe' Warn }
}

# ------------------------------------------------------------------------ 4.11 APPS ---
Add-Tweak -Id 'x_apps' -Cat $CatApps -Title 'Vorinstallierte Apps für alle Benutzer entfernen' `
    -Hint 'Bing News/Wetter/Suche, Hilfe, Tipps, Office-Hub, Solitaire, Kontakte, Feedback-Hub, Power Automate, Cortana, Clipchamp, Mixed Reality, 3D-Viewer, Skype, Copilot-App, Karten, Dev Home, Candy Crush, TikTok, Disney, Facebook, Instagram, Spotify, Netflix, Prime Video, LinkedIn, Twitter.  NICHT entfernt: Teams, Store, Rechner, Fotos, Editor, Paint, Medienplayer, Xbox, Smartphone-Link, Outlook, Kurznotizen, Snipping Tool. - NICHT über Rueckgaengig.cmd umkehrbar (Apps bei Bedarf im Microsoft Store neu installieren).' -Do {
    $apps = 'Microsoft.BingNews', 'Microsoft.BingWeather', 'Microsoft.BingSearch', 'Microsoft.GetHelp', 'Microsoft.Getstarted', 'Microsoft.MicrosoftOfficeHub',
    'Microsoft.MicrosoftSolitaireCollection', 'Microsoft.People', 'Microsoft.WindowsFeedbackHub', 'Microsoft.PowerAutomateDesktop', 'Microsoft.549981C3F5F10',
    'Clipchamp.Clipchamp', 'Microsoft.MixedReality.Portal', 'Microsoft.Microsoft3DViewer', 'Microsoft.SkypeApp', 'Microsoft.Copilot', 'Microsoft.WindowsMaps',
    'Microsoft.OneConnect', 'Microsoft.Windows.DevHome', '*CandyCrush*', '*TikTok*', '*Disney*', '*Facebook*', '*Instagram*', '*Spotify*', '*Netflix*',
    '*AmazonPrimeVideo*', '*LinkedIn*', '*Twitter*'
    $prov = @(Get-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue)
    foreach ($n in $apps) {
        $found = $false
        foreach ($p in @(Get-AppxPackage -AllUsers -Name $n -ErrorAction SilentlyContinue)) {
            $found = $true
            try { $p | Remove-AppxPackage -AllUsers -ErrorAction Stop } catch { }
        }
        foreach ($p in @($prov | Where-Object { $_.DisplayName -like $n })) {
            $found = $true
            try { Remove-AppxProvisionedPackage -Online -PackageName $p.PackageName -ErrorAction Stop | Out-Null } catch { }
        }
        if ($found) { Write-Log ('entfernt: ' + $n) Ok }
    }
    Write-Log 'Fertig - alles bei Bedarf über den Microsoft Store wieder installierbar.'
}

# ====================================================================== 4.12 NVIDIA ===
# Grundlage: NVIDIA Profile Inspector (github.com/Orbmu2k/nvidiaProfileInspector, MIT-Lizenz).
# Die Einstellungs-IDs stammen aus dessen CustomSettingNames.xml (Version 3.0.2.1).
# Feste Version mit Prüfsumme; für eine neuere Version URL und SHA-256 aus dem GitHub-Release eintragen.
# Liegt nvidiaProfileInspector.exe bereits in Tools\nvidiaProfileInspector, wird nichts heruntergeladen.
$CatNv  = 'NVIDIA'
$CatRdp = 'Remote Desktop'
$CatHw  = 'Komponenten'

$script:NpiVersion  = '3.0.2.1'
$script:NpiUrl      = 'https://github.com/Orbmu2k/nvidiaProfileInspector/releases/download/v3.0.2.1/nvidiaProfileInspector.zip'
$script:NpiSha256   = '88DCF3514111E8DE630688467C03C36D8C2A8AD9EBC8073F27C069F82B75BB40'
$script:NpiDir      = Join-Path $script:Root 'Tools\nvidiaProfileInspector'
$script:NpiBackedUp = $false

function Get-Npi {
    $exe = Join-Path $script:NpiDir 'nvidiaProfileInspector.exe'
    if (Test-Path -LiteralPath $exe) { return $exe }
    Write-Log ('Lade NVIDIA Profile Inspector ' + $script:NpiVersion + ' von GitHub ...')
    $zip = Join-Path (Get-OutDir) 'nvidiaProfileInspector.zip'
    $pp = $ProgressPreference
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        $ProgressPreference = 'SilentlyContinue'
        Invoke-WebRequest -Uri $script:NpiUrl -OutFile $zip -UseBasicParsing -ErrorAction Stop
    }
    catch {
        Write-Log ('Download fehlgeschlagen: ' + $_.Exception.Message) Err
        Write-Log ('Alternativ das Archiv von Hand nach ' + $script:NpiDir + ' entpacken: ' + $script:NpiUrl)
        return $null
    }
    finally { $ProgressPreference = $pp }
    $hash = (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash
    if ($hash -ne $script:NpiSha256) {
        Write-Log ('Prüfsumme stimmt nicht (' + $hash + ') - Datei wird verworfen.') Err
        Remove-Item -LiteralPath $zip -Force -ErrorAction SilentlyContinue
        return $null
    }
    New-Item -ItemType Directory -Path $script:NpiDir -Force | Out-Null
    Expand-Archive -LiteralPath $zip -DestinationPath $script:NpiDir -Force
    if (Test-Path -LiteralPath $exe) { Write-Log ('Profile Inspector bereit: ' + $exe) Ok; return $exe }
    Write-Log 'nvidiaProfileInspector.exe nicht im Archiv gefunden' Err
    return $null
}

# Exportiert alle angepassten Profile (Schalter -exportCustomized); die Datei landet neben der exe.
function Export-NvCustomized {
    param([string]$Exe)
    $since = (Get-Date).AddSeconds(-2)
    [void](Start-Process -FilePath $Exe -ArgumentList '-exportCustomized' -Wait -PassThru -WindowStyle Minimized)
    return (Get-ChildItem -LiteralPath (Split-Path -Parent $Exe) -Filter 'CustomProfiles_*.nip' -File -ErrorAction SilentlyContinue |
            Where-Object { $_.LastWriteTime -ge $since } | Sort-Object LastWriteTime -Descending | Select-Object -First 1)
}

function Get-NipBaseProfile {
    param([string]$Path)
    try {
        [xml]$x = Get-Content -LiteralPath $Path -Raw -ErrorAction Stop
        return (@($x.ArrayOfProfile.Profile) | Where-Object { $_ -and $_.ProfileName -eq 'Base Profile' } | Select-Object -First 1)
    }
    catch { return $null }
}

function ConvertTo-NipText {
    param([string]$ProfileXml)
    return ('<?xml version="1.0" encoding="utf-16"?>' + "`r`n<ArrayOfProfile>`r`n" + $ProfileXml + "`r`n</ArrayOfProfile>")
}

# Settings: Liste von @{ Id = <SettingID>; Value = <Zahl>; Name = '...'; Text = '...' }
function New-NipBaseXml {
    param([object[]]$Settings)
    $s = '<Profile><ProfileName>Base Profile</ProfileName><Executeables /><Settings>'
    foreach ($x in $Settings) {
        $s += '<ProfileSetting><SettingNameInfo>' + [Security.SecurityElement]::Escape([string]$x.Name) + '</SettingNameInfo>' +
              '<SettingID>' + ([uint64]$x.Id) + '</SettingID><SettingValue>' + ([uint64]$x.Value) + '</SettingValue><ValueType>Dword</ValueType></ProfileSetting>'
    }
    return ($s + '</Settings></Profile>')
}

# Sichert einmal pro Lauf und legt die Rückgängig-Datei an (Basisprofil wie vorher bzw. Treiberstandard).
function Backup-NvProfile {
    param([string]$Exe)
    if ($script:NpiBackedUp) { return }
    $script:NpiBackedUp = $true
    $out = Get-OutDir
    $base = $null
    $f = Export-NvCustomized $Exe
    if ($f) {
        $dst = Join-Path $out 'NVIDIA_Profile_vorher.nip'
        Move-Item -LiteralPath $f.FullName -Destination $dst -Force
        $base = Get-NipBaseProfile $dst
        Write-Log ('Sicherung der angepassten NVIDIA-Profile: ' + $dst) Ok
    }
    else { Write-Log 'Bisher keine angepassten NVIDIA-Profile - Rückgängig setzt das Basisprofil auf Treiberstandard.' }
    $profXml = '<Profile><ProfileName>Base Profile</ProfileName><Executeables /><Settings /></Profile>'
    if ($base) { $profXml = $base.OuterXml }
    $undo = Join-Path $out 'NVIDIA_Basisprofil_Rueckgaengig.nip'
    Set-Content -LiteralPath $undo -Value (ConvertTo-NipText $profXml) -Encoding Unicode
    Add-Undo ('"' + $Exe + '" -silentImport -replaceImport "' + $undo + '"')
}

# Schreibt Werte ins globale Basisprofil (Merge, andere Einstellungen bleiben) und kontrolliert das Ergebnis.
function Set-NvBase {
    param([object[]]$Settings, [string]$Tag)
    $exe = Get-Npi
    if (-not $exe) { return }
    Backup-NvProfile $exe
    $nip = Join-Path (Get-OutDir) ('NVIDIA_' + $Tag + '.nip')
    Set-Content -LiteralPath $nip -Value (ConvertTo-NipText (New-NipBaseXml $Settings)) -Encoding Unicode
    [void](Start-Process -FilePath $exe -ArgumentList @('-silentImport', '-mergeImport', ('"' + $nip + '"')) -Wait -PassThru -WindowStyle Minimized)
    $chk = Export-NvCustomized $exe
    if (-not $chk) { Write-Log 'Import ausgeführt, Kontrolle nicht möglich (Export ohne Ergebnis)' Warn; return }
    $base = Get-NipBaseProfile $chk.FullName
    Remove-Item -LiteralPath $chk.FullName -Force -ErrorAction SilentlyContinue
    $now = @{}
    if ($base) { foreach ($p in @($base.Settings.ProfileSetting)) { if ($p) { $now[[string]$p.SettingID] = [string]$p.SettingValue } } }
    foreach ($x in $Settings) {
        $k = [string]([uint64]$x.Id); $want = [string]([uint64]$x.Value)
        if ($now[$k] -eq $want) { Write-Log ($x.Name + ': ' + $x.Text) Ok }
        elseif (-not $now.ContainsKey($k) -and [uint64]$x.Value -eq 0) { Write-Log ($x.Name + ': ' + $x.Text + ' (Treiberstandard)') Ok }
        else { Write-Log ($x.Name + ': nicht übernommen - der installierte Treiber kennt die Einstellung evtl. nicht') Warn }
    }
}

$NvSkip = { if (-not $script:Sys.HasNvidia) { 'keine NVIDIA-Grafikkarte gefunden' } }

Add-Tweak -Id 'nv_base' -Cat $CatNv -On $true -Title 'Treiberprofil global: Low Latency an, Shader-Cache unbegrenzt, Ansel aus' `
    -Hint 'Entspricht der NVIDIA-Systemsteuerung (3D-Einstellungen global). Spiele mit NVIDIA Reflex nutzen automatisch Reflex statt Low Latency.' `
    -SkipIf $NvSkip -Do {
    Set-NvBase -Tag 'Basis' -Settings @(
        @{ Id = 0x007BA09E; Value = 1; Name = 'Max. vorgerenderte Bilder'; Text = '1 (Low Latency an)' },
        @{ Id = 0x0005F543; Value = 1; Name = 'Low Latency (Anzeige Systemsteuerung)'; Text = 'An' },
        @{ Id = 0x10835000; Value = 0; Name = 'Ultra Low Latency'; Text = 'aus (Ultra begrenzt die FPS bei G-Sync/V-Sync)' },
        @{ Id = 0x00AC8497; Value = 4294967295; Name = 'Shader-Cache-Größe'; Text = 'unbegrenzt (weniger Nachladeruckler)' },
        @{ Id = 0x1075D972; Value = 0; Name = 'NVIDIA Ansel'; Text = 'aus (wird sonst in jedes Spiel geladen)' }
    )
}

Add-Tweak -Id 'nv_power' -Cat $CatNv -Title 'Energieverwaltung der Grafikkarte (global)' `
    -Hint '"Maximale Leistung" hält den Takt auch am Desktop hoch: mehr Strom, Wärme und Lüfter. Für Spiele-PCs sinnvoll, auf Laptops nicht.' `
    -Choices @('Maximale Leistung bevorzugen', 'Normal (Treiberstandard)') -SkipIf $NvSkip -Do {
    param($t)
    $v = 5; $txt = 'Normal'
    if ($t.Choice -like 'Maximale*') { $v = 1; $txt = 'Maximale Leistung bevorzugen' }
    Set-NvBase -Tag 'Energie' -Settings @(@{ Id = 0x1057EB71; Value = $v; Name = 'Energieverwaltung'; Text = $txt })
}

Add-Tweak -Id 'nv_dlss' -Cat $CatNv -Title 'DLSS: neueste installierte DLSS-Version und Preset erzwingen (Super Resolution + Ray Reconstruction)' `
    -Hint 'Wirkt in Spielen mit DLSS 2 oder neuer, manche Spiele sperren den Override; bei Anti-Cheat-Spielen erst testen. RTX 20/30: keine Frame Generation.' `
    -Choices @('Neueste Version, empfohlenes Preset', 'Neueste Version, Preset K (Transformer Gen 1, auf RTX 30 günstiger als Gen 2)', 'Override aus (Spiel entscheidet)') -SkipIf $NvSkip -Do {
    param($t)
    $on = 1; $sr = 16777215; $txt = 'empfohlenes Preset'
    if ($t.Choice -like '*Preset K*') { $sr = 11; $txt = 'Preset K' }
    if ($t.Choice -like 'Override aus*') { $on = 0; $sr = 0; $txt = 'aus' }
    $rr = 16777215; if ($on -eq 0) { $rr = 0 }
    Set-NvBase -Tag 'DLSS' -Settings @(
        @{ Id = 0x10E41E01; Value = $on; Name = 'DLSS-SR Override'; Text = $(if ($on) { 'neueste installierte Version' } else { 'aus' }) },
        @{ Id = 0x10E41E02; Value = $on; Name = 'DLSS-RR Override'; Text = $(if ($on) { 'neueste installierte Version' } else { 'aus' }) },
        @{ Id = 0x10E41DF3; Value = $sr; Name = 'DLSS-SR Preset'; Text = $txt },
        @{ Id = 0x10E41DF7; Value = $rr; Name = 'DLSS-RR Preset'; Text = $(if ($on) { 'empfohlenes Preset' } else { 'aus' }) }
    )
    if ($on) { Write-Log 'Kontrolle im Spiel: NVIDIA-App-Overlay (Alt+Z > Statistik) oder DLSS-Indikator zeigt Version und Preset.' }
}

Add-Tweak -Id 'nv_tex' -Cat $CatNv -Title 'Texturfilterung - Qualität: Hohe Leistung' `
    -Hint 'Kaum sichtbarer Unterschied, wenige Prozent mehr FPS. Empfehlung aus PC-Tuning - selbst vergleichen.' -SkipIf $NvSkip -Do {
    Set-NvBase -Tag 'Textur' -Settings @(@{ Id = 0x00CE2691; Value = 20; Name = 'Texturfilterung - Qualität'; Text = 'Hohe Leistung' })
}

Add-Tweak -Id 'nv_gui' -Cat $CatNv -Title 'NVIDIA Profile Inspector öffnen (Einstellungen pro Spiel von Hand)' -SkipIf $NvSkip -Do {
    $exe = Get-Npi
    if ($exe -and -not $script:User.Other) { Start-Process -FilePath $exe; Write-Log 'Profile Inspector gestartet' Ok }
    elseif ($exe) { Write-Log ('Läuft unter anderem Konto - bitte selbst starten: ' + $exe) Warn }
}

# ============================================================== 4.13 REMOTE DESKTOP ===
# Umleitungen (Zwischenablage, Laufwerke, Drucker ...) sperrt das RDP-Ziel über diese Werte (1 = gesperrt),
# entweder als Richtlinie (GPO/lokal) oder direkt an der Verbindung RDP-Tcp.
$script:RdpRedir = @(
    @{ Name = 'fDisableClip';         Text = 'Zwischenablage (Text, Bilder, Dateien)' },
    @{ Name = 'fDisableCdm';          Text = 'Laufwerke' },
    @{ Name = 'fDisableCpm';          Text = 'Drucker' },
    @{ Name = 'fDisableCam';          Text = 'Audiowiedergabe' },
    @{ Name = 'fDisableAudioCapture'; Text = 'Mikrofon' },
    @{ Name = 'fDisableCameraRedir';  Text = 'Kamera' },
    @{ Name = 'fDisablePNPRedir';     Text = 'Plug-and-Play-Geräte (z. B. Handy, MTP)' },
    @{ Name = 'fDisableCcm';          Text = 'COM-Anschlüsse' },
    @{ Name = 'fDisableLPT';          Text = 'LPT-Anschlüsse' }
)
$script:RdpTsPol = 'HKLM\SOFTWARE\Policies\Microsoft\Windows NT\Terminal Services'
$script:RdpTcp   = 'HKLM\SYSTEM\CurrentControlSet\Control\Terminal Server\WinStations\RDP-Tcp'

# Liefert je Umleitung, ob und wo sie gesperrt ist.
function Get-RdpRedirState {
    foreach ($r in $script:RdpRedir) {
        $pol = (Get-RegValue $script:RdpTsPol $r.Name) -eq 1
        $tcp = (Get-RegValue $script:RdpTcp $r.Name) -eq 1
        $where = @(); if ($pol) { $where += 'Richtlinie' }; if ($tcp) { $where += 'Verbindung RDP-Tcp' }
        [pscustomobject]@{ Name = $r.Name; Text = $r.Text; Pol = $pol; Tcp = $tcp; Blocked = ($pol -or $tcp); Where = ($where -join ' + ') }
    }
}

Add-Tweak -Id 'r_host' -Cat $CatRdp -Title 'Dieser PC als RDP-Ziel: 60 FPS, Grafikkarte, H.264/AVC 444 mit Hardware-Kodierung, UDP, Umleitungen' `
    -Hint 'Standard sind 30 FPS und Software-Rendering. Wirkt nach Neustart. Gesperrte Umleitungen (Zwischenablage, Laufwerke, Drucker, Audio ...) werden angezeigt und nur nach Rückfrage freigegeben. Auf Domänen-PCs kann eine GPO die Werte überschreiben.' `
    -SkipIf { if ($script:Sys.EditionId -match '^Core') { 'Windows Home kann kein Remote-Desktop-Ziel sein' } } -Do {
    $ts = 'HKLM\SOFTWARE\Policies\Microsoft\Windows NT\Terminal Services'
    Set-RegRows @(
        @($ts, 'bEnumerateHWBeforeSW', 1),
        @($ts, 'AVC444ModePreferred', 1),
        @($ts, 'AVCHardwareEncodePreferred', 1),
        @($ts, 'SelectTransport', 0),
        @('HKLM\SYSTEM\CurrentControlSet\Control\Terminal Server\WinStations', 'DWMFRAMEINTERVAL', 15)
    )
    Write-Log 'Grafikkarte für RDP-Sitzungen, AVC 444, Hardware-Kodierung, UDP+TCP, 60 FPS gesetzt' Ok
    if ((Get-RegValue 'HKLM\SYSTEM\CurrentControlSet\Control\Terminal Server' 'fDenyTSConnections') -eq 1) {
        Write-Log 'Remote Desktop ist hier ausgeschaltet - die Werte wirken, sobald es eingeschaltet wird.' Warn
    }
    else {
        $tcp = Get-NetFirewallRule -Name 'RemoteDesktop-UserMode-In-TCP' -ErrorAction SilentlyContinue
        $udp = Get-NetFirewallRule -Name 'RemoteDesktop-UserMode-In-UDP' -ErrorAction SilentlyContinue
        if ($tcp -and $udp -and [string]$tcp.Enabled -eq 'True' -and [string]$udp.Enabled -ne 'True') {
            Enable-NetFirewallRule -Name 'RemoteDesktop-UserMode-In-UDP'
            Add-Undo 'powershell -nop -c "Disable-NetFirewallRule -Name RemoteDesktop-UserMode-In-UDP"'
            Write-Log 'Windows-Firewall: RDP über UDP 3389 freigegeben (TCP war bereits frei)' Ok
        }
    }
    $blk = @(Get-RdpRedirState | Where-Object { $_.Blocked })
    if ($blk.Count -eq 0) { Write-Log 'Umleitungen (Zwischenablage, Laufwerke, Drucker, Audio ...): hier nicht gesperrt' Ok }
    else {
        foreach ($b in $blk) { Write-Log ('Umleitung gesperrt: ' + $b.Text + '  [' + $b.Where + ']') Warn }
        if ($script:Sys.IsDomain -and @($blk | Where-Object { $_.Pol }).Count -gt 0) {
            Write-Log 'Domänen-PC: Sperren als Richtlinie kommen meist per GPO - eine lokale Freigabe würde beim nächsten Abgleich wieder überschrieben.' Warn
        }
        if (Confirm-Ask ('    ' + $blk.Count + ' gesperrte Umleitung(en) freigeben? (Sicherheitsabwägung: Zwischenablage und Laufwerke erlauben Datenaustausch mit dem Client)')) {
            foreach ($b in $blk) {
                if ($b.Pol) { Set-Reg $script:RdpTsPol $b.Name 0 }
                if ($b.Tcp) { Set-Reg $script:RdpTcp $b.Name 0 }
            }
            Write-Log 'Umleitungen freigegeben - gilt für neue Sitzungen' Ok
        }
    }
    if ($script:Sys.IsDomain) { Write-Log 'Domänen-PC: mit  gpresult /h bericht.html  prüfen, ob eine GPO dieselben Werte anders setzt.' }
    Write-Log 'Engpass außerhalb von Windows: Läuft RDP über VPN und UDP 3389 kommt nicht durch, fällt RDP auf TCP zurück.'
    $script:NeedReboot = $true
}

Add-Tweak -Id 'r_client' -Cat $CatRdp -Title 'Dieser PC als RDP-Client: UDP sicherstellen, optimierte .rdp-Datei auf dem Desktop' `
    -Hint 'Fragt nach dem Zielrechner und legt eine Verbindungsdatei mit Netzwerk-Autoerkennung, 32 Bit Farbe und dynamischer Auflösung an. Zwischenablage, Ton, Smartcard und Windows Hello/Passkeys sind immer an; Laufwerke, Drucker, Mikrofon/Kamera und Plug-and-Play-Geräte werden abgefragt.' -Do {
    $cl = 'HKLM\SOFTWARE\Policies\Microsoft\Windows NT\Terminal Services\Client'
    if ((Get-RegValue $cl 'fClientDisableUDP') -eq 1) { Set-Reg $cl 'fClientDisableUDP' 0; Write-Log 'UDP war für den RDP-Client abgeschaltet - wieder erlaubt' Ok }
    Write-Host ''
    $target = ([string](Read-Host '    Zielrechner (Name oder IP, leer = Vorlage ohne Adresse)')).Trim()
    $multi = Confirm-Ask '    Alle Monitore verwenden?'
    $drv   = Confirm-Ask '    Lokale Laufwerke im Ziel bereitstellen (inkl. später angeschlossener USB-Sticks)?'
    $prn   = Confirm-Ask '    Lokale Drucker umleiten?'
    $mic   = Confirm-Ask '    Mikrofon und Kamera umleiten (z. B. Teams im Ziel)?'
    $pnp   = Confirm-Ask '    Plug-and-Play-Geräte umleiten (Handy/MTP, sonstige unterstützte USB-Geräte)?'
    $lines = @(
        'screen mode id:i:2', ('use multimon:i:' + $(if ($multi) { 1 } else { 0 })), 'session bpp:i:32',
        'connection type:i:7', 'networkautodetect:i:1', 'bandwidthautodetect:i:1', 'compression:i:1',
        'allow font smoothing:i:1', 'allow desktop composition:i:1', 'disable wallpaper:i:0', 'disable full window drag:i:0',
        'disable menu anims:i:0', 'disable themes:i:0', 'bitmapcachepersistenable:i:1', 'videoplaybackmode:i:1',
        'dynamic resolution:i:1', 'smart sizing:i:0', 'displayconnectionbar:i:1', 'autoreconnection enabled:i:1',
        'audiomode:i:0', 'audioqualitymode:i:0', 'redirectclipboard:i:1', 'authentication level:i:2', 'negotiate security layer:i:1',
        # Umleitungen: Zwischenablage (oben) gilt für Text, Bilder und Dateien
        ('drivestoredirect:s:' + $(if ($drv) { '*' } else { '' })), ('redirectdrives:i:' + $(if ($drv) { 1 } else { 0 })),
        ('redirectprinters:i:' + $(if ($prn) { 1 } else { 0 })),
        ('audiocapturemode:i:' + $(if ($mic) { 1 } else { 0 })), ('camerastoredirect:s:' + $(if ($mic) { '*' } else { '' })),
        ('devicestoredirect:s:' + $(if ($pnp) { '*' } else { '' })),
        'redirectsmartcards:i:1', 'redirectwebauthn:i:1', 'redirectcomports:i:0', 'redirectposdevices:i:0', 'redirectlocation:i:0',
        # Windows-Tastenkombinationen (Alt+Tab, Win) im Vollbild an das Ziel
        'keyboardhook:i:2',
        ('full address:s:' + $target)
    )
    $name = 'RDP_' + $(if ($target) { $target -replace '[^\w\.-]', '_' } else { 'Vorlage' }) + '.rdp'
    $file = Join-Path $script:User.Desktop $name
    try {
        Set-Content -LiteralPath $file -Value $lines -Encoding Unicode -ErrorAction Stop; Write-Log ('Verbindungsdatei: ' + $file) Ok
        $on = @('Zwischenablage', 'Ton', 'Smartcard', 'Windows Hello/Passkeys'); if ($drv) { $on += 'Laufwerke' }; if ($prn) { $on += 'Drucker' }; if ($mic) { $on += 'Mikrofon', 'Kamera' }; if ($pnp) { $on += 'Plug-and-Play-Geräte' }
        Write-Log ('Umleitungen: ' + ($on -join ', ') + '  - das Ziel kann einzelne davon per Richtlinie sperren (dort Prüfung ausführen)')
    }
    catch { Write-Log ('Datei nicht angelegt: ' + $_.Exception.Message) Warn }
}

Add-Tweak -Id 'r_check' -Cat $CatRdp -On $true -Title 'Prüfung: RDP-Einstellungen, Umleitungen und letzte Sitzungen (UDP/TCP, AVC 444, Hardware-Kodierung)' -Do {
    Invoke-RdpCheck
}

function Invoke-RdpCheck {
    $ts = 'HKLM\SOFTWARE\Policies\Microsoft\Windows NT\Terminal Services'
    $fi = Get-RegValue 'HKLM\SYSTEM\CurrentControlSet\Control\Terminal Server\WinStations' 'DWMFRAMEINTERVAL'
    Write-Log ('Remote Desktop eingeschaltet : ' + $(if ((Get-RegValue 'HKLM\SYSTEM\CurrentControlSet\Control\Terminal Server' 'fDenyTSConnections') -eq 1) { 'nein' } else { 'ja' }))
    $fps = '30 FPS (Standard)'
    if ($fi -eq 15) { $fps = '60 FPS' } elseif ($fi) { $fps = 'DWMFRAMEINTERVAL = ' + $fi }
    Write-Log ('Bildrate                     : ' + $fps)
    Write-Log ('Grafikkarte für Sitzungen    : ' + $(if ((Get-RegValue $ts 'bEnumerateHWBeforeSW') -eq 1) { 'ja' } else { 'nein (Software)' }))
    Write-Log ('AVC 444 bevorzugt            : ' + $(if ((Get-RegValue $ts 'AVC444ModePreferred') -eq 1) { 'ja' } else { 'nein' }))
    Write-Log ('Hardware-Kodierung           : ' + $(if ((Get-RegValue $ts 'AVCHardwareEncodePreferred') -eq 1) { 'ja' } else { 'nein' }))
    $udp = Get-NetFirewallRule -Name 'RemoteDesktop-UserMode-In-UDP' -ErrorAction SilentlyContinue
    Write-Log ('Firewall UDP 3389 eingehend  : ' + $(if ($udp) { [string]$udp.Enabled } else { '?' }))
    Write-Log 'Umleitungen in Sitzungen auf diesem PC:'
    foreach ($r in @(Get-RdpRedirState)) {
        if ($r.Blocked) { Write-Log ('  ' + $r.Text.PadRight(42) + ': gesperrt  [' + $r.Where + ']') Warn }
        else { Write-Log ('  ' + $r.Text.PadRight(42) + ': erlaubt') }
    }
    try {
        $ev = @(Get-WinEvent -FilterHashtable @{ LogName = 'Microsoft-Windows-RemoteDesktopServices-RdpCoreTS/Operational'; Id = 131, 162, 170 } -MaxEvents 9 -ErrorAction Stop)
        Write-Log 'Letzte Sitzungsereignisse (131 = Transport, 162 = AVC 444, 170 = Hardware-Kodierung):'
        foreach ($e in $ev) { Write-Log ('  ' + $e.TimeCreated.ToString('dd.MM. HH:mm') + '  [' + $e.Id + ']  ' + (([string]$e.Message -split "`r?`n")[0])) }
    }
    catch { Write-Log 'Noch keine Sitzungsereignisse - die entstehen auf DIESEM Rechner, wenn sich jemand per RDP verbindet.' }
    Write-Log 'In der Sitzung zeigt das Signal-Symbol in der Verbindungsleiste, ob UDP genutzt wird.'
}

# ================================================================= 4.14 KOMPONENTEN ===
# Grundlage: github.com/valleyofdoom/PC-Tuning (PCIe-Lanes/-Generation, Message Signaled Interrupts,
# IRQ-Sharing, ReBAR, Timer-Auflösung). Der Leitfaden mahnt: jede Änderung selbst messen.
function Get-ResourceMap {
    $irq = @{}; $mem = @{}
    $ranges = @{}
    foreach ($m in @(Get-CimInstance Win32_DeviceMemoryAddress -ErrorAction SilentlyContinue)) { $ranges[[string]$m.StartingAddress] = [uint64]$m.EndingAddress - [uint64]$m.StartingAddress + 1 }
    foreach ($a in @(Get-CimInstance Win32_PnPAllocatedResource -ErrorAction SilentlyContinue)) {
        $dev = [string]$a.Dependent.DeviceID
        if (-not $dev) { continue }
        $cls = [string]$a.Antecedent.CimSystemProperties.ClassName
        if ($cls -eq 'Win32_IRQResource' -or (-not $cls -and $null -ne $a.Antecedent.IRQNumber)) {
            if (-not $irq.ContainsKey($dev)) { $irq[$dev] = @() }
            $irq[$dev] += [uint64][uint32]$a.Antecedent.IRQNumber
        }
        elseif ($cls -eq 'Win32_DeviceMemoryAddress') {
            $sz = $ranges[[string]$a.Antecedent.StartingAddress]
            if ($sz) { if (-not $mem.ContainsKey($dev)) { $mem[$dev] = @() }; $mem[$dev] += $sz }
        }
    }
    return @{ Irq = $irq; Mem = $mem }
}

function Get-PciLink {
    param([string]$InstanceId)
    $r = @{}
    foreach ($n in 'CurrentLinkSpeed', 'MaxLinkSpeed', 'CurrentLinkWidth', 'MaxLinkWidth') {
        $r[$n] = (Get-PnpDeviceProperty -InstanceId $InstanceId -KeyName ('DEVPKEY_PciDevice_' + $n) -ErrorAction SilentlyContinue).Data
    }
    return $r
}

function Get-HwDevices {
    return @(Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue | Where-Object {
            $_.InstanceId -like 'PCI\*' -and $_.Status -eq 'OK' -and (
                $_.Class -eq 'Display' -or $_.Class -eq 'Net' -or
                (($_.Class -eq 'SCSIAdapter' -or $_.Class -eq 'HDC') -and $_.FriendlyName -match 'NVM|Express')) })
}

function Invoke-HwCheck {
    $rep = New-Object System.Collections.Generic.List[string]
    $hints = New-Object System.Collections.Generic.List[string]
    function Out-Line([string]$l, [string]$lvl = 'Info') { $rep.Add($l); Write-Log $l $lvl }
    $map = Get-ResourceMap
    Out-Line 'PCIe-Anbindung und Interrupts' Head
    foreach ($d in Get-HwDevices) {
        $l = Get-PciLink $d.InstanceId
        $txt = '?'
        if ($l.CurrentLinkWidth) { $txt = ('x' + $l.CurrentLinkWidth + ' Gen' + $l.CurrentLinkSpeed + '  (max. x' + $l.MaxLinkWidth + ' Gen' + $l.MaxLinkSpeed + ')') }
        $irqs = @($map.Irq[$d.InstanceId])
        $msi = 'unbekannt'
        if ($irqs.Count -gt 0 -and $null -ne $irqs[0]) { $msi = $(if (@($irqs | Where-Object { $_ -ge 2147483648 }).Count -gt 0) { 'MSI' } else { 'Leitungs-IRQ ' + ($irqs -join ',') }) }
        Out-Line (('[' + $d.Class + '] ').PadRight(14) + $d.FriendlyName)
        Out-Line ('              Link: ' + $txt + '   Interrupt: ' + $msi)
        if ($l.CurrentLinkWidth -and $l.MaxLinkWidth -and [int]$l.CurrentLinkWidth -lt [int]$l.MaxLinkWidth) {
            $hints.Add($d.FriendlyName + ': läuft mit x' + $l.CurrentLinkWidth + ' statt x' + $l.MaxLinkWidth + ' Lanes - falscher Steckplatz, Riser-Kabel, mit M.2 geteilte Lanes oder Kontaktproblem.')
        }
        if ($l.CurrentLinkSpeed -and $l.MaxLinkSpeed -and [int]$l.CurrentLinkSpeed -lt [int]$l.MaxLinkSpeed) {
            if ($d.Class -eq 'Display') { $hints.Add($d.FriendlyName + ': PCIe Gen' + $l.CurrentLinkSpeed + ' statt Gen' + $l.MaxLinkSpeed + ' - im Leerlauf normal (Stromsparen). Unter Last erneut prüfen; bleibt es so, im BIOS die PCIe-Generation auf Auto/Maximum stellen.') }
            else { $hints.Add($d.FriendlyName + ': PCIe Gen' + $l.CurrentLinkSpeed + ' statt Gen' + $l.MaxLinkSpeed + ' - Steckplatz kann begrenzen (Chipsatz statt CPU) oder BIOS-Einstellung.') }
        }
        if ($d.Class -eq 'Display' -and $d.FriendlyName -match 'NVIDIA|AMD|Radeon|Arc') {
            $big = 0; foreach ($s in @($map.Mem[$d.InstanceId])) { if ($s -gt $big) { $big = $s } }
            if ($big -gt 0) {
                $gb = [math]::Round($big / 1GB, 1)
                if ($big -gt 512MB) { Out-Line ('              Resizable BAR: aktiv (Fenster ' + $gb + ' GB)') Ok }
                else {
                    Out-Line ('              Resizable BAR: vermutlich aus (größtes Fenster ' + [math]::Round($big / 1MB) + ' MB)') Warn
                    $hints.Add('Resizable BAR vermutlich aus - Gegenprobe: NVIDIA-Systemsteuerung > Hilfe > Systeminformationen. Zum Einschalten im BIOS "Above 4G Decoding" und "Resizable BAR" aktivieren (UEFI/GPT, CSM aus); RTX 3060 Ti/3070 brauchen ggf. ein vBIOS-Update. NVIDIA nutzt ReBAR nur in freigegebenen Spielen.')
                }
            }
        }
    }
    # Geteilte Leitungs-IRQs (MSI-Nummern ab 0x80000000 zählen nicht)
    $byIrq = @{}
    foreach ($dev in $map.Irq.Keys) { foreach ($n in $map.Irq[$dev]) { if ($n -lt 2147483648) { if (-not $byIrq.ContainsKey($n)) { $byIrq[$n] = @() }; $byIrq[$n] += $dev } } }
    foreach ($n in ($byIrq.Keys | Sort-Object)) {
        $devs = @($byIrq[$n] | Select-Object -Unique)
        if ($devs.Count -gt 1 -and @($devs | Where-Object { $_ -like 'PCI\*' }).Count -gt 0) {
            $names = @($devs | ForEach-Object { $p = Get-PnpDevice -InstanceId $_ -ErrorAction SilentlyContinue; if ($p) { $p.FriendlyName } else { $_ } })
            Out-Line ('Geteilter IRQ ' + $n + ': ' + ($names -join ' | ')) Warn
            $hints.Add('IRQ ' + $n + ' wird geteilt - kann Latenz/Mikroruckler verursachen. Für PCIe-Geräte MSI einschalten (Option in diesem Bereich bzw. GoInterruptPolicy).')
        }
    }
    Out-Line 'Arbeitsspeicher' Head
    $mem = @(Get-CimInstance Win32_PhysicalMemory -ErrorAction SilentlyContinue)
    foreach ($m in $mem) { Out-Line (([string]$m.DeviceLocator).PadRight(14) + ' ' + [math]::Round($m.Capacity / 1GB) + ' GB  läuft ' + $m.ConfiguredClockSpeed + ' MT/s, Modul meldet ' + $m.Speed + ' MT/s  ' + ([string]$m.PartNumber).Trim()) }
    if (@($mem | ForEach-Object { ([string]$_.PartNumber).Trim() } | Select-Object -Unique).Count -gt 1) { $hints.Add('Unterschiedliche RAM-Module gemischt - häufige Ursache für niedrigen Takt oder Instabilität mit XMP/EXPO.') }
    foreach ($m in $mem) { if ($m.Speed -and $m.ConfiguredClockSpeed -and [int]$m.ConfiguredClockSpeed -lt [int]$m.Speed * 0.95) { $hints.Add('RAM läuft langsamer als das Modul meldet (' + $m.ConfiguredClockSpeed + ' statt ' + $m.Speed + ') - XMP/EXPO-Profil im BIOS prüfen.'); break } }
    $tg = Get-RegValue 'HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\kernel' 'GlobalTimerResolutionRequests'
    Out-Line ('Timer-Auflösung global (Win11): ' + $(if ($tg -eq 1) { 'an' } else { 'Standard (pro Prozess)' }))
    Out-Line 'Empfehlungen' Head
    if ($hints.Count -eq 0) { Out-Line 'Keine Auffälligkeiten.' Ok }
    foreach ($h in $hints) { Out-Line ('- ' + $h) Warn }
    $file = Join-Path (Get-OutDir) ('Komponenten_' + $env:COMPUTERNAME + '.txt')
    Set-Content -LiteralPath $file -Value $rep -Encoding UTF8
    Write-Log ('Bericht gespeichert: ' + $file) Ok
}

Add-Tweak -Id 'hw_check' -Cat $CatHw -On $true -Title 'Prüfung: PCIe-Lanes/-Generation, MSI, geteilte IRQs, Resizable BAR, RAM-Takt (ändert nichts)' -Do {
    Invoke-HwCheck
}

Add-Tweak -Id 'hw_msi' -Cat $CatHw -Title 'Message Signaled Interrupts (MSI) für die Grafikkarte einschalten' `
    -Hint 'Hilft vor allem, wenn die Grafikkarte einen IRQ mit anderen Geräten teilt (siehe Prüfung). RTX 30 nutzen meist schon MSI. Neustart nötig, Wirkung selbst messen.' `
    -SkipIf { if (-not $script:Sys.HasNvidia) { 'nur für NVIDIA-Grafikkarten vorgesehen' } } -Do {
    $map = Get-ResourceMap
    foreach ($d in @(Get-HwDevices | Where-Object { $_.Class -eq 'Display' -and $_.FriendlyName -match 'NVIDIA' })) {
        $irqs = @($map.Irq[$d.InstanceId])
        if (@($irqs | Where-Object { $_ -ge 2147483648 }).Count -gt 0) { Write-Log ($d.FriendlyName + ': nutzt bereits MSI') Ok; continue }
        $k = 'HKLM\SYSTEM\CurrentControlSet\Enum\' + $d.InstanceId + '\Device Parameters\Interrupt Management\MessageSignaledInterruptProperties'
        Set-Reg $k 'MSISupported' 1
        if ((Get-RegValue $k 'MSISupported') -eq 1) { Write-Log ($d.FriendlyName + ': MSI eingeschaltet (wirkt nach Neustart)') Ok; $script:NeedReboot = $true }
        else { Write-Log ($d.FriendlyName + ': Wert konnte nicht gesetzt werden') Warn }
    }
}

Add-Tweak -Id 'hw_timer' -Cat $CatHw -Title 'Timer-Anfragen wieder global wirken lassen (GlobalTimerResolutionRequests)' `
    -Hint 'Nur Windows 11. Bringt nur etwas zusammen mit Tools, die die Auflösung anheben (z. B. SetTimerResolution); erhöht die Grundlast. PC-Tuning empfiehlt eher RTSS als FPS-Limiter.' `
    -SkipIf { if ($script:Sys.Build -lt 22000) { 'erst ab Windows 11' } } -Do {
    Set-Reg 'HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\kernel' 'GlobalTimerResolutionRequests' 1
    $script:NeedReboot = $true; Write-Log 'GlobalTimerResolutionRequests = 1' Ok
}

# ------------------------------------------------------- 4.15 SYSTEMREPARATUR (immer zuletzt) ---
# Steht bewusst als letzte Maßnahme in der Tabelle: Invoke-Tweaks arbeitet in Tabellenreihenfolge, damit laufen
# DISM und SFC nach allen anderen Änderungen (auch im Vergleichslauf und in der GUI).
Add-Tweak -Id 'repair' -Cat $CatBackup -Title 'Systemreparatur (DISM RestoreHealth + SFC) - läuft immer zuletzt' `
    -Hint 'Dauert 10-30 Minuten. Nur nötig bei Abstürzen, defekten Updates oder beschädigten Systemdateien. DISM braucht Internet (Windows Update).' -Do {
    # 1/2 DISM: Komponentenspeicher reparieren (Quelle für SFC)
    Write-Log 'Schritt 1/2: DISM /RestoreHealth - repariert den Komponentenspeicher (Quelle für SFC) ...'
    Invoke-Cmd 'DISM' 'dism /online /Cleanup-Image /RestoreHealth'
    $dc = [int]$LASTEXITCODE
    if ($script:DryRun) { Invoke-Cmd 'SFC' 'sfc /scannow'; return }
    switch ($dc) {
        0 { Write-Log 'DISM: Komponentenspeicher in Ordnung bzw. repariert' Ok }
        3010 { Write-Log 'DISM: repariert - Neustart erforderlich' Ok; $script:NeedReboot = $true }
        { $_ -eq -2146498529 } { Write-Log 'DISM: Quelldateien nicht gefunden (0x800F081F) - Windows Update erreichbar? Sonst mit Installationsmedium: DISM /Online /Cleanup-Image /RestoreHealth /Source:wim:X:\sources\install.wim:1 /LimitAccess' Warn }
        default { Write-Log ('DISM endete mit Code ' + $dc + ' (0x' + ([uint32]([BitConverter]::ToUInt32([BitConverter]::GetBytes($dc), 0))).ToString('X8') + ') - Details: ' + $env:windir + '\Logs\DISM\dism.log') Warn }
    }
    # 2/2 SFC: Systemdateien prüfen und aus dem (reparierten) Komponentenspeicher ersetzen
    Write-Log 'Schritt 2/2: SFC /scannow - prüft und ersetzt beschädigte Systemdateien ...'
    $t0 = Get-Date
    Invoke-Cmd 'SFC' 'sfc /scannow'
    $sc = [int]$LASTEXITCODE
    # Befunde aus CBS.log (nur Zeilen dieses Laufs) in den Sicherungsordner - wie von Microsoft empfohlen ([SR]-Zeilen)
    $cbs = Join-Path $env:windir 'Logs\CBS\CBS.log'
    $sr = @()
    try {
        $fs = New-Object IO.FileStream($cbs, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite)
        $rd = New-Object IO.StreamReader($fs)
        try { $all = $rd.ReadToEnd() } finally { $rd.Close() }
        foreach ($l in ($all -split "`r?`n")) {
            if ($l -notmatch '\[SR\]') { continue }
            $ts = [datetime]::MinValue
            if ($l.Length -ge 19 -and [datetime]::TryParseExact($l.Substring(0, 19), 'yyyy-MM-dd HH:mm:ss', $null, 'None', [ref]$ts) -and $ts -lt $t0.AddMinutes(-1)) { continue }
            $sr += $l
        }
    }
    catch { Write-Log ('CBS.log nicht lesbar: ' + $_.Exception.Message) }
    if ($sr.Count) { Microsoft.PowerShell.Management\Set-Content -LiteralPath (Join-Path (Get-OutDir) 'sfc_details.txt') -Value $sr -Encoding UTF8 }
    $bad = @($sr | Where-Object { $_ -match 'Cannot repair' }).Count
    $fix = @($sr | Where-Object { $_ -match 'Repair(ed|ing) (file|corrupted)|Repairing' }).Count
    if ($bad -gt 0) {
        Write-Log ('SFC: ' + $bad + ' Datei(en) konnten nicht repariert werden - Details: ' + (Join-Path (Get-OutDir) 'sfc_details.txt') + '. Nach einem Neustart DISM und SFC erneut ausführen.') Warn
        Add-Todo 'Manuell' 'SFC konnte nicht alle Systemdateien reparieren - nach Neustart Systemreparatur wiederholen, ggf. Inplace-Upgrade'
    }
    elseif ($fix -gt 0) { Write-Log ('SFC: beschädigte Dateien repariert (' + $fix + ' Einträge) - Neustart erforderlich') Ok; $script:NeedReboot = $true }
    elseif ($sc -eq 0) { Write-Log 'SFC: keine Integritätsverletzungen gefunden' Ok }
    else { Write-Log ('SFC endete mit Code ' + $sc + ' - Details in ' + $cbs + $(if ($sr.Count) { ' bzw. sfc_details.txt' } else { '' })) Warn }
}

# ======================================================================================
#  5  SICHERHEIT, SIGNATUR, VIRENSCANNER
# ======================================================================================
# --- Signatur: prüfen, Zertifikat anlegen, signieren, als vertrauenswürdig eintragen -----
# Ohne eigene Zertifizierungsstelle bleibt ein selbstsigniertes Codesignatur-Zertifikat. Damit Trellix es
# kennt: in ePO den Unterzeichner (Antragsteller/Fingerabdruck) als vertrauenswürdig eintragen; auf weiteren
# PCs die .cer per GPO in "Vertrauenswürdige Stammzertifizierungsstellen" und "Vertrauenswürdige Herausgeber".
$script:SignSubject = 'CN=PC-Optimierung Skriptsignatur (' + $env:USERDOMAIN + ')'
# --- Sicherheit: Hinweis, Ordnerrechte, Schutz der Auto-Signatur ------------------------
$script:SecNoticeFile = Join-Path $script:Root ('Einstellungen\sicherheitshinweis_gelesen_' + $script:Version + '.txt')
$script:FolderIgnore  = Join-Path $script:Root 'Einstellungen\ordnerrechte_nicht_warnen.txt'
$script:FolderState   = $null

function Show-SecurityNotice {
    $l = @(
        'Sicherheits- und Datenschutzhinweis (sachliche Beschreibung, keine Aussage zur Rechtskonformität)',
        '',
        'Gespeicherte Daten',
        '  - Das Skript speichert keine Kennwörter oder Anmeldedaten.',
        '  - Ein optionaler NVD-API-Key wird mit Windows-DPAPI verschlüsselt (nur das Konto, das ihn hinterlegt hat, kann ihn lesen).',
        '  - Berichte und Protokolle (Sicherungen\...) enthalten Rechnername, Benutzerpfade, installierte Software und gefundene',
        '    Schwachstellen - nicht auf allgemein zugängliche Freigaben legen.',
        '  - Beim .pfx-Export (nur auf Nachfrage) wird das Kennwort verdeckt abgefragt; die Datei nach dem Import löschen.',
        '',
        'Netzwerkverbindungen (nur bei den jeweiligen Funktionen)',
        '  - winget-Quellen (Microsoft) für Updates und Installationen; Installer werden per Hash geprüft.',
        '  - Schwachstellen-Scan: NVD/NIST (USA) erhält Programmnamen und Versionen; FIRST erhält CVE-Nummern;',
        '    GitHub (CVE-Datensätze, KEV-Spiegel), CISA (KEV-Liste).',
        '  - GitHub für NVIDIA Profile Inspector (feste Version, SHA-256 geprüft), DigiCert für den Signatur-Zeitstempel.',
        '  - Ein konfigurierter Proxy wird mit der Windows-Anmeldung des ausführenden Kontos genutzt.',
        '  - Das Skript sendet keine Telemetrie und keine Nutzungsdaten.',
        '',
        'Änderungen am System',
        '  - Registry-, Dienst- und Energieplan-Änderungen werden vorher gesichert (Rueckgaengig.cmd, Wiederherstellungspunkt).',
        '  - Defender/Virenschutz, Windows Update und die Windows-Suche werden nicht verändert.',
        '  - Nur nach Rückfrage, weil sie den Schutz senken: Speicher-Integrität (HVCI) ausschalten, RDP-Umleitungen',
        '    (Zwischenablage, Laufwerke) freigeben, Programme deinstallieren oder tauschen.',
        '  - Geschützte Richtlinienwerte können über die lokale Gruppenrichtlinie gesetzt werden (Registry.pol wird gesichert).',
        '',
        'Signatur',
        '  - Selbstsigniertes Code-Signing-Zertifikat, auf diesem PC als vertrauenswürdig eingetragen (Stamm + Herausgeber).',
        '    Der private Schlüssel liegt im Profil des signierenden Kontos; neue Zertifikate sind nicht exportierbar.',
        '  - Automatisches Neusignieren nur, wenn Skriptordner und Datei ausschließlich von Administratoren änderbar sind;',
        '    sonst nur nach Bestätigung des angezeigten SHA-256.',
        '',
        'Bewertung',
        '  - Ob der Einsatz euren Richtlinien und gesetzlichen Vorgaben (z. B. DSGVO, NIS2) entspricht, ist im Einzelfall',
        '    durch die verantwortliche IT zu beurteilen. Diese Beschreibung ersetzt keine Freigabe.'
    )
    Write-Host ''
    foreach ($x in $l) { if ($x -match '^\S' -and $x) { Write-Host ('  ' + $x) -ForegroundColor Cyan } else { Write-Host ('  ' + $x) -ForegroundColor Gray } }
    Write-Host ('  Stand ' + $script:Version + ' - verantwortlich: IT-Administration') -ForegroundColor DarkGray
}

# Beim ersten Start einer Version einmal anzeigen.
function Invoke-StartSecurityNotice {
    if (Test-Path -LiteralPath $script:SecNoticeFile) { return }
    Show-SecurityNotice
    Write-Host ''
    [void](Read-Host '  Weiter mit Eingabe (wird je Version einmal angezeigt, jederzeit über Menü I)')
    try {
        New-Item -ItemType Directory -Path (Split-Path -Parent $script:SecNoticeFile) -Force | Out-Null
        Set-Content -LiteralPath $script:SecNoticeFile -Value @((Get-Date -Format 'dd.MM.yyyy HH:mm'), ('Konto: ' + $env:USERDOMAIN + '\' + $env:USERNAME)) -Encoding UTF8
    }
    catch { }
}

# Konten mit Schreib-/Änderungsrechten außer SYSTEM, Administratoren, TrustedInstaller, ERSTELLER-BESITZER.
function Get-WriteRiskAccounts {
    param([string]$Path)
    $out = @()
    try { $acl = Get-Acl -LiteralPath $Path -ErrorAction Stop } catch { return @('(Rechte nicht lesbar)') }
    $trusted = @('S-1-5-18', 'S-1-5-32-544', 'S-1-5-80-956008885-3418522649-1831038044-1853292631-2271478464', 'S-1-3-0')
    $mask = [int]([Security.AccessControl.FileSystemRights]'WriteData,AppendData,WriteExtendedAttributes,WriteAttributes,Delete,ChangePermissions,TakeOwnership') -bor 0x50000000
    foreach ($r in @($acl.Access)) {
        if ([string]$r.AccessControlType -ne 'Allow') { continue }
        if (([int]$r.FileSystemRights -band $mask) -eq 0) { continue }
        $sid = ''; try { $sid = $r.IdentityReference.Translate([Security.Principal.SecurityIdentifier]).Value } catch { $sid = [string]$r.IdentityReference }
        if ($trusted -contains $sid) { continue }
        $out += [string]$r.IdentityReference
    }
    try {
        $osid = (New-Object Security.Principal.NTAccount($acl.Owner)).Translate([Security.Principal.SecurityIdentifier]).Value
        if ($trusted -notcontains $osid) { $out += ([string]$acl.Owner + ' (Besitzer)') }
    }
    catch { }
    return @($out | Select-Object -Unique)
}

# $true, wenn Skriptordner und Skriptdatei nur von Administratoren/SYSTEM änderbar sind.
function Test-FolderProtected {
    if ($null -ne $script:FolderState) { return $script:FolderState.Protected }
    $risk = @(Get-WriteRiskAccounts $script:Root) + @(Get-WriteRiskAccounts $script:Self)
    $script:FolderState = [pscustomobject]@{ Protected = ($risk.Count -eq 0); Risk = @($risk | Select-Object -Unique) }
    return $script:FolderState.Protected
}

# Ordner absichern: Besitzer Administratoren, Vollzugriff nur Administratoren und SYSTEM, Benutzer nur Lesen.
function Protect-ScriptFolder {
    if ($script:DryRun) { Add-DryAction ('würde Rechte des Skriptordners einschränken: ' + $script:Root); return }
    $d = $script:Root
    $steps = @(
        @('"' + $d + '"', '/setowner', '*S-1-5-32-544', '/T', '/C', '/Q'),
        @('"' + $d + '"', '/reset', '/T', '/C', '/Q'),
        @('"' + $d + '"', '/inheritance:r', '/grant:r', '*S-1-5-32-544:(OI)(CI)F', '*S-1-5-18:(OI)(CI)F', '*S-1-5-32-545:(OI)(CI)RX', '/C', '/Q')
    )
    Add-Undo ('icacls "' + $d + '" /reset /T /C /Q')
    foreach ($a in $steps) {
        $p = Start-Process -FilePath 'icacls.exe' -ArgumentList $a -Wait -PassThru -WindowStyle Minimized
        if ($p.ExitCode -ne 0) { Write-Log ('icacls meldet ' + $p.ExitCode + ' bei: ' + ($a -join ' ')) Warn }
    }
    $script:FolderState = $null
    if (Test-FolderProtected) { Write-Log ('Skriptordner geschützt: nur Administratoren und SYSTEM dürfen ändern (' + $d + ')') Ok }
    else { Write-Log ('Noch schreibberechtigt: ' + ($script:FolderState.Risk -join ', ')) Warn }
    Write-Log 'Hinweis: Neue Versionen jetzt mit Adminrechten in den Ordner kopieren (Explorer fragt per UAC nach).'
}

function Invoke-StartFolderCheck {
    if (Test-FolderProtected) { return }
    if (Test-Path -LiteralPath $script:FolderIgnore) { return }
    Write-Host ''
    Write-Host ('  Skriptordner ist auch für Nicht-Administratoren änderbar: ' + ($script:FolderState.Risk -join ', ')) -ForegroundColor Yellow
    Write-Host '  Das Skript läuft mit Adminrechten - wer Skript, Rueckgaengig.cmd oder Einstellungen ändern kann, kann so Code mit' -ForegroundColor DarkGray
    Write-Host '  Adminrechten ausführen lassen. Empfehlung: Ordner nur für Administratoren änderbar machen.' -ForegroundColor DarkGray
    $a = ([string](Read-HostTimed '  [S] Ordner jetzt schützen   [W] weiter (Eingabe)   [I] nicht mehr warnen' 'W')).Trim().ToUpper()
    if ($a -eq 'S') { [void](Get-OutDir); Protect-ScriptFolder }
    elseif ($a -eq 'I') {
        try { New-Item -ItemType Directory -Path (Split-Path -Parent $script:FolderIgnore) -Force | Out-Null; Set-Content -LiteralPath $script:FolderIgnore -Value 'Löschen, damit beim Start wieder vor beschreibbaren Ordnerrechten gewarnt wird.' -Encoding UTF8 } catch { }
    }
}

# --- NVD-API-Key mit DPAPI (nur das hinterlegende Konto kann ihn entschlüsseln) ---
$script:NvdEntropy = [Text.Encoding]::UTF8.GetBytes('PC-Optimierung NVD-API-Key')
function Protect-Secret {
    param([string]$Plain)
    Add-Type -AssemblyName System.Security
    return [Convert]::ToBase64String([Security.Cryptography.ProtectedData]::Protect([Text.Encoding]::UTF8.GetBytes($Plain), $script:NvdEntropy, [Security.Cryptography.DataProtectionScope]::CurrentUser))
}
function Unprotect-Secret {
    param([string]$B64)
    Add-Type -AssemblyName System.Security
    return [Text.Encoding]::UTF8.GetString([Security.Cryptography.ProtectedData]::Unprotect([Convert]::FromBase64String($B64), $script:NvdEntropy, [Security.Cryptography.DataProtectionScope]::CurrentUser))
}

$script:SignDir     = Join-Path $script:Root 'Zertifikat'
$script:SignNoAsk   = Join-Path $script:Root 'Zertifikat\signatur_nicht_fragen.txt'
# Merker "immer automatisch signieren": enthält den Fingerabdruck des Zertifikats
$script:SignAuto    = Join-Path $script:Root 'Zertifikat\signatur_automatisch.txt'
$script:SigWarned   = $false

function Get-SignState {
    $s = $null
    try { $s = Get-AuthenticodeSignature -FilePath $script:Self -ErrorAction Stop } catch { }
    $st = [string]$s.Status
    $who = ''
    if ($s -and $s.SignerCertificate) { $who = ($s.SignerCertificate.Subject -replace '^CN=', '') }
    $text = switch ($st) {
        'Valid'        { 'gültig signiert - ' + $who }
        'NotSigned'    { 'nicht signiert' }
        'HashMismatch' { 'ungültig - Datei wurde nach dem Signieren geändert' }
        default        { if ($who) { 'signiert, Zertifikat hier nicht vertrauenswürdig - ' + $who } else { 'nicht prüfbar (' + $st + ')' } }
    }
    $script:Sig = [pscustomobject]@{ Status = $st; Text = $text; Cert = $(if ($s) { $s.SignerCertificate } else { $null }) }
    return $script:Sig
}

function Get-CodeSignCerts {
    return @(@(Get-ChildItem Cert:\CurrentUser\My -CodeSigningCert -ErrorAction SilentlyContinue) + @(Get-ChildItem Cert:\LocalMachine\My -CodeSigningCert -ErrorAction SilentlyContinue) |
            Where-Object { $_ -and $_.HasPrivateKey -and $_.NotAfter -gt (Get-Date) } | Sort-Object NotAfter -Descending)
}

function New-SignCert {
    try {
        $c = New-SelfSignedCertificate -Type CodeSigningCert -Subject $script:SignSubject -FriendlyName 'PC-Optimierung Skriptsignatur' `
            -CertStoreLocation 'Cert:\CurrentUser\My' -KeyAlgorithm RSA -KeyLength 3072 -HashAlgorithm SHA256 `
            -KeyExportPolicy NonExportable -NotAfter (Get-Date).AddYears(5) -ErrorAction Stop
        Write-Log ('Zertifikat angelegt: ' + $c.Subject + '  (gültig bis ' + $c.NotAfter.ToString('dd.MM.yyyy') + ', Fingerabdruck ' + $c.Thumbprint + ')') Ok
        Add-Undo ('certutil -user -delstore My ' + $c.Thumbprint)
        return $c
    }
    catch { Write-Log ('Zertifikat konnte nicht angelegt werden: ' + $_.Exception.Message) Err; return $null }
}

# Öffentlichen Teil exportieren und auf diesem PC als vertrauenswürdig eintragen (Stamm + Herausgeber).
function Install-SignTrust {
    param($Cert)
    if ($script:DryRun) { Add-DryAction ('würde Zertifikat als vertrauenswürdig eintragen: ' + $Cert.Subject); return }
    New-Item -ItemType Directory -Path $script:SignDir -Force | Out-Null
    $cer = Join-Path $script:SignDir 'PC-Optimierung_Skriptsignatur.cer'
    [IO.File]::WriteAllBytes($cer, $Cert.Export([Security.Cryptography.X509Certificates.X509ContentType]::Cert))
    Write-Log ('Öffentliches Zertifikat (für GPO/ePO): ' + $cer) Ok
    foreach ($store in 'Root', 'TrustedPublisher') {
        if (Test-Path -LiteralPath ('Cert:\LocalMachine\' + $store + '\' + $Cert.Thumbprint)) { continue }
        try {
            [void](Import-Certificate -FilePath $cer -CertStoreLocation ('Cert:\LocalMachine\' + $store) -ErrorAction Stop)
            Add-Undo ('certutil -delstore ' + $store + ' ' + $Cert.Thumbprint)
            Write-Log ('eingetragen in LocalMachine\' + $store) Ok
        }
        catch { Write-Log ('nicht eingetragen in ' + $store + ': ' + $_.Exception.Message) Warn }
    }
}

function Invoke-SignScript {
    param([switch]$Quiet)
    if ($script:DryRun) { Add-DryAction 'würde das Skript signieren (Menü Z)'; return }
    Write-Log 'Skript signieren' Head
    $certs = Get-CodeSignCerts
    $cert = $null
    if ($certs.Count -eq 0) {
        Write-Log 'Kein Codesignatur-Zertifikat vorhanden (TLS-/Webserver-Zertifikate eignen sich nicht).'
        if (-not (Confirm-Ask ('    Selbstsigniertes Zertifikat "' + ($script:SignSubject -replace '^CN=', '') + '" anlegen (5 Jahre gültig)?'))) { Write-Log 'abgebrochen'; return }
        $cert = New-SignCert
        if (-not $cert) { return }
    }
    elseif ($certs.Count -eq 1) { $cert = $certs[0]; Write-Log ('Zertifikat: ' + $cert.Subject + '  (bis ' + $cert.NotAfter.ToString('dd.MM.yyyy') + ')') }
    else {
        for ($i = 0; $i -lt $certs.Count; $i++) { Write-Host ('      ' + ($i + 1) + '  ' + $certs[$i].Subject + '  (bis ' + $certs[$i].NotAfter.ToString('dd.MM.yyyy') + ')') }
        $n = 0; [void][int]::TryParse((Read-Host '    Nummer (Eingabe = 1)'), [ref]$n)
        if ($n -lt 1 -or $n -gt $certs.Count) { $n = 1 }
        $cert = $certs[$n - 1]
    }
    # Erst signieren mit Zeitstempel (Signatur bleibt nach Ablauf des Zertifikats gültig), ohne Internet ohne Zeitstempel
    $r = $null
    try { $r = Set-AuthenticodeSignature -FilePath $script:Self -Certificate $cert -HashAlgorithm SHA256 -TimestampServer 'http://timestamp.digicert.com' -ErrorAction Stop }
    catch { Write-Log 'Zeitstempeldienst nicht erreichbar - signiere ohne Zeitstempel' Warn }
    if (-not $r -or -not $r.SignerCertificate) {
        try { $r = Set-AuthenticodeSignature -FilePath $script:Self -Certificate $cert -HashAlgorithm SHA256 -ErrorAction Stop }
        catch { Write-Log ('Signieren fehlgeschlagen: ' + $_.Exception.Message) Err; return }
    }
    $st = Get-SignState
    if ($st.Status -ne 'Valid' -and $st.Status -ne 'HashMismatch' -and $st.Status -ne 'NotSigned') {
        Write-Log 'Signiert, aber das Zertifikat ist auf diesem PC noch nicht vertrauenswürdig.' Warn
        if (Confirm-Ask '    Zertifikat auf diesem PC als vertrauenswürdig eintragen (Stammzertifizierungsstellen + Vertrauenswürdige Herausgeber)?') { Install-SignTrust $cert; $st = Get-SignState }
    }
    elseif ($st.Status -eq 'Valid' -and -not (Test-Path -LiteralPath (Join-Path $script:SignDir 'PC-Optimierung_Skriptsignatur.cer'))) { Install-SignTrust $cert }
    Write-Log ('Signatur: ' + $st.Text) $(if ($st.Status -eq 'Valid') { 'Ok' } else { 'Warn' })
    Write-Log ('Für Trellix ePO - Unterzeichner: ' + $cert.Subject + '   Fingerabdruck: ' + $cert.Thumbprint)
    Write-Log ('SHA-256 der signierten Datei: ' + (Get-FileHash -LiteralPath $script:Self -Algorithm SHA256).Hash)
    if (-not $Quiet -and $cert.HasPrivateKey -and (Confirm-Ask '    Zertifikat mit privatem Schlüssel als .pfx exportieren (zum Signieren auf weiteren PCs)?')) {
        $pw = Read-Host '    Kennwort für die .pfx' -AsSecureString
        $pfx = Join-Path $script:SignDir 'PC-Optimierung_Skriptsignatur.pfx'
        try { [void](Export-PfxCertificate -Cert $cert -FilePath $pfx -Password $pw -ErrorAction Stop); Write-Log ('exportiert: ' + $pfx + '  - nach dem Import auf dem anderen PC löschen!') Ok }
        catch { Write-Log ('Export nicht möglich: ' + $_.Exception.Message + ' - neue Zertifikate werden absichtlich nicht exportierbar angelegt; auf weiteren PCs dort ein eigenes Zertifikat anlegen.') Warn }
    }
    Write-Log $(if (Test-Path -LiteralPath $script:SignAuto) { 'Nach Änderungen an der Datei signiert das Skript beim Start automatisch neu (gemerkt).' } else { 'Nach jeder Änderung an der Datei muss neu signiert werden (das Skript fragt beim Start danach; [A] = künftig automatisch).' })
}

# Ohne Rückfrage mit dem gemerkten Zertifikat signieren (nach jeder Aktualisierung des Skripts).
function Invoke-AutoSign {
    if ($script:DryRun) { Add-DryAction ('würde das Skript automatisch neu signieren'); return $false }
    $tp = ''
    try { $tp = ([string](Get-Content -LiteralPath $script:SignAuto -ErrorAction Stop | Where-Object { $_ -match '^[0-9A-Fa-f]{40}$' } | Select-Object -First 1)).Trim() } catch { }
    $cert = @(Get-CodeSignCerts | Where-Object { $_.Thumbprint -eq $tp }) | Select-Object -First 1
    if (-not $cert) { Write-Host '  Automatisch signieren: gemerktes Zertifikat nicht (mehr) vorhanden oder abgelaufen - bitte über Menü Z neu signieren.' -ForegroundColor Yellow; return $false }
    $r = $null
    try { $r = Set-AuthenticodeSignature -FilePath $script:Self -Certificate $cert -HashAlgorithm SHA256 -TimestampServer 'http://timestamp.digicert.com' -ErrorAction Stop } catch { }
    if (-not $r -or -not $r.SignerCertificate) { try { $r = Set-AuthenticodeSignature -FilePath $script:Self -Certificate $cert -HashAlgorithm SHA256 -ErrorAction Stop } catch { } }
    $st = Get-SignState
    if ($st.Status -eq 'Valid') { Write-Host ('  Skript automatisch neu signiert (' + ($cert.Subject -replace '^CN=', '') + ')') -ForegroundColor DarkGreen; return $true }
    Write-Host ('  Automatisch signieren fehlgeschlagen: ' + $st.Text + ' - bitte über Menü Z signieren.') -ForegroundColor Yellow
    return $false
}

# Beim Start: Signatur prüfen und bei Bedarf anbieten zu signieren bzw. das Zertifikat einzutragen.
function Invoke-StartSignCheck {
    $st = Get-SignState
    if ($st.Status -eq 'Valid') { return }
    if (Test-Path -LiteralPath $script:SignNoAsk) { return }
    # Gemerkt: geänderte/unsignierte Datei neu signieren - still nur bei geschütztem Ordner, sonst nach Bestätigung des Hashs.
    # (Sonst würde eine fremde Änderung am Skript beim nächsten Admin-Start unbemerkt signiert.)
    if ((Test-Path -LiteralPath $script:SignAuto) -and ($st.Status -eq 'NotSigned' -or $st.Status -eq 'HashMismatch')) {
        $hash = ''; try { $hash = (Get-FileHash -LiteralPath $script:Self -Algorithm SHA256).Hash } catch { }
        if (Test-FolderProtected) {
            if (Invoke-AutoSign) { Write-Host ('  SHA-256: ' + $hash) -ForegroundColor DarkGray; return }
        }
        else {
            $fi = Get-Item -LiteralPath $script:Self
            Write-Host ''
            Write-Host '  Skript wurde geändert. Der Ordner ist auch für Nicht-Administratoren änderbar - daher keine stille Signatur.' -ForegroundColor Yellow
            Write-Host ('  Geändert: ' + $fi.LastWriteTime.ToString('dd.MM.yyyy HH:mm:ss') + '   Größe: ' + $fi.Length + ' Bytes') -ForegroundColor Gray
            Write-Host ('  SHA-256 : ' + $hash) -ForegroundColor Gray
            $a = ([string](Read-Host '  Stammt diese Änderung von dir (z. B. neue Version eingespielt)?  [J] ja, signieren   [N] nein (Eingabe)')).Trim().ToUpper()
            if ($a -eq 'J') { if (Invoke-AutoSign) { return } }
            else { Write-Host '  Nicht signiert. Unbekannte Änderung: Datei prüfen bzw. durch eine vertrauenswürdige Kopie ersetzen.' -ForegroundColor Yellow; return }
        }
    }
    Write-Host ''
    Write-Host ('  Signatur dieses Skripts: ' + $st.Text) -ForegroundColor Yellow
    Write-Host '  Unsignierte PowerShell-Skripte mit Systemeingriffen meldet Trellix eher; signiert lässt sich der Unterzeichner in ePO freigeben.' -ForegroundColor DarkGray
    $a = ([string](Read-Host '  Jetzt signieren?  [J] ja   [A] ja, und künftig immer automatisch   [N] diesmal nicht (Eingabe)   [I] nie wieder fragen')).Trim().ToUpper()
    if ($a -eq 'A') {
        Invoke-SignScript -Quiet
        $ns = Get-SignState
        if ($ns.Status -eq 'Valid' -and $ns.Cert) {
            New-Item -ItemType Directory -Path $script:SignDir -Force | Out-Null
            Set-Content -LiteralPath $script:SignAuto -Value @($ns.Cert.Thumbprint, ('Zertifikat: ' + $ns.Cert.Subject), 'Beim Start wird eine geänderte Datei ohne Rückfrage mit diesem Zertifikat neu signiert. Löschen = wieder fragen.') -Encoding UTF8
            Write-Log 'Gemerkt: nach Änderungen am Skript wird beim Start automatisch neu signiert.' Ok
        }
        Write-Host ''
        [void](Read-Host 'Weiter mit Eingabe')
        return
    }
    if ($a -eq 'I') {
        New-Item -ItemType Directory -Path $script:SignDir -Force | Out-Null
        Set-Content -LiteralPath $script:SignNoAsk -Value 'Löschen, damit beim Start wieder nach der Signatur gefragt wird.' -Encoding UTF8
        return
    }
    if ($a -ne 'J') { return }
    if ($st.Cert -and $st.Status -ne 'HashMismatch' -and $st.Status -ne 'NotSigned') {
        # Signatur stimmt, nur das Zertifikat fehlt in den vertrauenswürdigen Speichern
        Install-SignTrust $st.Cert
        [void](Get-SignState)
        Write-Log ('Signatur: ' + $script:Sig.Text) $(if ($script:Sig.Status -eq 'Valid') { 'Ok' } else { 'Warn' })
    }
    else { Invoke-SignScript -Quiet }
    Write-Host ''
    [void](Read-Host 'Weiter mit Eingabe')
}

function Invoke-AvLogSearch {
    Write-Log 'Virenscanner-Protokolle (Trellix/McAfee ENS) nach Meldungen zu diesem Skript durchsuchen' Head
    $roots = @('McAfee\Endpoint Security\Logs', 'Trellix\Endpoint Security\Logs', 'McAfee\Agent\logs', 'Trellix\Agent\logs') | ForEach-Object { Join-Path $env:ProgramData $_ }
    $pat = 'PC_Optimierung|nvidiaProfileInspector|Winget Auto-Update|ExecutionPolicy'
    $hits = New-Object System.Collections.Generic.List[string]
    $found = $false
    foreach ($r in $roots) {
        if (-not (Test-Path -LiteralPath $r)) { continue }
        $found = $true; Write-Log ('durchsuche ' + $r)
        foreach ($f in @(Get-ChildItem -LiteralPath $r -Filter '*.log' -File -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -gt (Get-Date).AddDays(-30) })) {
            foreach ($m in @(Select-String -LiteralPath $f.FullName -Pattern $pat -ErrorAction SilentlyContinue | Select-Object -Last 20)) { $hits.Add($f.Name + ' | ' + $m.Line.Trim()) }
        }
    }
    try {
        $ev = @(Get-WinEvent -FilterHashtable @{ LogName = 'Application'; StartTime = (Get-Date).AddDays(-30) } -MaxEvents 5000 -ErrorAction Stop |
                Where-Object { $_.ProviderName -match 'McAfee|Trellix|Endpoint Security' -and [string]$_.Message -match $pat })
        foreach ($e in $ev) { $hits.Add('Ereignis ' + $e.Id + ' ' + $e.TimeCreated.ToString('dd.MM. HH:mm') + ' | ' + (([string]$e.Message) -replace '\s+', ' ')) }
    }
    catch { }
    if (-not $found) { Write-Log 'Keine Trellix/McAfee-Protokollordner gefunden - Meldungen dann in der ePO-Konsole (Threat Event Log) nachsehen.' Warn }
    if ($hits.Count -eq 0) { Write-Log 'Keine Treffer in den letzten 30 Tagen.'; return }
    $file = Join-Path (Get-OutDir) 'Virenscanner_Treffer.txt'
    Set-Content -LiteralPath $file -Value $hits -Encoding UTF8
    $script:TodoMute = $true
    try { foreach ($h in ($hits | Select-Object -Last 40)) { Write-Log $h Warn } } finally { $script:TodoMute = $false }
    Add-Todo 'Warnung' ($hits.Count.ToString() + ' Treffer in den Trellix-Protokollen (30 Tage) - Regel/Signatur-ID prüfen, Freigabe in ePO. Datei: ' + $file)
    Write-Log ('Alle Treffer: ' + $file) Ok
    Write-Log 'Regelname bzw. Signatur-ID aus den Zeilen oben bestimmt, was angepasst werden muss.'
}

# ======================================================================================
#  6  SYSTEMANALYSE  (ändert nichts)
# ======================================================================================
function Get-NvidiaInstalled {
    param($Gpu)
    $d = ([string]$Gpu.DriverVersion).Replace('.', '')
    if ($d.Length -lt 5) { return $null }
    return $d.Substring($d.Length - 5).Insert(3, '.')
}

# Zusätzliche Prüfungen der Systemanalyse (3.2): Ereignisse, SSD-Zustand, Secure Boot/TPM, Akku, Sicherungsordner.
# Schreibt in denselben Bericht ($rep) und dieselbe Hinweisliste ($hints) wie Invoke-Analysis.
function Invoke-AnalysisExtra {
    param($rep, $hints)
    function Out-X([string]$l) { $rep.Add($l); Write-Log $l }

    # --- Ereignisse der letzten 30 Tage ---
    $since = (Get-Date).AddDays(-30)
    $evDefs = @(
        @{ N = 'Unerwartete Abschaltungen'; P = 'Microsoft-Windows-Kernel-Power'; I = @(41)
           H = 'unerwartete Abschaltung(en) (Kernel-Power 41) in 30 Tagen. Ohne Bluescreen meist Netzteil, Überhitzung, instabiles RAM-OC/XMP oder harter Reset. Temperaturen und XMP-Stabilität prüfen.' },
        @{ N = 'Bluescreens'; P = 'Microsoft-Windows-WER-SystemErrorReporting'; I = @(1001)
           H = 'Bluescreen(s) in 30 Tagen. Absturzabbilder mit WinDbg (!analyze -v) oder BlueScreenView auswerten; häufig Treiber oder RAM.' },
        @{ N = 'Hardwarefehler (WHEA)'; P = 'Microsoft-Windows-WHEA-Logger'; I = @(1, 17, 18, 19, 20, 46, 47)
           H = 'WHEA-Hardwaremeldung(en) in 30 Tagen (CPU/RAM/PCIe). Bei 17/47 (korrigiert) RAM-OC bzw. PCIe-ASPM/Riser prüfen, bei 18/19 (nicht korrigiert) CPU-/RAM-Übertaktung zurücknehmen.' },
        @{ N = 'Datenträgerfehler'; P = 'disk'; I = @(7, 11, 51, 153)
           H = 'Datenträgerfehler (disk 7/11/51/153) in 30 Tagen. Daten sichern, Kabel/Anschluss prüfen, SMART mit CrystalDiskInfo bzw. Herstellertool kontrollieren.' },
        @{ N = 'Dateisystemfehler (NTFS)'; P = 'Microsoft-Windows-Ntfs'; I = @(55)
           H = 'NTFS-Fehler (55) in 30 Tagen. chkdsk /scan ausführen, danach ggf. chkdsk /f beim Neustart.' }
    )
    Out-X 'Ereignisse (30 Tage):'
    foreach ($e in $evDefs) {
        $cnt = 0; $last = $null
        try {
            $ev = @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = $e.P; Id = $e.I; StartTime = $since } -MaxEvents 200 -ErrorAction Stop)
            $cnt = $ev.Count; if ($cnt) { $last = $ev[0].TimeCreated }
        }
        catch { }
        Out-X ('               {0,-28} {1,4}{2}' -f $e.N, $cnt, $(if ($last) { '   zuletzt ' + $last.ToString('dd.MM.yyyy HH:mm') } else { '' }))
        if ($cnt -gt 0) { $hints.Add([string]$cnt + ' ' + $e.H) }
    }

    # --- SSD/HDD: Verschleiß, Temperatur, Lesefehler ---
    try {
        foreach ($d in @(Get-PhysicalDisk -ErrorAction Stop)) {
            $rc = $null; try { $rc = $d | Get-StorageReliabilityCounter -ErrorAction Stop } catch { }
            if (-not $rc) { continue }
            $parts = @()
            if ($null -ne $rc.Wear) { $parts += ('Verschleiß ' + $rc.Wear + ' %') }
            if ($rc.Temperature) { $parts += ('Temperatur ' + $rc.Temperature + ' °C' + $(if ($rc.TemperatureMax) { ' (max. ' + $rc.TemperatureMax + ')' } else { '' })) }
            if ($null -ne $rc.PowerOnHours) { $parts += ('Betriebsstunden ' + $rc.PowerOnHours) }
            if ($rc.ReadErrorsUncorrected) { $parts += ('nicht korrigierte Lesefehler ' + $rc.ReadErrorsUncorrected) }
            if ($parts.Count) { Out-X ('Zustand      : ' + $d.FriendlyName + '  -  ' + ($parts -join ', ')) }
            if ($rc.Wear -ge 80) { $hints.Add('SSD "' + $d.FriendlyName + '" hat ' + $rc.Wear + ' % ihrer Schreibreserve verbraucht - Ersatz einplanen, Daten sichern.') }
            if ($rc.Temperature -ge 70) { $hints.Add('Datenträger "' + $d.FriendlyName + '" ist ' + $rc.Temperature + ' °C warm - NVMe-Kühlkörper bzw. Luftstrom prüfen (Drosselung ab ca. 70-80 °C).') }
            if ($rc.ReadErrorsUncorrected -gt 0) { $hints.Add('Datenträger "' + $d.FriendlyName + '" meldet ' + $rc.ReadErrorsUncorrected + ' nicht korrigierte Lesefehler - Daten sichern!') }
        }
    }
    catch { }

    # --- Secure Boot, TPM ---
    $sb = $null
    try { $sb = Confirm-SecureBootUEFI -ErrorAction Stop } catch { }
    $tpmTxt = '?'
    try { $tpm = Get-Tpm -ErrorAction Stop; $tpmTxt = $(if (-not $tpm.TpmPresent) { 'nicht vorhanden' } elseif ($tpm.TpmReady) { 'bereit' } else { 'vorhanden, nicht bereit' }) } catch { }
    Out-X ('Plattform    : Secure Boot ' + $(if ($sb -eq $true) { 'an' } elseif ($sb -eq $false) { 'aus' } else { 'nicht verfügbar (Legacy-BIOS/CSM?)' }) + ', TPM ' + $tpmTxt)
    if ($sb -ne $true) { $hints.Add('Secure Boot ist nicht aktiv. Für Windows 11 vorgesehen und von einigen Anti-Cheat-Systemen (z. B. Valorant, Battlefield 6) verlangt: im UEFI CSM aus, Secure Boot an (Datenträger muss GPT sein).') }
    if ($tpmTxt -ne 'bereit' -and $tpmTxt -ne '?') { $hints.Add('TPM ' + $tpmTxt + ' - im UEFI fTPM (AMD) bzw. PTT (Intel) aktivieren.') }

    # --- Akku (nur Laptops) ---
    if ($script:Sys.IsLaptop) {
        try {
            $des = [double](@(Get-CimInstance -Namespace 'root\wmi' -ClassName BatteryStaticData -ErrorAction Stop)[0].DesignedCapacity)
            $full = [double](@(Get-CimInstance -Namespace 'root\wmi' -ClassName BatteryFullChargedCapacity -ErrorAction Stop)[0].FullChargedCapacity)
            if ($des -gt 0 -and $full -gt 0) {
                $pct = [math]::Round(100 * $full / $des)
                Out-X ('Akku         : ' + $pct + ' % der ursprünglichen Kapazität (' + [math]::Round($full / 1000, 1) + ' von ' + [math]::Round($des / 1000, 1) + ' Wh)')
                if ($pct -lt 70) { $hints.Add('Akku hat nur noch ' + $pct + ' % seiner Kapazität - Tausch erwägen. Details: powercfg /batteryreport') }
            }
        }
        catch { }
    }

    # --- Sicherungsordner dieses Skripts ---
    try {
        $sd = @(Get-ChildItem -LiteralPath (Join-Path $script:Root 'Sicherungen') -Directory -ErrorAction Stop)
        $mb = [math]::Round([double](Get-ChildItem -LiteralPath (Join-Path $script:Root 'Sicherungen') -Recurse -File -Force -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum / 1MB)
        Out-X ('Sicherungen  : ' + $sd.Count + ' Läufe, ' + $mb + ' MB in ' + (Join-Path $script:Root 'Sicherungen'))
        if ($sd.Count -gt (2 * $script:SicherungenBehalten)) { $hints.Add($sd.Count.ToString() + ' Sicherungsordner vorhanden - ältere über Menü U aufräumen.') }
    }
    catch { }
}

function Invoke-Analysis {
    Write-Log 'Systemanalyse' Head
    $hints = New-Object System.Collections.Generic.List[string]
    $rep = New-Object System.Collections.Generic.List[string]
    function Out-Line([string]$l) { $rep.Add($l); Write-Log $l }

    $os   = Get-CimInstance Win32_OperatingSystem
    $bb   = Get-CimInstance Win32_BaseBoard
    $bios = Get-CimInstance Win32_BIOS
    $mem  = @(Get-CimInstance Win32_PhysicalMemory)
    $gpus = @(Get-CimInstance Win32_VideoController)

    Out-Line ('Gerät        : ' + $script:Sys.Model + $(if ($script:Sys.IsLaptop) { '  [Laptop]' } else { '  [Desktop]' }))
    Out-Line ('Windows      : ' + $script:Sys.OsText)
    $up = (Get-Date) - $os.LastBootUpTime
    Out-Line ('Laufzeit     : {0} Tage {1} Std seit letztem Start' -f [math]::Floor($up.TotalDays), $up.Hours)
    if ($up.TotalDays -ge 7) { $hints.Add('Seit über 7 Tagen kein echter Neustart (Schnellstart zählt nicht). Neu starten oder Ruhezustand/Schnellstart abschalten.') }
    Out-Line ('Mainboard    : ' + $bb.Manufacturer + ' ' + $bb.Product + '  (Rev. ' + $bb.Version + ')')
    $bdate = $bios.ReleaseDate
    Out-Line ('BIOS/UEFI    : ' + $bios.SMBIOSBIOSVersion + '  vom ' + $(if ($bdate) { $bdate.ToString('dd.MM.yyyy') } else { '?' }))
    if ($bdate -and ((Get-Date) - $bdate).TotalDays -gt 730) { $hints.Add('BIOS/UEFI ist über 2 Jahre alt - beim Hersteller nach Updates sehen (Stabilität, CPU-Microcode, Speicher-Kompatibilität).') }
    Out-Line ('Prozessor    : ' + $script:Sys.Cpu)

    $types = @{ 20 = 'DDR'; 21 = 'DDR2'; 24 = 'DDR3'; 26 = 'DDR4'; 34 = 'DDR5' }
    $ramType = ''
    if ($mem.Count -gt 0) { $ramType = [string]$types[[int]$mem[0].SMBIOSMemoryType] }
    $speed = 0; if ($mem.Count -gt 0) { $speed = [int]$mem[0].ConfiguredClockSpeed; if (-not $speed) { $speed = [int]$mem[0].Speed } }
    Out-Line ('Arbeitsspeicher: {0} GB, {1} Modul(e) {2}, läuft mit {3} MHz' -f $script:Sys.RamGB, $mem.Count, $ramType, $speed)
    foreach ($m in $mem) { Out-Line ('               ' + ([string]$m.DeviceLocator).PadRight(12) + ' ' + [math]::Round($m.Capacity / 1GB) + ' GB  ' + ([string]$m.Manufacturer).Trim() + ' ' + ([string]$m.PartNumber).Trim()) }
    if (-not $script:Sys.IsLaptop) {
        if (($ramType -eq 'DDR4' -and $speed -gt 0 -and $speed -le 2400) -or ($ramType -eq 'DDR5' -and $speed -gt 0 -and $speed -le 4800)) {
            $hints.Add("RAM läuft nur mit $speed MHz (Grundtakt). Im BIOS XMP/EXPO/DOCP aktivieren - oft der größte einzelne Leistungsgewinn.")
        }
        if ($mem.Count -eq 1) { $hints.Add('Nur ein RAM-Modul: Single-Channel kostet in Spielen deutlich Leistung. Zweites identisches Modul nachrüsten.') }
    }
    if ($script:Sys.RamGB -le 8) { $hints.Add('8 GB RAM oder weniger - für Windows 11 mit Browser und Office knapp; 16 GB empfohlen.') }

    foreach ($g in $gpus) {
        $dd = ''; if ($g.DriverDate) { $dd = $g.DriverDate.ToString('dd.MM.yyyy') }
        $ver = [string]$g.DriverVersion
        if ($g.Name -match 'NVIDIA') { $nv = Get-NvidiaInstalled $g; if ($nv) { $ver = $nv + '  (' + $g.DriverVersion + ')' } }
        Out-Line ('Grafik       : ' + $g.Name + '  -  Treiber ' + $ver + ' vom ' + $dd)
        if ($g.CurrentRefreshRate) {
            Out-Line ('               ' + $g.CurrentHorizontalResolution + ' x ' + $g.CurrentVerticalResolution + ' bei ' + $g.CurrentRefreshRate + ' Hz')
            if ([int]$g.CurrentRefreshRate -le 60 -and -not $script:Sys.IsLaptop) { $hints.Add('Bildschirm läuft mit ' + $g.CurrentRefreshRate + ' Hz. Falls der Monitor mehr kann: Einstellungen > Anzeige > Erweiterte Anzeige.') }
        }
    }

    try {
        foreach ($d in @(Get-PhysicalDisk -ErrorAction Stop)) {
            Out-Line ('Datenträger  : {0}  {1}/{2}  {3} GB  Zustand {4}  Firmware {5}' -f $d.FriendlyName, $d.MediaType, $d.BusType, [math]::Round($d.Size / 1GB), $d.HealthStatus, $d.FirmwareVersion)
            if ([string]$d.HealthStatus -ne 'Healthy') { $hints.Add('Datenträger "' + $d.FriendlyName + '" meldet Zustand ' + $d.HealthStatus + ' - Daten sichern, SMART prüfen!') }
        }
        foreach ($v in @(Get-Volume -ErrorAction Stop | Where-Object { $_.DriveLetter -and $_.DriveType -eq 'Fixed' -and $_.Size -gt 0 })) {
            $pct = [math]::Round(100 * $v.SizeRemaining / $v.Size)
            Out-Line ('               {0}:  {1} GB frei von {2} GB ({3} %)' -f $v.DriveLetter, [math]::Round($v.SizeRemaining / 1GB), [math]::Round($v.Size / 1GB), $pct)
            if ($pct -lt 12) { $hints.Add('Laufwerk ' + $v.DriveLetter + ': nur noch ' + $pct + ' % frei - SSDs werden unter ca. 10-15 % spürbar langsamer.') }
        }
    }
    catch { }
    if ($script:Sys.SysMedia -eq 'HDD') { $hints.Add('Windows liegt auf einer Festplatte (HDD). Der Umzug auf eine SSD bringt mehr als alle Software-Maßnahmen zusammen.') }

    $plan = Get-ActivePlan
    Out-Line ('Energieplan  : ' + $plan.Name)
    if (-not (Test-LaptopLimits) -and $plan.Name -match 'Ausbalanciert|Balanced|Energiespar|Power saver') { $hints.Add('Energieplan "' + $plan.Name + '" - auf dem Desktop bringt "Ultimative Leistung" schnellere Reaktion unter Last.') }

    try {
        $dg = Get-CimInstance -Namespace 'root\Microsoft\Windows\DeviceGuard' -ClassName Win32_DeviceGuard -ErrorAction Stop
        $vbs = [int]$dg.VirtualizationBasedSecurityStatus -eq 2
        $hvci = @($dg.SecurityServicesRunning) -contains 2
        Out-Line ('Sicherheit   : VBS ' + $(if ($vbs) { 'aktiv' } else { 'aus' }) + ', Speicher-Integrität ' + $(if ($hvci) { 'aktiv' } else { 'aus' }))
        if ($hvci) { $hints.Add('Speicher-Integrität (HVCI) ist aktiv: sinnvoller Schutz, kostet in Spielen aber einige Prozent FPS. Abschalten nur als bewusste Abwägung (Menüpunkt G).') }
    }
    catch { }
    try {
        $av = @(Get-CimInstance -Namespace 'root\SecurityCenter2' -ClassName AntiVirusProduct -ErrorAction Stop | ForEach-Object { $_.displayName } | Select-Object -Unique)
        Out-Line ('Virenschutz  : ' + ($av -join ', '))
        if ($av.Count -gt 2) { $hints.Add('Mehrere Virenscanner registriert (' + ($av -join ', ') + '). Zwei Echtzeit-Scanner gleichzeitig bremsen jeden Dateizugriff.') }
    }
    catch { }

    $hags = Get-RegValue 'HKLM\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' 'HwSchMode'
    $gm = Get-RegValue 'HKCU\Software\Microsoft\GameBar' 'AutoGameModeEnabled'
    Out-Line ('Spiele       : Spielmodus ' + $(if ($gm -eq 0) { 'aus' } else { 'an' }) + ', HAGS ' + $(if ($hags -eq 2) { 'an' } else { 'aus' }))

    $auto = @(Get-CimInstance Win32_StartupCommand -ErrorAction SilentlyContinue)
    Out-Line ('Autostart    : ' + $auto.Count + ' Einträge')
    foreach ($a in $auto) { Out-Line ('               ' + $a.Name) }
    if ($auto.Count -gt 12) { $hints.Add($auto.Count.ToString() + ' Autostart-Programme - im Task-Manager (Strg+Umschalt+Esc > Autostart) alles Unnötige deaktivieren. Das ist meist die wirksamste Einzelmaßnahme.') }
    $dead = @(Get-AutoEntries | Where-Object { Test-DeadEntry $_ })
    if ($dead.Count -gt 0) { $hints.Add($dead.Count.ToString() + ' tote Autostart-Einträge gefunden (Menüpunkt T).') }

    Out-Line 'Größte Speicherverbraucher:'
    Get-Process | Group-Object ProcessName | ForEach-Object { [pscustomobject]@{ Name = $_.Name; MB = [math]::Round((($_.Group | Measure-Object WorkingSet64 -Sum).Sum) / 1MB); N = $_.Count } } |
        Sort-Object MB -Descending | Select-Object -First 6 | ForEach-Object { Out-Line ('               {0,-28} {1,6} MB  ({2} Prozesse)' -f $_.Name, $_.MB, $_.N) }

    $pending = (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired') -or (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending')
    if ($pending) { $hints.Add('Ein Neustart steht aus (Windows Update) - erst neu starten, dann optimieren.') }

    Invoke-AnalysisExtra $rep $hints

    Write-Log 'Auffälligkeiten' Head
    $rep.Add(''); $rep.Add('AUFFAELLIGKEITEN')
    if ($hints.Count -eq 0) { Out-Line 'Keine - das System ist in den geprüften Punkten sauber eingerichtet.' }
    foreach ($h in $hints) { Out-Line ('* ' + $h); Add-Todo 'Manuell' $h 'Systemanalyse' }
    Update-PendingManual @($hints)

    $file = Join-Path (Get-OutDir) 'Systembericht.txt'
    Set-Content -LiteralPath $file -Value $rep -Encoding UTF8
    Write-Log ''
    Write-Log ('Bericht gespeichert: ' + $file) Ok
}

# ======================================================================================
#  7  TREIBER- UND FIRMWARE-SUCHE  (installiert nichts)
# ======================================================================================
function Get-SupportLinks {
    $bb = Get-CimInstance Win32_BaseBoard
    $cs = Get-CimInstance Win32_ComputerSystem
    $bios = Get-CimInstance Win32_BIOS
    $cpu = $script:Sys.Cpu
    $links = [System.Collections.Generic.List[object]]::new()
    function Add-Link([string]$t, [string]$u) { $links.Add([pscustomobject]@{ Text = $t; Url = $u }) }

    $maker = [string]$cs.Manufacturer
    if ($maker -match 'Dell' -and $bios.SerialNumber) {
        Add-Link 'Dell: Treiber und BIOS zum Service-Tag' ('https://www.dell.com/support/home/de-de/product-support/servicetag/' + $bios.SerialNumber.Trim() + '/drivers')
    }
    else {
        $q = if ($script:Sys.IsLaptop -or $maker -match 'Dell|HP|Hewlett|Lenovo|Fujitsu|Acer|Microsoft') { $maker + ' ' + $cs.Model } else { $bb.Manufacturer + ' ' + $bb.Product }
        Add-Link ('Hersteller-Support (BIOS, Chipsatz, LAN, Audio): ' + $q) ('https://www.google.com/search?q=' + [uri]::EscapeDataString($q + ' support treiber bios download'))
    }
    if ($cpu -match 'Intel') { Add-Link 'Intel Treiber- und Support-Assistent (Chipsatz, Grafik, WLAN, Bluetooth, LAN)' 'https://www.intel.de/content/www/de/de/support/detect.html' }
    if ($cpu -match 'AMD') { Add-Link 'AMD Chipsatz- und Grafiktreiber' 'https://www.amd.com/de/support/download/drivers.html' }
    $g = $script:Sys.Gpu
    if ($g -match 'NVIDIA') { Add-Link 'NVIDIA-Treiber' 'https://www.nvidia.com/de-de/drivers/' }
    if ($g -match 'Radeon|AMD' -and $cpu -notmatch 'AMD') { Add-Link 'AMD Radeon-Treiber' 'https://www.amd.com/de/support/download/drivers.html' }
    return $links
}

function Invoke-DriverSearch {
    Write-Log 'Treiber und Firmware' Head
    $rep = New-Object System.Collections.Generic.List[string]
    function Out-Line([string]$l, [string]$lvl = 'Info') { $rep.Add($l); Write-Log $l $lvl }

    # --- 1. Installierte Treiber der wichtigen Komponenten ---------------------------
    Out-Line 'Installierte Treiber (ohne Microsoft-Standardtreiber):'
    $classes = 'DISPLAY', 'NET', 'MEDIA', 'SYSTEM', 'HDC', 'SCSIADAPTER', 'FIRMWARE', 'BLUETOOTH', 'USB'
    $label = @{ DISPLAY = 'Grafik'; NET = 'Netzwerk'; MEDIA = 'Audio'; SYSTEM = 'Chipsatz'; HDC = 'Storage'; SCSIADAPTER = 'Storage'; FIRMWARE = 'Firmware'; BLUETOOTH = 'Bluetooth'; USB = 'USB' }
    $now = Get-Date
    $drv = @(Get-CimInstance Win32_PnPSignedDriver -ErrorAction SilentlyContinue |
            Where-Object { $_.DeviceName -and $_.DriverVersion -and $classes -contains ([string]$_.DeviceClass).ToUpper() -and [string]$_.DriverProviderName -notmatch '^Microsoft' })
    $old = 0
    $drv | Group-Object { ([string]$_.DeviceClass).ToUpper() + '|' + $_.DriverProviderName + '|' + $_.DriverVersion } | Sort-Object Name | ForEach-Object {
        $d = $_.Group[0]
        $name = [string]$d.DeviceName
        if ($_.Count -gt 1) { $name += ' (+' + ($_.Count - 1) + ')' }
        if ($name.Length -gt 52) { $name = $name.Substring(0, 52) }
        $date = ''; $flag = ''
        if ($d.DriverDate) {
            $date = $d.DriverDate.ToString('dd.MM.yyyy')
            # Intel-Chipsatz-INFs tragen absichtlich Uralt-Daten (1968/1970) - kein Alters-Hinweis
            if ($d.DriverDate.Year -ge 2010 -and ($now - $d.DriverDate).TotalDays -gt 1095) { $flag = '  <- älter als 3 Jahre'; $old++ }
        }
        Out-Line ('  {0,-9} {1,-52} {2,-18} {3}{4}' -f $label[([string]$d.DeviceClass).ToUpper()], $name, $d.DriverVersion, $date, $flag)
    }
    if ($old -gt 0) { Out-Line ("  $old Treiber sind älter als 3 Jahre - nicht automatisch schlecht, aber einen Blick wert.") }

    # --- 2. Windows Update: Treiber und Firmware (auch optionale) ---------------------
    Out-Line ''
    Out-Line 'Windows Update wird nach Treibern und Firmware gefragt (bis zu 1 Minute) ...'
    $job = Start-Job -ScriptBlock {
        try {
            $s = (New-Object -ComObject Microsoft.Update.Session).CreateUpdateSearcher()
            try { $s.ServerSelection = 2 } catch { }
            $r = $s.Search("IsInstalled=0 and Type='Driver'")
            foreach ($u in $r.Updates) { '{0}  [{1}, {2}]' -f $u.Title, $u.DriverClass, ([datetime]$u.DriverVerDate).ToString('dd.MM.yyyy') }
        }
        catch { 'FEHLER: ' + $_.Exception.Message }
    }
    while ($job.State -eq 'Running') { Start-Sleep -Milliseconds 200 }
    $wu = @(Receive-Job $job -ErrorAction SilentlyContinue); Remove-Job $job -Force -ErrorAction SilentlyContinue
    if ($wu.Count -eq 0) { Out-Line 'Windows Update kennt keine neueren Treiber oder Firmware für dieses Gerät.' Ok }
    elseif ([string]$wu[0] -like 'FEHLER:*') { Out-Line ('Windows-Update-Abfrage nicht möglich (WSUS/Richtlinie?): ' + $wu[0]) Warn }
    else {
        Out-Line ($wu.Count.ToString() + ' Treiber/Firmware-Update(s) verfügbar:') Warn
        foreach ($u in $wu) { Out-Line ('  * ' + $u) }
        Out-Line '  Installieren: Einstellungen > Windows Update > Erweiterte Optionen > Optionale Updates'
    }

    # --- 3. NVIDIA: installierte gegen aktuelle Version -------------------------------
    $nvGpu = Get-CimInstance Win32_VideoController | Where-Object { $_.Name -match 'NVIDIA' } | Select-Object -First 1
    if ($nvGpu) {
        Out-Line ''
        $inst = Get-NvidiaInstalled $nvGpu
        try {
            [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
            # Öffentlicher Nachschlagedienst von NVIDIA (derselbe, den die Treiber-Webseite benutzt)
            $uri = 'https://gfwsl.geforce.com/services_toolkit/services/com/nvidia/services/AjaxDriverService.php?func=DriverManualLookup&psid=120&pfid=929&osID=57&languageCode=1031&beta=0&isWHQL=1&dltype=-1&dch=1&upCRD=0&sort1=0&numberOfResults=1'
            $resp = Invoke-RestMethod -Uri $uri -TimeoutSec 15 -UseBasicParsing
            $info = $resp.IDS[0].downloadInfo
            $latest = [string]$info.Version
            if ($inst -and $latest -and ([version]$inst -lt [version]$latest)) {
                Out-Line ("NVIDIA: installiert $inst, aktuell ist $latest (" + [uri]::UnescapeDataString([string]$info.ReleaseDateTime) + ')') Warn
                Out-Line ('  Download: ' + [string]$info.DownloadURL)
            }
            else { Out-Line ("NVIDIA: Treiber $inst ist aktuell (neueste Game-Ready-Version: $latest)") Ok }
            Out-Line '  Hinweis: verglichen wird mit dem Treiber für aktuelle GeForce-Karten; GTX 900 und älter bekommen eigene Legacy-Treiber.'
        }
        catch { Out-Line ("NVIDIA: installiert $inst - Online-Abfrage nicht möglich (" + $_.Exception.Message + ')') Warn }
    }

    # --- 4. BIOS / UEFI ---------------------------------------------------------------
    $bios = Get-CimInstance Win32_BIOS
    $bb = Get-CimInstance Win32_BaseBoard
    Out-Line ''
    Out-Line ('BIOS/UEFI: ' + $bb.Manufacturer + ' ' + $bb.Product + ' - Version ' + $bios.SMBIOSBIOSVersion + $(if ($bios.ReleaseDate) { ' vom ' + $bios.ReleaseDate.ToString('dd.MM.yyyy') }))
    Out-Line '  Für BIOS-Versionen gibt es keine herstellerübergreifende Abfrage - bitte auf der Support-Seite vergleichen (Link unten).'

    # --- 5. Hersteller-Werkzeuge und Links --------------------------------------------
    Out-Line ''
    Out-Line 'Passende Hersteller-Werkzeuge (einmalig installieren, prüfen danach selbst):'
    if ($script:Sys.Cpu -match 'Intel') { Out-Line '  winget install --id Intel.IntelDriverAndSupportAssistant' }
    $maker = [string](Get-CimInstance Win32_ComputerSystem).Manufacturer
    if ($maker -match 'Dell') { Out-Line '  winget install --id Dell.CommandUpdate' }
    if ($maker -match 'Lenovo') { Out-Line '  winget install --id Lenovo.SystemUpdate' }
    if ($script:Sys.HasWinget) { Out-Line '  Bereits installierte Programme/Treiber-Tools: Menüpunkt 6' }
    Out-Line ''
    Out-Line 'Support-Seiten:'
    $links = @(Get-SupportLinks)
    foreach ($l in $links) { Out-Line ('  ' + $l.Text); Out-Line ('    ' + $l.Url) }

    $file = Join-Path (Get-OutDir) 'Treiberbericht.txt'
    Set-Content -LiteralPath $file -Value $rep -Encoding UTF8
    Write-Log ''
    Write-Log ('Bericht gespeichert: ' + $file) Ok
    if (-not $script:User.Other -and $links.Count -gt 0) {
        if (Confirm-Ask ('Die ' + $links.Count + ' Support-Seiten jetzt im Browser öffnen?')) { foreach ($l in $links) { Open-Url $l.Url; Start-Sleep -Milliseconds 400 } }
    }
}

# ======================================================================================
#  8  ABLAUFSTEUERUNG
# ======================================================================================
# ======================================================================================
#  8.1  VERGLEICHSLAUF: alle Maßnahmen, alle Rückfragen mit "Ja" (inkl. winget, Scan S und Tausch T) + Zusammenfassung
# ======================================================================================
$script:AutoYes = $false
$script:CollectSummary = $false
$script:Summary = [System.Collections.Generic.List[object]]::new()

# Antwort für eine Rückfrage im Automatikmodus: J/N -> J, R/D/N -> R, winget "Bei Problemen" -> A (automatisch schließen)
function Get-AutoAnswer {
    param([string]$Prompt, [string]$Default = '')
    if ($Prompt -match '\[A\] laufende Programme automatisch') { return 'A' }
    if ($Prompt -match '\[R\]') { return 'R' }
    if ($Prompt -match '\[J[\]/]') { return 'J' }
    return $Default
}

function Invoke-CompareRun {
    Write-Host ''
    Write-Host '  Vergleichslauf: ALLE Maßnahmen, jede Rückfrage wird mit "Ja" beantwortet - auch Deinstallieren, Tausch,' -ForegroundColor Yellow
    Write-Host '  Neuinstallation, Freigaben und schutzsenkende Optionen (HVCI aus, RDP-Umleitungen). Am Ende folgt eine' -ForegroundColor Yellow
    Write-Host '  Zusammenfassung je Maßnahme mit Vergleich zur gespeicherten Auswahl.' -ForegroundColor Yellow
    $m = ([string](Read-Host '  [P] als Probelauf - nichts wird verändert (empfohlen)   [E] echt ausführen   [Z] zurück')).Trim().ToUpper()
    if ($m -ne 'P' -and $m -ne 'E') { return }
    if ($m -eq 'E') {
        $c = [string](Read-Host '  Wirklich ALLES ausführen? Zur Bestätigung ALLES eintippen')
        if ($c -cne 'ALLES') { Write-Host '  Abgebrochen.' -ForegroundColor Yellow; return }
    }
    $wasDry = $script:DryRun
    if ($m -eq 'P' -and -not $wasDry) { Enable-DryRun }
    $oldChoice = @{}
    foreach ($t in $script:Tweaks) { if ($t.Choices) { $oldChoice[$t.Id] = $t.Choice; $t.Choice = $t.Choices[0] } }
    # Read-Host innerhalb der Schritte automatisch beantworten (Menüs laufen hier nicht)
    Set-Item -Path 'function:global:Read-Host' -Value { param([object]$Prompt, [switch]$AsSecureString) $a = Get-AutoAnswer ([string]$Prompt) ''; Write-Host ([string]$Prompt + ': ' + $a + '   (automatisch)') -ForegroundColor DarkGray; return $a }
    $script:AutoYes = $true; $script:CollectSummary = $true; $script:Summary.Clear()
    Write-Trace ('Vergleichslauf: ' + $(if ($m -eq 'P') { 'Probelauf' } else { 'ECHT' }))
    try { Invoke-Tweaks @($script:Tweaks | ForEach-Object { $_.Id }) }
    finally {
        Microsoft.PowerShell.Management\Remove-Item -Path 'function:\Read-Host' -Force -ErrorAction SilentlyContinue
        $script:AutoYes = $false; $script:CollectSummary = $false
        foreach ($t in $script:Tweaks) { if ($oldChoice.ContainsKey($t.Id)) { $t.Choice = $oldChoice[$t.Id] } }
    }
    Show-CompareSummary ($m -eq 'P')
    if ($m -eq 'P' -and -not $wasDry) { Disable-DryRun }
}

function Show-CompareSummary {
    param([bool]$Dry)
    $rows = $script:Summary.ToArray()
    if ($rows.Count -eq 0) { return }
    # Tabellenzeilen sind farbig als Warnung/Fehler markiert - nicht nochmals als Offene Punkte sammeln
    $script:TodoMute = $true
    try { Show-CompareSummaryCore $rows $Dry } finally { $script:TodoMute = $false }
}

function Show-CompareSummaryCore {
    param([object[]]$rows, [bool]$Dry)
    $rep = New-Object System.Collections.Generic.List[string]
    $title = 'Zusammenfassung Vergleichslauf (' + $(if ($Dry) { 'Probelauf - nichts verändert' } else { 'echt ausgeführt' }) + ') ' + (Get-Date -Format 'dd.MM.yyyy HH:mm')
    Write-Log $title Head; $rep.Add($title); $rep.Add('')
    $ok = @($rows | Where-Object { $_.Status -eq 'ausgeführt' }); $sk = @($rows | Where-Object { $_.Status -like 'übersprungen*' }); $er = @($rows | Where-Object { $_.Status -eq 'Fehler' })
    $chg = [int](@($rows | Measure-Object Changes -Sum).Sum)
    $diff = @($rows | Where-Object { $_.Saved -notin 'ja', 'Std' -and $_.Status -eq 'ausgeführt' })
    $tot = @(
        ('Maßnahmen gesamt: ' + $rows.Count + '   ausgeführt: ' + $ok.Count + '   übersprungen: ' + $sk.Count + '   Fehler: ' + $er.Count),
        ($(if ($Dry) { 'Änderungen, die ausgeführt worden wären: ' } else { 'Änderungen: ' }) + $chg),
        ('Zusätzlich zu deiner normalen Auswahl (gespeichert "nein" bzw. optional, nicht gespeichert): ' + $diff.Count + ' Maßnahmen'),
        'Spalte "normal": ja/nein = gespeicherte Antwort, Std = Standardauswahl (läuft ohne Rückfrage), - = optional, nicht gespeichert')
    foreach ($l in $tot) { Write-Log $l; $rep.Add($l) }
    $w1 = 12; $w2 = 52
    foreach ($cat in @($rows | ForEach-Object { $_.Cat } | Select-Object -Unique)) {
        $cr = @($rows | Where-Object { $_.Cat -eq $cat })
        $h = $cat + '  (' + $cr.Count + ' Maßnahmen, ' + [int](@($cr | Measure-Object Changes -Sum).Sum) + ' Änderungen)'
        Write-Log $h Head; $rep.Add(''); $rep.Add('=== ' + $h + ' ===')
        $hd = '  ' + 'ID'.PadRight($w1) + 'Maßnahme'.PadRight($w2) + 'normal'.PadRight(13) + 'Ergebnis'.PadRight(16) + 'Änderungen'
        Write-Host $hd -ForegroundColor DarkGray; $rep.Add($hd)
        foreach ($r in $cr) {
            $tt = [string]$r.Title; if ($tt.Length -gt $w2 - 2) { $tt = $tt.Substring(0, $w2 - 3) + [char]0x2026 }
            $st = [string]$r.Status; if ($st.Length -gt 15) { $st = $st.Substring(0, 14) + [char]0x2026 }
            $line = ([string]$r.Id).PadRight($w1) + $tt.PadRight($w2) + ([string]$r.Saved).PadRight(13) + $st.PadRight(16) + [string]$r.Changes + $(if ($r.Saved -notin 'ja', 'Std' -and $r.Status -eq 'ausgeführt') { '   <- sonst nicht' } else { '' })
            Write-Log $line $(if ($r.Status -eq 'Fehler') { 'Err' } elseif ($r.Status -like 'übersprungen*') { 'Info' } elseif ($r.Saved -notin 'ja', 'Std') { 'Warn' } else { 'Ok' })
            $rep.Add('  ' + $line)
            if ($r.Status -like 'übersprungen*') { $rep.Add('      Grund: ' + $r.Reason) }
            foreach ($a in @($r.Actions)) { $rep.Add('      ' + $a) }
        }
    }
    $f = Join-Path (Get-OutDir) ('Vergleich_alles_Ja_' + $env:COMPUTERNAME + '.txt')
    Microsoft.PowerShell.Management\Set-Content -LiteralPath $f -Value $rep -Encoding UTF8
    Write-Log ('Zusammenfassung mit allen Einzeländerungen: ' + $f) Ok
    if ($Dry) { Write-Log 'Gelbe Zeilen ("<- sonst nicht") zeigen, was dieser Lauf zusätzlich zu deiner gespeicherten Auswahl tun würde.' }
}

# ------------------------------------------------------------- 8.2 Maßnahmen ausführen ---
$script:ChangeCount = 0
function Invoke-Tweaks {
    param([string[]]$Ids)
    $list = @($script:Tweaks | Where-Object { $Ids -contains $_.Id })
    if ($list.Count -eq 0) { Write-Log 'Nichts ausgewählt.' Warn; return }
    $script:ChangeCount = 0
    Write-Trace ('Start: ' + (($list | ForEach-Object { $_.Id }) -join ', '))
    if (-not $script:SigWarned -and -not (Test-Path -LiteralPath $script:SignNoAsk) -and (Get-SignState).Status -ne 'Valid') {
        $script:SigWarned = $true
        Write-Log ('Hinweis: Skript ' + $script:Sig.Text + ' - Virenscanner (z. B. Trellix) können einzelne Schritte blockieren. Signieren über Menü Z.') Warn
        if (-not (Confirm-Ask '    Trotzdem fortfahren?')) { return }
    }
    [void](Get-OutDir)
    $script:NeedReboot = $false
    $free0 = Get-FreeGB
    $all = [Diagnostics.Stopwatch]::StartNew()
    $n = 0
    $ctx0 = $script:TodoCtx
    foreach ($t in $list) {
        $n++
        $script:TodoCtx = $t.Cat + ': ' + $t.Title; $script:TodoId = $t.Id
        Write-Log ($t.Cat + ': ' + $t.Title + '   [' + $n + '/' + $list.Count + ', ' + (Get-Date -Format 'HH:mm:ss') + ']') Head
        $reason = $null
        if ($t.SkipIf) { $reason = & $t.SkipIf }
        # normale Auswahl: gespeicherte Antwort, sonst Standard (läuft ohne Rückfrage) bzw. optional (-)
        $saved = $(if ($script:Answers.ContainsKey($t.Id)) { if ($script:Answers[$t.Id].Ja) { 'ja' } else { 'nein' } } elseif ($t.On) { 'Std' } else { '-' })
        if ($reason) {
            Write-Log ('übersprungen - ' + $reason)
            Add-Todo 'Übersprungen' ([string]$reason)
            # entfällt auf diesem Gerät -> nicht mehr als "offen vom letzten Mal" anbieten
            if (-not $script:DryRun -and $script:Pending.Contains($t.Id)) { $script:Pending.Remove($t.Id) }
            if ($script:CollectSummary) { $script:Summary.Add([pscustomobject]@{ Id = $t.Id; Cat = $t.Cat; Title = $t.Title; Saved = $saved; Status = 'übersprungen'; Reason = [string]$reason; Changes = 0; Actions = @() }) }
            continue
        }
        $d0 = $script:DryActions.Count; $c0 = [int]$script:ChangeCount; $failed = $false
        [void]$script:DoneIds.Add($t.Id)
        $script:RunIssues = [System.Collections.Generic.List[object]]::new()
        $sw = [Diagnostics.Stopwatch]::StartNew()
        try { & $t.Do $t }
        catch {
            $failed = $true
            $ii = $_.InvocationInfo
            # Offener Punkt mit Fundstelle; die Protokollzeilen selbst nicht nochmals sammeln
            Add-Todo 'Fehler' ($_.Exception.Message + $(if ($ii) { '  (Skriptzeile ' + $ii.ScriptLineNumber + ')' } else { '' }))
            $script:TodoMute = $true
            Write-Log $_.Exception.Message Err
            # Fundstelle mitloggen, damit sich der Fehler ohne Rätselraten finden lässt
            if ($ii) { Write-Log ('    Zeile ' + $ii.ScriptLineNumber + ': ' + ([string]$ii.Line).Trim()) Err }
            $script:TodoMute = $false
            if ($_.ScriptStackTrace) { foreach ($sl in @(([string]$_.ScriptStackTrace) -split "`r?`n" | Select-Object -First 4)) { Write-Log ('    ' + $sl.Trim()) } }
        }
        if ($sw.Elapsed.TotalSeconds -ge 5) { Write-Log ('Dauer ' + (Format-Dauer $sw.Elapsed)) }
        Update-PendingFromRun $t @($script:RunIssues)
        $script:RunIssues = $null
        if ($script:CollectSummary) {
            $acts = @(); if ($script:DryActions.Count -gt $d0) { $acts = @($script:DryActions.GetRange($d0, $script:DryActions.Count - $d0)) }
            $nc = $(if ($script:DryRun) { $acts.Count } else { [int]$script:ChangeCount - $c0 })
            $script:Summary.Add([pscustomobject]@{ Id = $t.Id; Cat = $t.Cat; Title = $t.Title; Saved = $saved; Status = $(if ($failed) { 'Fehler' } else { 'ausgeführt' }); Reason = ''; Changes = $nc; Actions = $acts })
        }
    }
    $script:TodoCtx = $ctx0; $script:TodoId = ''
    $free1 = Get-FreeGB
    Write-Log ('Fertig nach ' + (Format-Dauer $all.Elapsed)) Head
    Write-Log ('Freier Platz auf ' + $env:SystemDrive + ' vorher ' + $free0 + ' GB, jetzt ' + $free1 + ' GB')
    if ($script:DryRun) {
        $f = Join-Path $script:OutDir ('Probelauf_' + $env:COMPUTERNAME + '.txt')
        Microsoft.PowerShell.Management\Set-Content -LiteralPath $f -Value (@('Probelauf ' + (Get-Date -Format 'dd.MM.yyyy HH:mm') + ' - folgende Änderungen wären ausgeführt worden:', '') + @($script:DryActions)) -Encoding UTF8
        Write-Log ('PROBELAUF: ' + $script:DryActions.Count + ' Änderung(en) simuliert, nichts verändert. Liste: ' + $f) Dry
        Write-Log ('Protokoll und Berichte: ' + $script:OutDir)
        Write-TodoCount
        return
    }
    Write-Log ('Sicherungen und Rueckgaengig.cmd: ' + $script:OutDir)
    # Neustarthinweis nur, wenn etwas geändert wurde (reine Abfragen wie Übersicht oder Scan ohne Behebung brauchen keinen)
    $script:TodoMute = $true
    if ($script:NeedReboot) { Write-Log 'Bitte den PC neu starten, damit alle Änderungen wirken.' Warn }
    elseif ($script:ChangeCount -gt 0) { Write-Log 'Bitte den PC neu starten, damit alle Änderungen wirken.' }
    else { Write-Log 'Keine Systemeinstellungen geändert - kein Neustart nötig.' }
    $script:TodoMute = $false
    if ($script:NeedReboot -or $script:ChangeCount -gt 0) {
        Add-Todo 'Neustart' ('PC neu starten, damit die Änderungen wirken (Lauf: ' + (($list | ForEach-Object { $_.Id }) -join ', ') + ')') 'Allgemein'
        $script:PendingReboot = @{ Seit = (Get-Date).ToString('dd.MM.yyyy HH:mm'); Boot = (Get-BootTicks) }
    }
    Save-OpenState
    Write-TodoCount
}

# ======================================================================================
#  9  MENÜ
# ======================================================================================
# ---------------------------------------------------------- 9.1 Gespeicherte Auswahl ---
# --- Gespeicherte Auswahl (Antworten auf die J/N-Fragen und Auswahlnummern) ---------------
# Pro Rechner eine Datei, damit das Skript auch von einer Freigabe für mehrere PCs laufen kann.
# Sicherheitsrückfragen innerhalb einzelner Schritte (Löschen, Deinstallieren, Hart beenden) werden NIE gemerkt.
$script:AnswerFile  = Join-Path $script:Root ('Einstellungen\Auswahl_' + $env:COMPUTERNAME + '.json')
$script:Answers     = @{}
$script:AnswersDate = ''
$script:UseSaved    = $false

function Import-Answers {
    $script:Answers = @{}; $script:AnswersDate = ''
    if (-not (Test-Path -LiteralPath $script:AnswerFile)) { return }
    try {
        $o = Get-Content -LiteralPath $script:AnswerFile -Raw -Encoding UTF8 | ConvertFrom-Json
        $script:AnswersDate = [string]$o.Gespeichert
        if ($o -and $o.Antworten) { foreach ($p in @($o.Antworten.PSObject.Properties | Where-Object { $_ })) { $script:Answers[$p.Name] = @{ Ja = [bool]$p.Value.Ja; Wahl = [string]$p.Value.Wahl } } }
    }
    catch { Write-Host ('  Gespeicherte Auswahl nicht lesbar (' + $_.Exception.Message + ') - wird neu angelegt.') -ForegroundColor Yellow }
}

function Save-Answer {
    param([string]$Id, [bool]$Take, [string]$Choice = '')
    if ($script:DryRun) { $script:Answers[$Id] = @{ Ja = $Take; Wahl = $(if ($Take) { $Choice } else { '' }) }; return }
    $script:Answers[$Id] = @{ Ja = $Take; Wahl = $(if ($Take) { $Choice } else { '' }) }
    $script:AnswersDate = (Get-Date).ToString('dd.MM.yyyy HH:mm')
    try {
        New-Item -ItemType Directory -Path (Split-Path -Parent $script:AnswerFile) -Force | Out-Null
        $data = [ordered]@{ Gespeichert = $script:AnswersDate; Rechner = $env:COMPUTERNAME; Version = $script:Version; Antworten = $script:Answers }
        Set-Content -LiteralPath $script:AnswerFile -Value ($data | ConvertTo-Json -Depth 4) -Encoding UTF8
    }
    catch { Write-Host ('  Auswahl konnte nicht gespeichert werden: ' + $_.Exception.Message) -ForegroundColor Yellow }
}

function Get-AnswerTitle {
    param([string]$Id)
    if ($Id -eq 'winget_modus') { return 'winget: Vorgehen bei Problemen' }
    $t = $script:Tweaks | Where-Object { $_.Id -eq $Id } | Select-Object -First 1
    if ($t) { return ($t.Cat + ': ' + $t.Title) }
    return ($Id + '  (in dieser Version nicht mehr vorhanden)')
}

function Show-Answers {
    if ($script:Answers.Count -eq 0) { Write-Host '  Keine gespeicherte Auswahl.' -ForegroundColor DarkGray; return }
    Write-Host ('  Gespeicherte Auswahl vom ' + $script:AnswersDate + ' (' + $script:AnswerFile + '):') -ForegroundColor Cyan
    foreach ($id in ($script:Answers.Keys | Sort-Object { Get-AnswerTitle $_ })) {
        $a = $script:Answers[$id]
        $v = $(if ($id -eq 'winget_modus') { $a.Wahl } elseif ($a.Ja) { 'ja' + $(if ($a.Wahl) { ' - ' + $a.Wahl } else { '' }) } else { 'nein' })
        Write-Host ('    ' + $(if ($a.Ja) { '+' } else { '-' }) + ' ' + (Get-AnswerTitle $id) + '  ->  ' + $v) -ForegroundColor $(if ($a.Ja) { 'Gray' } else { 'DarkGray' })
    }
}

function Clear-Answers {
    Remove-Item -LiteralPath $script:AnswerFile -Force -ErrorAction SilentlyContinue
    $script:Answers = @{}; $script:AnswersDate = ''; $script:UseSaved = $false
    Write-Host '  Gespeicherte Auswahl gelöscht - es wird wieder alles abgefragt.' -ForegroundColor Green
}

# Beim Start: gespeicherte Auswahl übernehmen oder neu auswählen
function Invoke-StartSavedCheck {
    Import-Answers
    if ($script:Answers.Count -eq 0) { return }
    $ja = @($script:Answers.Values | Where-Object { $_.Ja }).Count
    Write-Host ''
    Write-Host ('  Gespeicherte Auswahl vom ' + $script:AnswersDate + ': ' + $script:Answers.Count + ' Antworten (' + $ja + ' ja, ' + ($script:Answers.Count - $ja) + ' nein)') -ForegroundColor Cyan
    while ($true) {
        $a = ([string](Read-Host '  [W] wie bestätigt verwenden (Eingabe)   [N] neu auswählen   [L] Liste anzeigen   [D] löschen')).Trim().ToUpper()
        if ($a -eq 'L') { Show-Answers; continue }
        if ($a -eq 'N') { $script:UseSaved = $false; Write-Host '  Es wird neu abgefragt; die neuen Antworten ersetzen die gespeicherten.' -ForegroundColor Green; return }
        if ($a -eq 'D') { Clear-Answers; return }
        $script:UseSaved = $true
        Write-Host '  Gespeicherte Antworten werden verwendet - neue Punkte werden trotzdem abgefragt.' -ForegroundColor Green
        return
    }
}

function Show-AnswerMenu {
    Show-Answers
    Write-Host ''
    Write-Host ('  Derzeit: ' + $(if ($script:UseSaved) { 'gespeicherte Antworten werden verwendet' } else { 'es wird abgefragt' })) -ForegroundColor DarkGray
    $a = ([string](Read-Host '  [U] umschalten (verwenden / neu abfragen)   [D] gespeicherte Auswahl löschen   [Z] zurück')).Trim().ToUpper()
    if ($a -eq 'U') {
        $script:UseSaved = -not $script:UseSaved
        if ($script:UseSaved -and $script:Answers.Count -eq 0) { $script:UseSaved = $false; Write-Host '  Noch nichts gespeichert - es wird abgefragt.' -ForegroundColor Yellow }
        else { Write-Host ('  Jetzt: ' + $(if ($script:UseSaved) { 'gespeicherte Antworten werden verwendet' } else { 'es wird neu abgefragt' })) -ForegroundColor Green }
    }
    elseif ($a -eq 'D') { Clear-Answers }
}

# Stellt die Auswahl für einen Bereich zusammen: Standard-Maßnahmen ohne Rückfrage,
# optionale einzeln mit J/N. -All übernimmt alles ohne Rückfrage (außer -Ask-IDs).
function Select-Section {
    param([string]$Cat, [switch]$All, [string[]]$Ask = @(), [string[]]$Skip = @())
    $ids = @()
    foreach ($t in @($script:Tweaks | Where-Object { $_.Cat -eq $Cat -and $Skip -notcontains $_.Id })) {
        $reason = $null
        if ($t.SkipIf) { $reason = & $t.SkipIf }
        if ($reason) { Write-Host ('  - ' + $t.Title + '  [entfällt: ' + $reason + ']') -ForegroundColor DarkGray; Add-Todo 'Übersprungen' ([string]$reason) ($t.Cat + ': ' + $t.Title); continue }
        $take = ($t.On -or $All) -and ($Ask -notcontains $t.Id)
        if (-not $take) {
            $saved = $null
            if ($script:UseSaved -and $script:Answers.ContainsKey($t.Id)) { $saved = $script:Answers[$t.Id] }
            # gespeicherte Wahl nur übernehmen, wenn es die gewählte Option in dieser Version noch gibt
            if ($saved -and -not ($saved.Ja -and $t.Choices -and $t.Choices -notcontains $saved.Wahl)) {
                $take = [bool]$saved.Ja
                if ($take -and $t.Choices) { $t.Choice = $saved.Wahl }
                $info = $(if ($take) { 'ja' + $(if ($t.Choices) { ' - ' + $t.Choice } else { '' }) } else { 'nein' })
                Write-Host ('  ' + $(if ($take) { '+' } else { '-' }) + ' ' + $t.Title + '  [gespeichert: ' + $info + ']') -ForegroundColor $(if ($take) { 'Green' } else { 'DarkGray' })
            }
            else {
                Write-Host ''
                Write-Host ('  ' + $t.Title) -ForegroundColor White
                if ($t.Hint) { Write-Host ('    ' + $t.Hint) -ForegroundColor DarkGray }
                $take = ((Read-Host '    anwenden? [J/N]') -match '^[jJyY]')
                if ($take -and $t.Choices) {
                    for ($c = 0; $c -lt $t.Choices.Count; $c++) { Write-Host ('      ' + ($c + 1) + '  ' + $t.Choices[$c]) }
                    $ci = 0; [void][int]::TryParse((Read-Host '    Nummer'), [ref]$ci)
                    if ($ci -lt 1 -or $ci -gt $t.Choices.Count) { $ci = 1 }
                    $t.Choice = $t.Choices[$ci - 1]
                }
                Save-Answer $t.Id $take $(if ($take) { [string]$t.Choice } else { '' })
            }
        }
        if ($take) { $ids += $t.Id; if ($script:Declined.Contains($t.Id)) { $script:Declined.Remove($t.Id) } }
        else { $script:Declined[$t.Id] = $t }
    }
    return $ids
}

# ----------------------------------------------- 9.2 Offene Punkte, Rückgängig, Sicherungen ---
# Kurzer Zwischenstand nach jedem Lauf (Details im Menü O).
function Write-TodoCount {
    if ($script:Todo.Count -eq 0) { return }
    $parts = @($script:Todo | Group-Object Art | ForEach-Object { $_.Name + ' ' + $_.Count })
    Write-Log ('Offene Punkte dieser Sitzung: ' + ($parts -join ', ') + '   ->  Menü O (Übersicht und TXT-Export)')
}

# Menütaste, unter der eine Maßnahme zu finden ist (für den Bericht).
function Get-TweakMenuKey {
    param($T)
    if ($T.Id -eq 'restore') { return '1' }
    if ($T.Id -eq 'repair') { return '8' }
    if ($T.Id -eq 'c_dead') { return '2 bzw. T' }
    if ($T.Id -like 'winget*' -or $T.Id -eq 'vulnscan') { return '6' }
    $m = @{ $CatClean = '2'; $CatPrivacy = '3'; $CatSvc = '4'; $CatPerf = '5'; $CatApps = '7'; $CatComfort = '9'; $CatGame = 'G'; $CatNet = 'N'; $CatNv = 'V'; $CatRdp = 'R'; $CatHw = 'H' }
    if ($m.ContainsKey($T.Cat)) { return $m[$T.Cat] }
    return '?'
}

# Baut den Bericht "Offene Punkte / nicht umgesetzt" als Zeilenliste.
function Get-OpenItemsReport {
    $L = New-Object System.Collections.Generic.List[string]
    $items = @($script:Todo.ToArray())
    $L.Add('OFFENE PUNKTE / NICHT UMGESETZT  -  PC-Optimierung ' + $script:Version)
    $L.Add('Rechner : ' + $env:COMPUTERNAME + '   Benutzer: ' + $script:User.Name + '   ' + $script:Sys.OsText)
    $L.Add('Sitzung : ' + $script:SessionStart.ToString('dd.MM.yyyy HH:mm') + ' bis ' + (Get-Date -Format 'dd.MM.yyyy HH:mm'))
    if ($script:OutDir) { $L.Add('Ordner  : ' + $script:OutDir + '   (log.txt, Rueckgaengig.cmd, Berichte)') }
    try { $L.Add('Signatur: ' + (Get-SignState).Text) } catch { }
    if (@($items | Where-Object { $_.Probe }).Count) { $L.Add('Mit (P) markierte Punkte stammen aus einem Probelauf - dort wurde nichts verändert.') }

    # Standardmaßnahmen, die in dieser Sitzung nicht liefen (und auf diesem Gerät nicht entfallen)
    $std = [System.Collections.Generic.List[object]]::new()
    foreach ($t in @($script:Tweaks | Where-Object { $_.On -and -not $script:DoneIds.Contains($_.Id) })) {
        $r = $null; if ($t.SkipIf) { try { $r = & $t.SkipIf } catch { } }
        if (-not $r) { $std.Add($t) }
    }
    $dec = @($script:Declined.Values | Where-Object { -not $script:DoneIds.Contains($_.Id) })

    $order = @(
        @{ A = 'Fehler';       T = 'FEHLER - Schritt gescheitert: Ursache beheben und erneut ausführen' },
        @{ A = 'Manuell';      T = 'HANDARBEIT - kann das Skript nicht selbst erledigen (BIOS/UEFI, Hardware, Hersteller)' },
        @{ A = 'Warnung';      T = 'WARNUNGEN - nur teilweise umgesetzt oder zu prüfen' },
        @{ A = 'Neustart';     T = 'NEUSTART AUSSTEHEND' },
        @{ A = 'Übersprungen'; T = 'ÜBERSPRUNGEN - auf diesem Gerät nicht sinnvoll oder nicht möglich (Grund)' },
        @{ A = 'Hinweis';      T = 'HINWEISE' }
    )
    $sum = @(foreach ($o in $order) { $c = @($items | Where-Object { $_.Art -eq $o.A }).Count; if ($c) { $o.A + ' ' + $c } })
    if ($std.Count) { $sum += ('Standard nicht ausgeführt ' + $std.Count) }
    if ($dec.Count) { $sum += ('abgewählt ' + $dec.Count) }
    $L.Add('Übersicht: ' + $(if ($sum.Count) { $sum -join ' | ' } else { 'nichts offen' }))
    $L.Add('')

    $n = 0
    foreach ($o in $order) {
        $g = @($items | Where-Object { $_.Art -eq $o.A })
        if (-not $g.Count) { continue }
        $n++
        $L.Add(('{0}. {1}  ({2})' -f $n, $o.T, $g.Count)); $L.Add('-' * 100)
        foreach ($b in @($g | Group-Object Bereich)) {
            $L.Add('  ' + $b.Name)
            foreach ($i in $b.Group) { $L.Add('    - ' + $i.Zeit.ToString('HH:mm') + '  ' + $i.Text + $(if ($i.Probe) { '  (P)' } else { '' })) }
        }
        $L.Add('')
    }
    if ($std.Count) {
        $n++
        $L.Add(('{0}. STANDARDAUSWAHL - in dieser Sitzung nicht ausgeführt  ({1})' -f $n, $std.Count)); $L.Add('-' * 100)
        foreach ($g in @($std | Group-Object Cat)) {
            $L.Add('  ' + $g.Name)
            foreach ($t in $g.Group) { $L.Add(('    - {0,-12} {1}   [Menü {2}]' -f $t.Id, $t.Title, (Get-TweakMenuKey $t))) }
        }
        $L.Add('')
    }
    if ($dec.Count) {
        $n++
        $L.Add(('{0}. BEWUSST NICHT GEWÄHLT - optional, mit Nein beantwortet bzw. gespeichert  ({1})' -f $n, $dec.Count)); $L.Add('-' * 100)
        foreach ($g in @($dec | Group-Object Cat)) {
            $L.Add('  ' + $g.Name)
            foreach ($t in $g.Group) { $L.Add(('    - {0,-12} {1}   [Menü {2}]' -f $t.Id, $t.Title, (Get-TweakMenuKey $t))) }
        }
        $L.Add('')
    }
    # Aus früheren Läufen gemerkt und in dieser Sitzung noch nicht angegangen
    $prev = @($script:Pending.Values | Where-Object { -not $script:DoneIds.Contains($_.Id) })
    $prevMan = @($script:PendingManual | Where-Object { -not $script:TodoKeys.Contains('Manuell|Systemanalyse|' + $_.Text) })
    if ($prev.Count -or $prevMan.Count -or ($script:PendingReboot -and -not @($items | Where-Object { $_.Art -eq 'Neustart' }).Count)) {
        $n++
        $L.Add(('{0}. AUS FRÜHEREN LÄUFEN NOCH OFFEN - wird beim nächsten Start zuerst angeboten  ({1})' -f $n, ($prev.Count + $prevMan.Count + $(if ($script:PendingReboot) { 1 } else { 0 })))); $L.Add('-' * 100)
        if ($script:PendingReboot) { $L.Add('    - Neustart ausstehend seit ' + $script:PendingReboot.Seit) }
        foreach ($p in $prev) { $L.Add(('    - [{0}] {1}   ({2}){3}' -f $p.Art, $p.Titel, $p.Zeit, $(if (@($p.Texte).Count) { ': ' + (@($p.Texte) -join ' / ') } else { '' }))) }
        foreach ($m in $prevMan) { $L.Add('    - [Handarbeit] ' + $m.Text + '   (seit ' + $m.Zeit + ')') }
        $L.Add('')
    }
    if ($n -eq 0) { $L.Add('Keine offenen Punkte - alles Ausgewählte wurde ohne Fehler und Warnung umgesetzt.') }
    return $L.ToArray()
}

# Anzeige und Export nach <Sicherungsordner>\Offene_Punkte_<PC>.txt (überschreibt den Stand dieser Sitzung).
function Show-OpenItems {
    param([switch]$Quiet)
    $old = $script:TodoMute; $script:TodoMute = $true
    try {
        $lines = Get-OpenItemsReport
        $f = Join-Path (Get-OutDir) ('Offene_Punkte_' + $env:COMPUTERNAME + '.txt')
        Microsoft.PowerShell.Management\Set-Content -LiteralPath $f -Value $lines -Encoding UTF8
        if (-not $Quiet) {
            Write-Host ''
            foreach ($l in $lines) {
                $c = 'Gray'
                if ($l -match '^\d+\. FEHLER') { $c = 'Red' } elseif ($l -match '^\d+\. (HANDARBEIT|WARNUNGEN|NEUSTART)') { $c = 'Yellow' } elseif ($l -match '^(\d+\. |OFFENE PUNKTE|Übersicht)') { $c = 'Cyan' } elseif ($l -match '^  \S') { $c = 'White' }
                Write-Host $l -ForegroundColor $c
            }
        }
        Write-Host ''
        Write-Host ('  Offene Punkte gespeichert: ' + $f) -ForegroundColor Green
    }
    finally { $script:TodoMute = $old }
    return $f
}

function Show-OpenItemsMenu {
    $f = Show-OpenItems
    $a = ([string](Read-Host ('  [E] im Editor öffnen   [L] gesammelte Punkte leeren' + $(if ((Get-PendingCount) -gt 0) { '   [W] Offenes früherer Läufe jetzt bearbeiten (' + (Get-PendingCount) + ')' } else { '' }) + '   [Eingabe] zurück'))).Trim().ToUpper()
    if ($a -eq 'W') { Invoke-PendingCheck -FromMenu; return }
    if ($a -eq 'E') { try { Microsoft.PowerShell.Management\Start-Process -FilePath 'notepad.exe' -ArgumentList ('"' + $f + '"') } catch { } }
    elseif ($a -eq 'L') {
        $script:Todo.Clear(); $script:TodoKeys.Clear(); $script:Declined.Clear()
        Write-Host '  Gesammelte Punkte geleert (ausgeführte Maßnahmen bleiben gemerkt).' -ForegroundColor Green
    }
}

# --- Offen vom letzten Mal (über Sitzungen hinweg) ------------------------------------------
# Datei je Rechner: Maßnahmen mit Fehler/Warnung (zum Wiederholen), Handarbeit aus der Analyse, ausstehender Neustart.
$script:OpenFile      = Join-Path $script:Root ('Einstellungen\Offen_' + $env:COMPUTERNAME + '.json')
$script:Pending       = [ordered]@{}                                  # Id -> @{ Id; Titel; Art; Texte; Zeit }
$script:PendingManual = [System.Collections.Generic.List[object]]::new()   # @{ Text; Zeit }
$script:PendingReboot = $null                                         # @{ Seit; Boot }
$script:PendingDate   = ''
# Prüf-Maßnahmen: deren Warnungen sind Befunde (bleiben im Bericht), nur echte Fehler werden zum Wiederholen gemerkt
$script:NoRetryWarnIds = @('hw_check', 'r_check', 'wingetlist', 'wingetswap', 'vulnscan')

function Get-BootTicks {
    try { return [string](Get-CimInstance Win32_OperatingSystem -ErrorAction Stop).LastBootUpTime.Ticks } catch { return '' }
}

function Import-OpenState {
    $script:Pending.Clear(); $script:PendingManual.Clear(); $script:PendingReboot = $null; $script:PendingDate = ''
    if (-not (Test-Path -LiteralPath $script:OpenFile)) { return }
    try {
        $o = Get-Content -LiteralPath $script:OpenFile -Raw -Encoding UTF8 | ConvertFrom-Json
        $script:PendingDate = [string]$o.Gespeichert
        foreach ($p in @($o.Wiederholen | Where-Object { $_ -and $_.Id })) {
            $tw = $script:Tweaks | Where-Object { $_.Id -eq [string]$p.Id } | Select-Object -First 1
            if (-not $tw) { continue }   # Maßnahme gibt es in dieser Version nicht mehr
            $script:Pending[$tw.Id] = @{ Id = $tw.Id; Titel = ($tw.Cat + ': ' + $tw.Title); Art = [string]$p.Art; Texte = @($p.Texte | ForEach-Object { [string]$_ }); Zeit = [string]$p.Zeit }
        }
        foreach ($m in @($o.Manuell | Where-Object { $_ -and $_.Text })) { $script:PendingManual.Add(@{ Text = [string]$m.Text; Zeit = [string]$m.Zeit }) }
        if ($o.Neustart -and $o.Neustart.Boot) {
            $now = Get-BootTicks
            # Neustart erledigt, wenn der Rechner seitdem neu gestartet wurde (Herunterfahren mit Schnellstart zählt nicht)
            if ($now -and ([int64]$now -le [int64]$o.Neustart.Boot + 100000000)) { $script:PendingReboot = @{ Seit = [string]$o.Neustart.Seit; Boot = [string]$o.Neustart.Boot } }
        }
    }
    catch { Write-Host ('  Offene Punkte vom letzten Mal nicht lesbar (' + $_.Exception.Message + ') - werden neu angelegt.') -ForegroundColor Yellow }
}

function Save-OpenState {
    if ($script:DryRun) { return }   # Probelauf ändert nichts - auch nicht diese Liste
    try {
        if ($script:Pending.Count -eq 0 -and $script:PendingManual.Count -eq 0 -and -not $script:PendingReboot) {
            if (Test-Path -LiteralPath $script:OpenFile) { Microsoft.PowerShell.Management\Remove-Item -LiteralPath $script:OpenFile -Force -ErrorAction SilentlyContinue }
            return
        }
        New-Item -ItemType Directory -Path (Split-Path -Parent $script:OpenFile) -Force | Out-Null
        $data = [ordered]@{
            Gespeichert = (Get-Date).ToString('dd.MM.yyyy HH:mm'); Rechner = $env:COMPUTERNAME; Version = $script:Version
            Wiederholen = @($script:Pending.Values | ForEach-Object { [ordered]@{ Id = $_.Id; Art = $_.Art; Texte = @($_.Texte); Zeit = $_.Zeit } })
            Manuell     = @($script:PendingManual | ForEach-Object { [ordered]@{ Text = $_.Text; Zeit = $_.Zeit } })
            Neustart    = $script:PendingReboot
        }
        Microsoft.PowerShell.Management\Set-Content -LiteralPath $script:OpenFile -Value ($data | ConvertTo-Json -Depth 5) -Encoding UTF8
        $script:PendingDate = $data.Gespeichert
    }
    catch { Write-Host ('  Offene Punkte konnten nicht gemerkt werden: ' + $_.Exception.Message) -ForegroundColor Yellow }
}

# Nach jeder Maßnahme: mit Fehler/Warnung merken, fehlerfrei -> aus der Liste nehmen
function Update-PendingFromRun {
    param($T, [object[]]$Issues)
    if ($script:DryRun) { return }
    $err = @($Issues | Where-Object { $_.Art -eq 'Fehler' })
    $relevant = $(if ($script:NoRetryWarnIds -contains $T.Id) { $err } else { @($Issues) })
    if ($relevant.Count -gt 0) {
        $script:Pending[$T.Id] = @{ Id = $T.Id; Titel = ($T.Cat + ': ' + $T.Title); Art = $(if ($err.Count) { 'Fehler' } else { 'Warnung' })
            Texte = @($relevant | Select-Object -First 4 | ForEach-Object { $_.Text }); Zeit = (Get-Date).ToString('dd.MM.yyyy HH:mm') }
    }
    elseif ($script:Pending.Contains($T.Id)) {
        $script:Pending.Remove($T.Id)
        Write-Log ('Offen vom letzten Mal - jetzt erledigt: ' + $T.Title) Ok
    }
}

# Nach einer Systemanalyse: Handarbeit = aktuelle Auffälligkeiten; was nicht mehr auffällt, gilt als erledigt
function Update-PendingManual {
    param([string[]]$Hints)
    foreach ($m in @($script:PendingManual)) { if ($Hints -notcontains $m.Text) { Write-Log ('Handarbeit erledigt (fällt nicht mehr auf): ' + $m.Text) Ok } }
    $old = @{}; foreach ($m in $script:PendingManual) { $old[$m.Text] = $m.Zeit }
    $script:PendingManual.Clear()
    foreach ($h in $Hints) { $script:PendingManual.Add(@{ Text = $h; Zeit = $(if ($old.ContainsKey($h)) { $old[$h] } else { (Get-Date).ToString('dd.MM.yyyy HH:mm') }) }) }
    Save-OpenState
}

function Get-PendingCount { return ($script:Pending.Count + $script:PendingManual.Count + $(if ($script:PendingReboot) { 1 } else { 0 })) }

# Zahlen wie "1,3", "2-4" oder "alle" in eine Liste von Nummern 1..Max
function ConvertTo-NumberList {
    param([string]$Text, [int]$Max)
    $r = New-Object System.Collections.Generic.List[int]
    if ($Text -match '^\s*(alle|a)\s*$') { 1..$Max | ForEach-Object { $r.Add($_) }; return , $r }
    foreach ($p in ($Text -split '[,; ]+' | Where-Object { $_ })) {
        if ($p -match '^(\d+)-(\d+)$') { foreach ($i in [int]$Matches[1]..[int]$Matches[2]) { if ($i -ge 1 -and $i -le $Max -and -not $r.Contains($i)) { $r.Add($i) } } }
        elseif ($p -match '^\d+$') { $i = [int]$p; if ($i -ge 1 -and $i -le $Max -and -not $r.Contains($i)) { $r.Add($i) } }
    }
    return , $r
}

# Abfrage beim Start (bzw. über O -> W): Offenes vom letzten Mal zuerst erledigen?
function Invoke-PendingCheck {
    param([switch]$FromMenu)
    while ($true) {
        if ((Get-PendingCount) -eq 0) { if ($FromMenu) { Write-Host '  Aus früheren Läufen ist nichts offen.' -ForegroundColor Green }; return }
        $retry = @($script:Pending.Values)
        $man = @($script:PendingManual)
        Write-Host ''
        Write-Host ('  OFFEN VOM LETZTEN MAL' + $(if ($script:PendingDate) { ' (Stand ' + $script:PendingDate + ')' } else { '' })) -ForegroundColor Cyan
        if ($script:PendingReboot) { Write-Host ('  !  Neustart steht noch aus (Änderungen vom ' + $script:PendingReboot.Seit + ') - am besten erst neu starten (Neustart, nicht Herunterfahren).') -ForegroundColor Yellow }
        $i = 0
        if ($retry.Count) { Write-Host '  Zum Wiederholen:' -ForegroundColor White }
        foreach ($p in $retry) {
            $i++
            Write-Host ('  {0,3}  [{1}]  {2}   ({3})' -f $i, $p.Art, $p.Titel, $p.Zeit) -ForegroundColor $(if ($p.Art -eq 'Fehler') { 'Red' } else { 'Yellow' })
            foreach ($x in @($p.Texte | Select-Object -First 2)) { Write-Host ('         ' + $x) -ForegroundColor DarkGray }
        }
        if ($man.Count) { Write-Host '  Handarbeit (kann das Skript nicht selbst; wird bei der nächsten Analyse S automatisch abgehakt):' -ForegroundColor White }
        foreach ($m in $man) { $i++; Write-Host ('  {0,3}  {1}' -f $i, $m.Text) -ForegroundColor Gray }
        Write-Host ''
        $def = $(if ($retry.Count -and -not $script:PendingReboot) { 'J' } else { 'S' })
        $prompt = $(if ($retry.Count) { '  [J] jetzt erledigen: alle wiederholen   [A] auswählen   [E] als erledigt markieren   [S] später' } else { '  [E] als erledigt markieren   [S] später' }) + '  (Eingabe = ' + $def + ')'
        $a = ([string](Read-Host $prompt)).Trim().ToUpper()
        if (-not $a) { $a = $def }
        switch ($a) {
            'J' {
                if (-not $retry.Count) { continue }
                Invoke-Tweaks @($retry | ForEach-Object { $_.Id })
                Write-Host ''; [void](Read-Host 'Weiter mit Eingabe')
                return
            }
            'A' {
                if (-not $retry.Count) { continue }
                $nums = ConvertTo-NumberList ([string](Read-Host ('  Nummern zum Wiederholen (z. B. 1,3 oder 1-' + $retry.Count + ')'))) $retry.Count
                if ($nums.Count -eq 0) { continue }
                Invoke-Tweaks @($nums | ForEach-Object { $retry[$_ - 1].Id })
                Write-Host ''; [void](Read-Host 'Weiter mit Eingabe')
                return
            }
            'E' {
                $max = $retry.Count + $man.Count
                $txt = [string](Read-Host ('  Welche Nummern sind erledigt bzw. sollen nicht mehr gefragt werden? (z. B. 2,4 / alle' + $(if ($script:PendingReboot) { ' / N = Neustart' } else { '' }) + ')'))
                if ($txt -match '^\s*[nN]\s*$') { $script:PendingReboot = $null }
                else {
                    $nums = ConvertTo-NumberList $txt $max
                    foreach ($k in @($nums | Where-Object { $_ -le $retry.Count })) { $script:Pending.Remove($retry[$k - 1].Id) }
                    foreach ($k in @($nums | Where-Object { $_ -gt $retry.Count })) { [void]$script:PendingManual.Remove($man[$k - $retry.Count - 1]) }
                    if ($txt -match '^\s*alle\s*$') { $script:PendingReboot = $null }
                }
                Save-OpenState
                continue
            }
            default { return }
        }
    }
}

# --- Rückgängig und Sicherungsordner --------------------------------------------------------
function Get-BackupDirs {
    $base = Join-Path $script:Root 'Sicherungen'
    return @(Get-ChildItem -LiteralPath $base -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '^\d{8}_\d{6}$' } | Sort-Object Name -Descending)
}

function Get-UndoLines {
    param([string]$Dir)
    $f = Join-Path $Dir 'Rueckgaengig.cmd'
    if (-not (Test-Path -LiteralPath $f)) { return @() }
    return @(Get-Content -LiteralPath $f -Encoding UTF8 -ErrorAction SilentlyContinue | Where-Object { $_ -and $_ -notmatch '^\s*(@echo|REM\b|chcp\b)' })
}

function Get-DirMB {
    param([string]$Dir)
    return [math]::Round([double](Get-ChildItem -LiteralPath $Dir -Recurse -File -Force -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum / 1MB, 1)
}

function Invoke-UndoRun {
    param($Dir)
    $f = Join-Path $Dir.FullName 'Rueckgaengig.cmd'
    $lines = Get-UndoLines $Dir.FullName
    if ($lines.Count -eq 0) { Write-Log ('Lauf ' + $Dir.Name + ': Rueckgaengig.cmd enthält keine Rücknahme (nichts geändert bzw. nur Hinweise).'); return }
    Write-Host ''
    Write-Host ('  ' + $f) -ForegroundColor Cyan
    foreach ($l in @($lines | Select-Object -First 40)) { Write-Host ('    ' + $l) -ForegroundColor DarkGray }
    $total = $lines.Count
    if ($total -gt 40) { Write-Host ('    ... (+' + ($total - 40) + ' Zeilen)') -ForegroundColor DarkGray }
    Write-Host '  Zurückgesetzt werden Registry, Dienste, Aufgaben, Energieplan, Netzwerk- und NVIDIA-Einstellungen.' -ForegroundColor Yellow
    Write-Host '  NICHT zurück kommen: entfernte Apps, gelöschte Dateien/Caches, winget-Updates und Deinstallationen.' -ForegroundColor Yellow
    if (-not (Confirm-Ask ('    Rücknahme des Laufs ' + $Dir.Name + ' (' + $lines.Count + ' Befehle) jetzt ausführen?'))) { return }
    [void](Get-OutDir)
    $script:TodoCtx = 'Rückgängig ' + $Dir.Name
    Write-Log ('Rückgängig: ' + $f) Head
    if ($script:DryRun) { Add-DryAction ('würde ausführen: ' + $f + ' (' + $lines.Count + ' Befehle)'); return }
    # Rueckgaengig.cmd schaltet die Konsole auf UTF-8 (chcp 65001) - danach die Kodierung dieses Fensters wiederherstellen
    $oe = [Console]::OutputEncoding; $ie = [Console]::InputEncoding
    try {
        try { [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false) } catch { }
        & $f 2>&1 | ForEach-Object { if ([string]$_) { Write-Log ([string]$_) } }
    }
    finally { try { [Console]::OutputEncoding = $oe; [Console]::InputEncoding = $ie } catch { } }
    if ($LASTEXITCODE) { Write-Log ('Rueckgaengig.cmd endete mit Code ' + $LASTEXITCODE + ' - einzelne Zeilen ggf. von Hand in einer Admin-Eingabeaufforderung ausführen.') Warn }
    else { Write-Log 'Rücknahme ausgeführt.' Ok }
    Add-Todo 'Neustart' ('Nach der Rücknahme von ' + $Dir.Name + ' neu starten') 'Allgemein'
    Write-Log 'Bitte den PC neu starten, damit die Rücknahme vollständig wirkt.'
}

function Remove-OldBackups {
    $dirs = @(Get-BackupDirs | Where-Object { -not $script:OutDir -or $_.FullName -ne $script:OutDir })
    $keep = $script:SicherungenBehalten
    if ($dirs.Count -le $keep) { Write-Log ('Nur ' + $dirs.Count + ' frühere Sicherungen vorhanden - nichts aufzuräumen (behalten werden ' + $keep + ').'); return }
    $old = @($dirs | Select-Object -Skip $keep)
    $mb = 0; foreach ($d in $old) { $mb += Get-DirMB $d.FullName }
    Write-Host ''
    Write-Host ('  Älter als die letzten ' + $keep + ' Läufe:') -ForegroundColor Cyan
    foreach ($d in $old) { Write-Host ('    ' + $d.Name + '   ' + (Get-UndoLines $d.FullName).Count + ' Rücknahme-Befehle') -ForegroundColor DarkGray }
    if (-not (Confirm-Ask ('    ' + $old.Count + ' Sicherungsordner (' + [math]::Round($mb, 1) + ' MB) löschen? Deren Rücknahme ist danach nicht mehr möglich.'))) { return }
    [void](Get-OutDir)
    foreach ($d in $old) { Remove-Item -LiteralPath $d.FullName -Recurse -Force -ErrorAction SilentlyContinue }
    if (-not $script:DryRun) { Write-Log ($old.Count.ToString() + ' alte Sicherungsordner gelöscht (' + [math]::Round($mb, 1) + ' MB).') Ok }
}

function Show-UndoMenu {
    $dirs = Get-BackupDirs
    if ($dirs.Count -eq 0) { Write-Log 'Keine Sicherungsordner vorhanden.'; return }
    Write-Host ''
    Write-Host ('  Sicherungen in ' + (Join-Path $script:Root 'Sicherungen') + ' (neueste zuerst):') -ForegroundColor Cyan
    $show = @($dirs | Select-Object -First 20)
    for ($i = 0; $i -lt $show.Count; $i++) {
        $d = $show[$i]
        $dt = $d.Name; try { $dt = [datetime]::ParseExact($d.Name, 'yyyyMMdd_HHmmss', $null).ToString('dd.MM.yyyy HH:mm') } catch { }
        $u = (Get-UndoLines $d.FullName).Count
        $cur = $(if ($script:OutDir -and $d.FullName -eq $script:OutDir) { '   <- diese Sitzung' } else { '' })
        Write-Host ('  {0,3}  {1}  {2,4} Rücknahme-Befehle  {3,7} MB{4}' -f ($i + 1), $dt, $u, (Get-DirMB $d.FullName), $cur) -ForegroundColor $(if ($u) { 'Gray' } else { 'DarkGray' })
    }
    if ($dirs.Count -gt $show.Count) { Write-Host ('       ... ' + ($dirs.Count - $show.Count) + ' ältere') -ForegroundColor DarkGray }
    $a = ([string](Read-Host '  [Nummer] Rücknahme ansehen/ausführen   [A] alte Sicherungen aufräumen   [O] Ordner öffnen   [Z] zurück')).Trim().ToUpper()
    if ($a -eq 'A') { Remove-OldBackups; return }
    if ($a -eq 'O') { Open-Url (Join-Path $script:Root 'Sicherungen'); return }
    $n = 0
    if ([int]::TryParse($a, [ref]$n) -and $n -ge 1 -and $n -le $show.Count) { Invoke-UndoRun $show[$n - 1] }
}

# ---------------------------------------------------------------------- 9.3 Hauptmenü ---
function Show-WingetMenu {
    if (-not $script:Sys.HasWinget) { Write-Log 'winget nicht gefunden - im Microsoft Store den "App-Installer" aktualisieren.' Err; return }
    $a = (Read-Host '  [U] alle Updates  [V] Programme: winget ja/nein  [S] Schwachstellen-Scan  [T] tauschbare Programme (normal installiert -> winget)  [W] Auto-Update einrichten  [L] Auto-Update löschen  [Z] zurück').Trim().ToUpper()
    Write-Trace ('Menü 6: ' + $a)
    switch ($a) {
        'U' { Invoke-Tweaks @('winget') }
        'S' { Invoke-Tweaks @('vulnscan') }
        'T' { Invoke-Tweaks @('wingetswap') }
        'V' { Invoke-Tweaks @('wingetlist') }
        'W' { Invoke-Tweaks @('wingettask') }
        'L' { & schtasks.exe /delete /tn 'Winget Auto-Update' /f }
    }
}

function Show-Menu {
    while ($true) {
        Clear-Host
        Write-Host '=========================================================='
        Write-Host ('  PC-OPTIMIERUNG ' + $script:Version + '  -  ENTMÜLLEN / DATENSCHUTZ / PERFORMANCE')
        Write-Host '=========================================================='
        Write-Host ('  ' + $script:Sys.Model + '  |  ' + $script:Sys.Cpu) -ForegroundColor DarkGray
        Write-Host ('  ' + $script:Sys.OsText + '  |  ' + $(if ($script:Sys.IsLaptop) { 'Laptop' } else { 'Desktop' }) + '  |  Benutzer: ' + $script:User.Name) -ForegroundColor DarkGray
        $sg = Get-SignState
        Write-Host ('  Signatur: ' + $sg.Text + $(if ($sg.Status -ne 'Valid') { '   ->  Z' } else { '' })) -ForegroundColor $(if ($sg.Status -eq 'Valid') { 'DarkGreen' } else { 'Yellow' })
        if ($script:DryRun) { Write-Host '  PROBELAUF AKTIV - es wird nichts verändert (P = ausschalten)' -ForegroundColor Magenta }
        Write-Host ('  Auswahl : ' + $(if ($script:UseSaved) { 'gespeicherte Antworten vom ' + $script:AnswersDate + ' werden verwendet' } elseif ($script:Answers.Count -gt 0) { 'wird neu abgefragt (gespeichert: ' + $script:AnswersDate + ')' } else { 'wird abgefragt und gespeichert' }) + '   ->  M') -ForegroundColor DarkGray
        Write-Host ''
        $pc = Get-PendingCount
        if ($pc -gt 0) { Write-Host ('  Gemerkt : ' + $(if ($script:Pending.Count) { $script:Pending.Count.ToString() + ' zum Wiederholen  ' } else { '' }) + $(if ($script:PendingManual.Count) { $script:PendingManual.Count.ToString() + ' Handarbeit  ' } else { '' }) + $(if ($script:PendingReboot) { 'Neustart ausstehend' } else { '' }) + '   ->  O, dann W') -ForegroundColor Yellow }
        if ($script:Todo.Count -gt 0) { Write-Host ('  Offen   : ' + (@($script:Todo | Group-Object Art | ForEach-Object { $_.Name + ' ' + $_.Count }) -join ', ') + '   ->  O') -ForegroundColor Yellow }
        Write-Host ''
        Write-Host '  ANALYSE (ändert nichts)' -ForegroundColor Cyan
        Write-Host '  S  Systemanalyse        [Hardware, Ereignisse, SSD, Secure Boot, Auffälligkeiten]'
        Write-Host '  D  Treiber + Firmware   [installierte Treiber, Windows Update, NVIDIA, Links]'
        Write-Host ''
        Write-Host '  OPTIMIEREN' -ForegroundColor Cyan
        Write-Host '  1  Wiederherstellungspunkt + Registry-Backup erstellen'
        Write-Host '  2  Aufräumen   : Temp, Update-Cache, Dumps, WinSxS, verwaiste Registry-Einträge ...'
        Write-Host '  3  Telemetrie  : Datenschutz, Werbung, Copilot/Recall'
        Write-Host '  4  Dienste     : unnütze Dienste deaktivieren'
        Write-Host '  5  Performance : Energieplan, CPU, Effekte, Dateisystem, Browser'
        Write-Host '  6  Winget      : Programme updaten, winget ja/nein, Schwachstellen-Scan, Tausch, Auto-Update'
        Write-Host '  7  Vorinstallierte Apps entfernen  [optional]'
        Write-Host '  9  Komfort     : Explorer, Taskleiste, God Mode, Kontextmenü'
        Write-Host '  G  Spiele      : Spielmodus, Game DVR, HAGS, Speicher-Integrität'
        Write-Host '  N  Netzwerk    : LAN/WLAN, DNS mit DoH, TCP, Latenz'
        Write-Host '  T  Autostart   : tote Einträge finden und entfernen (Run, Ordner, Aufgaben, DLLs)'
        Write-Host '  A  ALLES       : 1 bis 5, G und winget-Updates  [ohne 7, 8, 9, N, Scan/Tausch]'
        Write-Host '  8  Systemreparatur  [DISM + SFC - läuft in jedem Lauf immer zuletzt]'
        Write-Host ''
        Write-Host '  HARDWARE / SPEZIAL' -ForegroundColor Cyan
        Write-Host '  V  NVIDIA      : Treiberprofil, Energie, DLSS-Override (Profile Inspector)'
        Write-Host '  R  Remote Desktop : 60 FPS, Grafikkarte, AVC 444, UDP, Umleitungen, .rdp-Datei, Prüfung'
        Write-Host '  H  Komponenten : PCIe-Lanes, MSI/IRQ, Resizable BAR, RAM-Takt'
        Write-Host ''
        Write-Host '  WERKZEUGE' -ForegroundColor Cyan
        Write-Host ('  O  Offene Punkte / nicht umgesetzt: Übersicht + TXT-Export' + $(if ($script:Todo.Count) { '  (' + $script:Todo.Count + ')' } else { '' }))
        Write-Host '  U  Rückgängig: frühere Läufe zurücknehmen, alte Sicherungen aufräumen'
        Write-Host ('  P  Probelauf (Dry Run) ' + $(if ($script:DryRun) { 'AUSSCHALTEN' } else { 'einschalten - zeigt Änderungen, ohne sie auszuführen' }))
        Write-Host '  Y  Vergleichslauf: ALLE Maßnahmen inkl. winget, S und T, alles mit Ja - Probelauf oder echt, mit Zusammenfassung'
        Write-Host '  M  Gespeicherte Auswahl anzeigen / umschalten / löschen'
        Write-Host '  I  Sicherheits- und Datenschutzhinweis, Ordnerrechte prüfen/schützen'
        Write-Host '  Z  Skript signieren (legt bei Bedarf ein Zertifikat an) / Angaben für Trellix ePO'
        Write-Host '  X  Trellix-Protokolle nach Meldungen zu diesem Skript durchsuchen'
        Write-Host ''
        Write-Host '  0  Beenden  [schreibt die Offenen Punkte als TXT]'
        Write-Host ''
        $sel = (Read-Host 'Auswahl').Trim().ToUpper()
        Write-Trace ('Hauptmenü: ' + $sel)
        # Bereich, unter dem Warnungen außerhalb einzelner Maßnahmen in den Offenen Punkten erscheinen
        $script:TodoCtx = switch ($sel) { 'S' { 'Systemanalyse' } 'D' { 'Treiber und Firmware' } 'Z' { 'Signatur' } 'X' { 'Trellix-Protokolle' } 'I' { 'Sicherheit / Ordnerrechte' } 'U' { 'Rückgängig / Sicherungen' } '6' { 'winget' } default { 'Menü ' + $sel } }
        switch ($sel) {
            '0' { return }
            'S' { Invoke-Analysis }
            'D' { Invoke-DriverSearch }
            '1' { Invoke-Tweaks @('restore') }
            '2' { Invoke-Tweaks (Select-Section $CatClean) }
            '3' { Invoke-Tweaks (Select-Section $CatPrivacy) }
            '4' { Invoke-Tweaks (Select-Section $CatSvc) }
            '5' { Invoke-Tweaks (Select-Section $CatPerf) }
            '6' { Show-WingetMenu }
            '7' { Invoke-Tweaks (Select-Section $CatApps) }
            '8' { Invoke-Tweaks @('repair') }
            '9' { Invoke-Tweaks (Select-Section $CatComfort -All -Ask 'k_restart') }
            'G' { Invoke-Tweaks (Select-Section $CatGame) }
            'N' { Invoke-Tweaks (Select-Section $CatNet) }
            'T' { Invoke-Tweaks @('c_dead') }
            'V' { Invoke-Tweaks (Select-Section $CatNv) }
            'R' { Invoke-Tweaks (Select-Section $CatRdp) }
            'H' { Invoke-Tweaks (Select-Section $CatHw) }
            'Z' { Invoke-SignScript }
            'X' { Invoke-AvLogSearch }
            'M' { Show-AnswerMenu }
            'P' { if ($script:DryRun) { Disable-DryRun } else { Enable-DryRun } }
            'Y' { Invoke-CompareRun }
            'O' { Show-OpenItemsMenu }
            'U' { Show-UndoMenu }
            'I' {
                Show-SecurityNotice
                $script:FolderState = $null
                Write-Host ''
                if (Test-FolderProtected) { Write-Log ('Skriptordner: nur Administratoren/SYSTEM dürfen ändern - ' + $script:Root) Ok }
                else {
                    Write-Log ('Skriptordner auch änderbar durch: ' + ($script:FolderState.Risk -join ', ')) Warn
                    if (Confirm-Ask '    Ordner jetzt schützen (Besitzer Administratoren, Vollzugriff Administratoren/SYSTEM, Benutzer nur Lesen)?') { [void](Get-OutDir); Protect-ScriptFolder }
                }
            }
            'A' {
                $ids = @('restore')
                foreach ($c in $CatClean, $CatPrivacy, $CatSvc, $CatPerf, $CatGame) {
                    Write-Host ''
                    Write-Host ('--- ' + $c + ' ---') -ForegroundColor Cyan
                    $ids += @(Select-Section $c)
                }
                if ($script:Sys.HasWinget) { $ids += 'winget' }
                Invoke-Tweaks $ids
            }
            default { continue }
        }
        Write-Host ''
        [void](Read-Host 'Weiter mit Eingabe')
    }
}


# ======================================================================================
#  9.4  STAPEL-/GUI-SCHNITTSTELLE (PC-Optimierung.exe)
#  Ohne -ListJson/-Run/-Undo/-Analysis bleibt alles beim Textmenü. JSON wird als UTF-8 geschrieben.
# ======================================================================================
$script:Unattended = $false
$script:Batch = [bool]($ListJson -or $Run -or $Undo -or $Analysis)
$script:BatchExit = 0

function Write-BatchJson {
    param([string]$Path, $Data)
    if (-not $Path) { return }
    $json = $Data | ConvertTo-Json -Depth 6
    [IO.File]::WriteAllText($Path, $json, (New-Object System.Text.UTF8Encoding($false)))
}

function Get-BatchTodo {
    return @($script:Todo | ForEach-Object { [ordered]@{ Art = $_.Art; Bereich = $_.Bereich; Text = $_.Text; Id = $_.Id } })
}

function Export-TweakList {
    param([string]$Path)
    Import-Answers
    $list = foreach ($t in $script:Tweaks) {
        $reason = $null
        if ($t.SkipIf) { try { $reason = [string](& $t.SkipIf) } catch { $reason = $null } }
        $sv = $null
        if ($script:Answers.ContainsKey($t.Id)) { $sv = [ordered]@{ Ja = [bool]$script:Answers[$t.Id].Ja; Wahl = [string]$script:Answers[$t.Id].Wahl } }
        [ordered]@{ Id = $t.Id; Cat = $t.Cat; Title = $t.Title; Hint = $t.Hint; On = [bool]$t.On; Choices = @($t.Choices | Where-Object { $_ }); Skip = $reason; Saved = $sv }
    }
    $sys = [ordered]@{
        Computer = $env:COMPUTERNAME; User = [string]$script:User.Name; Model = [string]$script:Sys.Model; Cpu = [string]$script:Sys.Cpu
        Os = [string]$script:Sys.OsText; Build = [int]$script:Sys.Build; Laptop = [bool]$script:Sys.IsLaptop; Domain = [bool]$script:Sys.IsDomain
        Winget = [bool]$script:Sys.HasWinget; SysMedia = [string]$script:Sys.SysMedia
    }
    Write-BatchJson $Path ([ordered]@{ Version = $script:Version; Root = $script:Root; Sys = $sys; Tweaks = @($list) })
}

function Invoke-BatchMode {
    $script:SigWarned = $true          # Signaturhinweis/Rückfrage gibt es nur im Textmenü
    $script:TodoCtx = 'Stapelbetrieb'
    if ($ListJson) { Export-TweakList $ListJson; $script:BatchExit = 0; return }
    if ($script:StartUnattended) {
        $script:Unattended = $true
        # direkte Read-Host-Aufrufe in einzelnen Schritten (z. B. Zielrechner der .rdp-Datei) mit leerer Eingabe beantworten
        Set-Item -Path 'function:global:Read-Host' -Value { param([object]$Prompt, [switch]$AsSecureString) Write-Host ([string]$Prompt + ':    (unbeaufsichtigt - leer)') -ForegroundColor DarkGray; return '' }
    }
    if ($script:StartDryRun) { Enable-DryRun }
    Import-OpenState
    $res = [ordered]@{ Version = $script:Version; Mode = ''; DryRun = [bool]$script:DryRun; OutDir = ''; NeedReboot = $false; Changes = 0; Summary = @(); Todo = @(); Files = @() }
    $exit = 0
    try {
        if ($Undo) {
            $res.Mode = 'undo'
            $d = Get-BackupDirs | Where-Object { $_.Name -eq $Undo } | Select-Object -First 1
            if (-not $d) { Write-Log ('Sicherungsordner nicht gefunden: ' + $Undo) Err; $exit = 2 }
            else {
                $script:AutoYes = $true     # Rückfrage hat die GUI bereits gestellt
                try { Invoke-UndoRun $d } finally { $script:AutoYes = $false }
                $res.NeedReboot = $true
            }
        }
        elseif ($Analysis) {
            $res.Mode = 'analysis'
            $script:TodoCtx = 'Systemanalyse'
            [void](Get-OutDir)
            Invoke-Analysis
        }
        else {
            $res.Mode = 'run'
            $ids = @($Run -split '[,; ]+' | Where-Object { $_ })
            $known = @($script:Tweaks | ForEach-Object { $_.Id })
            foreach ($u in @($ids | Where-Object { $known -notcontains $_ })) { Write-Log ('Unbekannte Maßnahme ignoriert: ' + $u) Warn }
            # Optionen: zuerst die erste Wahl, dann -ChoiceMap (1-basiert)
            $cm = @{}
            foreach ($p in @(([string]$ChoiceMap) -split ';' | Where-Object { $_ -match '^\s*([^=]+)=(\d+)\s*$' })) { if ($p -match '^\s*([^=]+)=(\d+)\s*$') { $cm[$matches[1].Trim()] = [int]$matches[2] } }
            foreach ($t in $script:Tweaks) {
                if (-not $t.Choices) { continue }
                $i = 1; if ($cm.ContainsKey($t.Id)) { $i = $cm[$t.Id] }
                if ($i -lt 1 -or $i -gt $t.Choices.Count) { $i = 1 }
                $t.Choice = $t.Choices[$i - 1]
            }
            # Auswahl wie im Textmenü merken: optionale Maßnahmen ja/nein (Standardmaßnahmen laufen ohnehin)
            if (-not $NoSaveAnswers -and -not $script:DryRun) {
                Import-Answers
                $scope = @(([string]$SaveCats) -split '\|' | Where-Object { $_ })
                foreach ($t in @($script:Tweaks | Where-Object { -not $_.On -and ($scope.Count -eq 0 -or $scope -contains $_.Cat) })) { Save-Answer $t.Id ($ids -contains $t.Id) $(if ($t.Choices) { [string]$t.Choice } else { '' }) }
            }
            $script:CollectSummary = $true; $script:Summary.Clear()
            Invoke-Tweaks $ids
            $script:CollectSummary = $false
            $res.Summary = @($script:Summary | ForEach-Object { [ordered]@{ Id = $_.Id; Cat = $_.Cat; Title = $_.Title; Saved = $_.Saved; Status = $_.Status; Reason = $_.Reason; Changes = [int]$_.Changes; Actions = @($_.Actions | Select-Object -First 200) } })
            $res.Changes = [int](@($script:Summary | Measure-Object Changes -Sum).Sum)
            if (@($script:Summary | Where-Object { $_.Status -eq 'Fehler' }).Count) { $exit = 1 }
        }
    }
    catch { Write-Log ('Stapelbetrieb abgebrochen: ' + $_.Exception.Message) Err; $exit = 3 }
    finally {
        if ($script:StartUnattended) { Microsoft.PowerShell.Management\Remove-Item -Path 'function:\Read-Host' -Force -ErrorAction SilentlyContinue }
    }
    if ($script:OutDir -and $res.Mode -ne 'undo') { try { [void](Show-OpenItems -Quiet) } catch { } }
    $res.OutDir = [string]$script:OutDir
    $res.NeedReboot = [bool]($res.NeedReboot -or $script:NeedReboot -or (-not $script:DryRun -and $script:ChangeCount -gt 0))
    $res.Todo = @(Get-BatchTodo)
    if ($script:OutDir) { $res.Files = @(Get-ChildItem -LiteralPath $script:OutDir -File -ErrorAction SilentlyContinue | ForEach-Object { $_.Name }) }
    Write-BatchJson $ResultJson $res
    if ($script:DryRun) { Disable-DryRun }
    $script:BatchExit = $exit
}

# ======================================================================================
#  10  START
# ======================================================================================
Initialize-User
Initialize-Sys
# Ausgaben der Schritte (DISM, SFC, winget) laufen direkt in die Konsole - Exitcode daher über $script:BatchExit
if ($script:Batch) { $script:BatchExit = 0; Invoke-BatchMode; exit $script:BatchExit }
$script:TodoCtx = 'Start (Signatur, Ordnerrechte)'
Invoke-StartSecurityNotice
Invoke-StartFolderCheck
Invoke-StartSignCheck
Invoke-StartSavedCheck
if ($script:StartDryRun) { Enable-DryRun }
Import-OpenState
$script:TodoCtx = 'Offen vom letzten Mal'
Invoke-PendingCheck
Show-Menu
Write-Host ''
# Abschlussbericht: was offen ist bzw. nicht umgesetzt wurde (nur, wenn in der Sitzung etwas gelaufen oder aufgefallen ist)
if ($script:Todo.Count -gt 0 -or $script:DoneIds.Count -gt 0 -or $script:Declined.Count -gt 0) { [void](Show-OpenItems -Quiet) }
if ($script:OutDir) { Write-Host ('Sicherungen/Log liegen in: ' + $script:OutDir) }
