# Third-party software and services / Software und Dienste Dritter

PC-Optimierung does not bundle third-party code. Some optional measures download tools or query online services **only when you select them**. These are subject to their own licenses and terms.

PC-Optimierung enthält keinen Fremdcode. Einige optionale Maßnahmen laden Werkzeuge herunter oder fragen Online-Dienste ab – **nur, wenn du sie auswählst**. Dafür gelten deren eigene Lizenzen und Bedingungen.

| Used by / Verwendet von | Software / Service | Notes / Hinweise |
|---|---|---|
| `nv_*` (NVIDIA) | [NVIDIA Profile Inspector](https://github.com/Orbmu2k/nvidiaProfileInspector) by Orbmu2k (MIT) | Downloaded from the official GitHub release, SHA-256 checked before use. / Download vom offiziellen GitHub-Release, SHA-256 wird vor der Nutzung geprüft. |
| `winget*`, `vulnscan` | [Windows Package Manager (winget)](https://github.com/microsoft/winget-cli) and its sources | Part of Windows ("App Installer"). Packages come from the winget sources. / Teil von Windows („App-Installer“); Pakete stammen aus den winget-Quellen. |
| `vulnscan` | [NVD API (NIST)](https://nvd.nist.gov/developers), [CVE List (CVE Program)](https://github.com/CVEProject/cvelistV5), [CISA KEV](https://www.cisa.gov/known-exploited-vulnerabilities-catalog), [FIRST EPSS](https://www.first.org/epss/) | Program names and versions (NVD) and CVE numbers (FIRST) are sent. / Übertragen werden Programmnamen und Versionen (NVD) bzw. CVE-Nummern (FIRST). |
| `n_dns` | Cloudflare, Quad9 or Google public DNS (DoH) | Your choice; DNS queries then go to that provider. / Nach Wahl; DNS-Anfragen gehen dann an diesen Anbieter. |
| Menu Z (text menu) | DigiCert timestamp server | Only when you sign the script yourself. / Nur beim Signieren des Skripts. |
| Menu D (text menu) | Vendor driver pages (NVIDIA, AMD, Intel, Dell …) | Opened as links / looked up read-only. / Als Links geöffnet bzw. nur lesend abgefragt. |

Trademarks (Windows, NVIDIA, GeForce, DLSS, AMD, Intel, Dell, Cloudflare, Quad9, Google …) belong to their respective owners and are used for descriptive purposes only. / Marken gehören ihren jeweiligen Inhabern und werden nur zur Beschreibung genannt.
