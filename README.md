# PC-Optimierung

**English** | [Deutsch](README.de.md)

[![Build](https://github.com/maggodaggo/pc-optimierung/actions/workflows/build.yml/badge.svg)](https://github.com/maggodaggo/pc-optimierung/actions/workflows/build.yml)
[![Release](https://img.shields.io/github/v/release/maggodaggo/pc-optimierung)](https://github.com/maggodaggo/pc-optimierung/releases/latest)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

A **wizard for cleaning up, privacy and performance on Windows 11/10** – a graphical interface for the PowerShell script `PC_Optimierung_Konsole.ps1`. It asks step by step what should be done, shows a **summary before anything changes**, runs the measures with a live log and gives you a **result per measure**. Every run creates a **restore point and an undo file**, which you can apply again from the **Restore** page.

One single EXE, no installation, German and English user interface. The script can also be used on its own with its text menu.

> ⚠️ **Use at your own risk.** The program changes Windows settings with administrator rights, deletes caches and temporary files and – if you select it – removes apps, updates or uninstalls programs and turns off security features. Please read the [disclaimer](DISCLAIMER.md); it must be accepted when the program starts for the first time. Only use it on computers you own or with permission of the responsible IT.

![Measures](docs/screenshots/en-3-measures.png)

## How it works

| Step | What happens |
|---|---|
| **1 Start** | System info (model, CPU, Windows, laptop/desktop, domain, SSD, winget). Options: **dry run**, how questions are answered, treat laptop like desktop, suggest the saved selection. Optional **system analysis** (changes nothing). |
| **2 Areas** | Choose areas – "Recommended" = maintenance, cleanup, privacy, services, performance, games. |
| **3 Measures** | Every single measure with description; defaults are preselected. Measures that do not apply to this device are greyed out **with the reason**. Options (e.g. DNS provider) per measure. |
| **4 Summary** | Everything that will be done, grouped by area, plus warnings (what cannot be undone, security-relevant options, duration). |
| **5 Run** | The script runs in its own console window (questions are answered there – or automatically with the safe default "No"). Live log and progress in the program. |
| **6 Result** | Result per measure (done / skipped / error, number of changes), open items, buttons for backup folder, log and restart. |
| **Restore** | All backups (newest first) with the contents of `Rueckgaengig.cmd`; run the undo, open the log or folder, delete old backups, open Windows System Restore. |

**Order:** the restore point always runs **first**, the system repair (DISM + SFC) always runs **last** – after all other changes.

| Start | Result | Restore |
|---|---|---|
| ![Start](docs/screenshots/en-1-start.png) | ![Result](docs/screenshots/en-6-result.png) | ![Restore](docs/screenshots/en-7-restore.png) |

## What can be undone – and what not

| Undone via `Rueckgaengig.cmd` | **Not** undone (use the Windows restore point or reinstall) |
|---|---|
| Registry values, policies, services, scheduled tasks, power plan, network settings, NVIDIA driver profile | Deleted files and caches, removed apps (`x_apps`), winget updates, swaps and uninstallations |

Before every run a Windows restore point is created (measure `restore`, selected by default). The script turns on System Protection for the system drive if necessary and lifts the 24-hour limit for this one restore point.

## Measures

<details><summary><b>Maintenance</b> (7)</summary>

| ID | Measure | Default |
|---|---|:-:|
| `restore` | Restore point + registry backup | ✓ |
| `winget` | Update programs (winget, one by one with close/retry) | ✓ |
| `wingettask` | Set up winget auto-update 5 minutes after each sign-in |  |
| `wingetswap` | Find conventionally installed programs that can be swapped for a winget package |  |
| `wingetlist` | Installed programs: managed by winget yes/no (with type, scope, date, updates) |  |
| `vulnscan` | Vulnerability scan of installed programs (NVD, CVE.org/CISA, EPSS, KEV) with remediation via winget |  |
| `repair` | System repair (DISM RestoreHealth + SFC) - always runs last |  |

</details>

<details><summary><b>Cleanup</b> (12)</summary>

| ID | Measure | Default |
|---|---|:-:|
| `c_temp` | Temp folders (only files older than 7 days) | ✓ |
| `c_wu` | Windows Update download cache + Delivery Optimization cache | ✓ |
| `c_wer` | Error reports and crash dumps | ✓ |
| `c_cleanmgr` | Windows Disk Cleanup (cleanmgr) | ✓ |
| `c_winsxs` | Clean up the component store (WinSxS) | ✓ |
| `c_dns` | Flush DNS cache | ✓ |
| `c_shader` | Clear shader caches (NVIDIA, AMD, DirectX) |  |
| `c_teams` | Clear Microsoft Teams cache |  |
| `c_browser` | Browser caches (Chrome, Edge, Brave, Firefox - all profiles) |  |
| `c_bin` | Empty Recycle Bin |  |
| `c_reg` | Remove orphaned registry entries (uninstall entries, App Paths, SharedDLLs, installer folders) | ✓ |
| `c_dead` | Find dead startup entries (deleted only after confirmation) | ✓ |

</details>

<details><summary><b>Privacy</b> (5)</summary>

| ID | Measure | Default |
|---|---|:-:|
| `p_telemetry` | Telemetry to minimum, telemetry services and tasks off | ✓ |
| `p_ads` | Advertising ID, tracking, app suggestions and tips off | ✓ |
| `p_activity` | Activity history off | ✓ |
| `p_search` | Web search in Start, Cortana, Copilot, Recall, widgets off | ✓ |
| `p_wer` | Error reporting and peer-to-peer update delivery off | ✓ |

</details>

<details><summary><b>Services</b> (4)</summary>

| ID | Measure | Default |
|---|---|:-:|
| `s_disable` | Disable: Maps, retail demo, Remote Registry, error reporting, Insider, Fax ... | ✓ |
| `s_manual` | Set to manual: Xbox, Mixed Reality, phone, smart card, hotspot, location ... | ✓ |
| `s_sysmain` | Disable SysMain (Superfetch) |  |
| `s_spooler` | Disable Print Spooler |  |

</details>

<details><summary><b>Performance</b> (14)</summary>

| ID | Measure | Default |
|---|---|:-:|
| `f_plan` | "Ultimate Performance" power plan | ✓ |
| `f_cpu` | Processor: full clock, aggressive turbo, core parking off | ✓ |
| `f_devpower` | Device power saving off: USB suspend, PCIe ASPM, disk standby | ✓ |
| `f_throttle` | Power throttling for background programs off | ✓ |
| `f_visual` | Speed up the UI: menu delay, animations, transparency, startup delay | ✓ |
| `f_visualmax` | Visual effects fully set to "Adjust for best performance" |  |
| `f_fs` | File system: last-access timestamps off, ensure TRIM | ✓ |
| `f_browserbg` | Edge/Chrome: startup boost and background mode after closing off | ✓ |
| `f_bgapps` | Block Store apps from running in the background |  |
| `f_mmcss` | Multimedia scheduler: more CPU share for games/audio |  |
| `f_hiber` | Turn off hibernation and Fast Startup |  |
| `f_hpet` | Disable the HPET device in Device Manager |  |
| `f_clearpf` | Clear the page file at shutdown |  |
| `f_trim` | Optimize drives now (TRIM or defragmentation) |  |

</details>

<details><summary><b>Games / graphics</b> (4)</summary>

| ID | Measure | Default |
|---|---|:-:|
| `g_mode` | Game Mode on, background recording (Game DVR) off | ✓ |
| `g_windowed` | Optimizations for windowed games + variable refresh rate | ✓ |
| `g_hags` | Enable hardware-accelerated GPU scheduling (HAGS) |  |
| `g_hvci` | Turn off Memory Integrity (Core Isolation/HVCI)  -  SECURITY FEATURE |  |

</details>

<details><summary><b>Network</b> (9)</summary>

| ID | Measure | Default |
|---|---|:-:|
| `n_tcp` | TCP to proven values: autotuning normal, RSS on, heuristics off | ✓ |
| `n_smb` | Network throttling during multimedia off, SMB without bandwidth limit | ✓ |
| `n_power` | Wi-Fi to maximum performance, EEE/Green Ethernet of the network card off | ✓ |
| `n_sleep` | Never put network adapters to sleep |  |
| `n_dns` | DNS servers with encrypted queries (DoH) |  |
| `n_nagle` | Nagle's algorithm off (TcpAckFrequency/TCPNoDelay) |  |
| `n_exp` | Experimental: RSC off, ECN on |  |
| `n_report` | Create and open the Wi-Fi diagnostic report |  |
| `n_reset` | Fully reset the network stack (Winsock/IP) |  |

</details>

<details><summary><b>Convenience</b> (7)</summary>

| ID | Measure | Default |
|---|---|:-:|
| `k_explorer` | Explorer: show file extensions, open "This PC", hide Gallery |  |
| `k_taskbar` | Taskbar: seconds in the clock, "End task" in the context menu |  |
| `k_menu` | Classic context menu as in Windows 10 |  |
| `k_longpath` | Allow long file paths over 260 characters |  |
| `k_keys` | Turn off Sticky Keys and other keyboard aids (Shift 5x) |  |
| `k_godmode` | Create a God Mode folder (all settings) on the desktop |  |
| `k_restart` | Restart Explorer so the changes become visible |  |

</details>

<details><summary><b>Apps</b> (1)</summary>

| ID | Measure | Default |
|---|---|:-:|
| `x_apps` | Remove preinstalled apps for all users |  |

</details>

<details><summary><b>NVIDIA</b> (5)</summary>

| ID | Measure | Default |
|---|---|:-:|
| `nv_base` | Global driver profile: low latency on, unlimited shader cache, Ansel off | ✓ |
| `nv_power` | Graphics card power management (global) |  |
| `nv_dlss` | DLSS: force the newest installed DLSS version and preset (Super Resolution + Ray Reconstruction) |  |
| `nv_tex` | Texture filtering - quality: high performance |  |
| `nv_gui` | Open NVIDIA Profile Inspector (per-game settings by hand) |  |

</details>

<details><summary><b>Remote Desktop</b> (3)</summary>

| ID | Measure | Default |
|---|---|:-:|
| `r_host` | This PC as RDP host: 60 FPS, graphics card, H.264/AVC 444 with hardware encoding, UDP, redirections |  |
| `r_client` | This PC as RDP client: ensure UDP, optimized .rdp file on the desktop |  |
| `r_check` | Check: RDP settings, redirections and recent sessions (UDP/TCP, AVC 444, hardware encoding) | ✓ |

</details>

<details><summary><b>Components</b> (3)</summary>

| ID | Measure | Default |
|---|---|:-:|
| `hw_check` | Check: PCIe lanes/generation, MSI, shared IRQs, Resizable BAR, RAM clock (changes nothing) | ✓ |
| `hw_msi` | Enable message signaled interrupts (MSI) for the graphics card |  |
| `hw_timer` | Make timer requests global again (GlobalTimerResolutionRequests) |  |

</details>

The script decides at runtime whether a measure applies (e.g. no SysMain change without SSD, no public DNS on domain computers, energy settings on laptops only with "treat laptop like desktop").

## Download and start

1. Download `PcOptimierung.exe` (or the ZIP) from [Releases](https://github.com/maggodaggo/pc-optimierung/releases/latest). Optionally compare the SHA-256 with `SHA256SUMS.txt`:
   `Get-FileHash .\PcOptimierung.exe -Algorithm SHA256`
2. Start it – Windows asks for administrator rights (required).
3. **SmartScreen:** the EXE is not code-signed, so Windows may show "Windows protected your PC". Click **More info → Run anyway** – only if you downloaded it from this repository.
4. Accept the disclaimer, then follow the wizard. **Tip:** do a **dry run** first.

Requirements: Windows 10/11 (x64), Windows PowerShell 5.1 and .NET Framework 4.8 (both included in Windows), administrator rights.

### Where are the files?

| Path | Contents |
|---|---|
| `%ProgramData%\PcOptimierung\PC_Optimierung_Konsole.ps1` | The embedded script (written on every start; folder writable for administrators/SYSTEM only) |
| `%ProgramData%\PcOptimierung\Sicherungen\<yyyyMMdd_HHmmss>\` | One folder per run: `log.txt`, `Rueckgaengig.cmd`, `.reg` backups, reports, open items |
| `%ProgramData%\PcOptimierung\Einstellungen\` | Saved selection and open items per computer |

The log, reports and the questions in the console window come from the script and are in **German**; the GUI, measure titles and descriptions are available in German and English.

## Using the script without the GUI

```powershell
# text menu (as administrator)
powershell -NoProfile -ExecutionPolicy RemoteSigned -File .\PC_Optimierung_Konsole.ps1
# dry run
powershell -NoProfile -ExecutionPolicy RemoteSigned -File .\PC_Optimierung_Konsole.ps1 -DryRun
```

If the file was downloaded, Windows may block it: `Unblock-File .\PC_Optimierung_Konsole.ps1`. The text menu additionally offers driver/firmware search, comparison run, open items, script signing and a folder permission check.

### Command-line interface (used by the GUI)

| Parameter | Meaning |
|---|---|
| `-ListJson <file>` | Write all measures (incl. reason why a measure does not apply) and system info as JSON, then exit |
| `-Run "restore,c_temp,n_dns"` | Run these measures (order = script table, `repair` last) |
| `-ChoiceMap "n_dns=2;nv_power=1"` | Option per measure (1-based) |
| `-Unattended` | Answer questions inside the measures immediately with the safe default (No) |
| `-DryRun` | Change nothing, only log |
| `-ResultJson <file>` | Result (summary per measure, open items, backup folder, restart needed) as JSON |
| `-Analysis` / `-Undo <yyyyMMdd_HHmmss>` | System analysis / undo a run |
| `-LaptopAsDesktop`, `-SaveCats "A|B"`, `-NoSaveAnswers` | Laptop like desktop; save the selection only for these areas / not at all |

## Privacy

No telemetry. Network connections are only made by the respective measures (winget sources, vulnerability databases, download of NVIDIA Profile Inspector, DNS provider of your choice) – see [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md). Logs and reports contain the computer name, user paths and the software list; they stay on your computer.

## Building from source

The EXE is built on Linux with Mono and MinGW (same as the GitHub workflow):

```bash
sudo apt-get install mono-complete binutils-mingw-w64-x86-64 gcc-mingw-w64-x86-64 python3
./build.sh                                   # -> out/PcOptimierung.exe
PCOPT_MOCK=1 PCOPT_SELFTEST=1 mono out/PcOptimierung.exe   # self-test
PCOPT_MOCK=1 mono out/PcOptimierung.exe                    # UI with simulated script (for screenshots)
```

`build.sh` reads the measure table from the script (`tools/extract_tweaks.py`, checks that `repair` is last) and fails if an English translation is missing (`tools/ui_en.py`, `tools/tweaks_en.py`).

## Disclaimer

Provided free of charge under the MIT License, **without any warranty**. Liability is excluded to the extent permitted by law – details in [DISCLAIMER.md](DISCLAIMER.md). Not affiliated with Microsoft, NVIDIA or any other manufacturer mentioned.

## License

[MIT](LICENSE) © 2026 maggodaggo
