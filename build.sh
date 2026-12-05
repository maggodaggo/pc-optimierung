#!/usr/bin/env bash
# Baut PC-Optimierung unter Linux (Mono + MinGW-w64 windres) zu einer einzelnen Windows-EXE.
# Benötigt: mono-complete (mcs), binutils- und gcc-mingw-w64-x86-64 (windres + Präprozessor), python3
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p out

# 1. Maßnahmentabelle aus dem Skript lesen (prüft: Systemreparatur ist die letzte Maßnahme)
python3 tools/extract_tweaks.py
# 2. Übersetzungen erzeugen (bricht ab, wenn ein Text keine englische Übersetzung hat)
python3 tools/translations_en.py
# 3. Windows-Ressourcen (Manifest mit Adminrechten, Icon, Versionsinfo)
x86_64-w64-mingw32-windres res/app.rc -O res -o out/app.res
# 4. Programm (C# / WinForms, .NET Framework 4.8, x64) mit eingebettetem Skript
mcs -target:winexe -platform:x64 -optimize+ -langversion:7 -nowarn:1591 \
  -sdk:4.5 -lib:/usr/lib/mono/4.8-api \
  -r:System.dll -r:System.Core.dll -r:System.Drawing.dll -r:System.Windows.Forms.dll -r:System.Web.Extensions.dll \
  -win32res:out/app.res \
  -resource:script/PC_Optimierung_Konsole.ps1,PC_Optimierung_Konsole.ps1 \
  -resource:res/en.tsv,en.tsv -resource:res/tweaks_meta.json,tweaks_meta.json \
  -out:out/PcOptimierung.exe src/*.cs
ls -la out/PcOptimierung.exe
