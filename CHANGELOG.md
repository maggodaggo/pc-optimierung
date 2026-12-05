# Changelog

## 1.0.0 – GUI 1.0.0 / Skript 3.4.0 (2026-12)

**GUI (new) / GUI (neu)**
- Wizard / Assistent: Start (system info, options, analysis) → Areas → Measures (with options and reasons why a measure does not apply) → Summary → Run (live log, progress) → Result (per measure, open items, restart).
- Restore page / Seite Wiederherstellen: list of backups, contents of `Rueckgaengig.cmd`, run undo, open log/folder, delete, Windows System Restore.
- Questions inside measures: answer in the console window (default) or automatically with the safe default ("No").
- Dry run, "treat laptop like desktop", suggest the saved selection.
- German and English UI including all measure titles and descriptions; disclaimer must be accepted on first start.
- The script is embedded and deployed to `%ProgramData%\PcOptimierung` with an ACL that only lets administrators and SYSTEM write.

**Script 3.4.0 / Skript 3.4.0**
- System repair (DISM /RestoreHealth + SFC /scannow) is now the last measure and therefore always runs last; DISM and SFC are evaluated separately, SFC findings go to `sfc_details.txt`.
- `Rueckgaengig.cmd` is written as UTF-8 (`chcp 65001`) – paths and values with umlauts are restored correctly.
- Undo lines: trailing backslashes and quotes are escaped correctly for `reg.exe`; `REG_MULTI_SZ` is backed up; negative QWORD values are written unsigned.
- Starting with `-DryRun` works again (the parameter was overwritten by a state variable of the same name).
- Restore point: an existing `SystemRestorePointCreationFrequency` value is restored afterwards (was deleted before).
- Offline Files (CscService) is left alone on domain computers; DoH also sets the provider's IPv6 servers.
- Laptops are protected by default again (`-LaptopAsDesktop` to opt in).
- Batch interface for the GUI: `-ListJson`, `-Run`, `-ChoiceMap`, `-ResultJson`, `-Unattended`, `-Analysis`, `-Undo`, `-SaveCats`, `-NoSaveAnswers`.
- Signature block removed (re-created when signing via menu Z); file saved as UTF-8 with BOM for Windows PowerShell 5.1.
