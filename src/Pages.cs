// Seiten des Assistenten: Start, Bereiche, Maßnahmen, Zusammenfassung, Ausführen, Ergebnis, Wiederherstellen, Info.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using System.Windows.Forms;

namespace PcOpt
{
    static class Ui
    {
        public static DataGridView Grid(int width, int height)
        {
            var g = new DataGridView
            {
                Width = width, Height = height, BackgroundColor = Theme.Card, BorderStyle = BorderStyle.None, GridColor = Theme.Line,
                RowHeadersVisible = false, AllowUserToAddRows = false, AllowUserToDeleteRows = false, AllowUserToResizeRows = false, ReadOnly = true,
                SelectionMode = DataGridViewSelectionMode.FullRowSelect, MultiSelect = false, AutoSizeColumnsMode = DataGridViewAutoSizeColumnsMode.Fill,
                EnableHeadersVisualStyles = false, ColumnHeadersHeightSizeMode = DataGridViewColumnHeadersHeightSizeMode.DisableResizing, ColumnHeadersHeight = 30,
                CellBorderStyle = DataGridViewCellBorderStyle.SingleHorizontal, Font = Theme.Base
            };
            g.RowTemplate.Height = 26;
            g.DefaultCellStyle.BackColor = Theme.Card; g.DefaultCellStyle.ForeColor = Theme.Text;
            g.DefaultCellStyle.SelectionBackColor = Theme.Changed; g.DefaultCellStyle.SelectionForeColor = Theme.Text;
            g.AlternatingRowsDefaultCellStyle.BackColor = Theme.CardAlt;
            g.ColumnHeadersDefaultCellStyle.BackColor = Theme.Side; g.ColumnHeadersDefaultCellStyle.ForeColor = Theme.Dim;
            g.ColumnHeadersDefaultCellStyle.Font = Theme.Bold; g.ColumnHeadersDefaultCellStyle.SelectionBackColor = Theme.Side;
            return g;
        }

        public static TextBox Box(int width, int height, bool mono = true)
        {
            return new TextBox
            {
                Multiline = true, ReadOnly = true, ScrollBars = ScrollBars.Both, WordWrap = false, Width = width, Height = height,
                BackColor = Theme.Side, ForeColor = Theme.Text, BorderStyle = BorderStyle.None, Font = mono ? Theme.Mono : Theme.Base
            };
        }

        public static void Open(string path)
        {
            try { if (Mock.Enabled) { MainForm.Instance.Status("open: " + path); return; } Process.Start(new ProcessStartInfo(path) { UseShellExecute = true }); }
            catch (Exception ex) { MainForm.Instance.Error(path + "\n\n" + ex.Message); }
        }

        public static void ShowText(string title, string text)
        {
            using (var f = new Form { Text = title, BackColor = Theme.Bg, ClientSize = new Size(900, 640), StartPosition = FormStartPosition.CenterParent, Font = Theme.Base, ShowInTaskbar = false })
            {
                f.AutoScaleDimensions = new SizeF(96F, 96F); f.AutoScaleMode = AutoScaleMode.Dpi;
                var b = Box(10, 10); b.Dock = DockStyle.Fill; b.Text = text;
                var ok = Theme.Btn("OK", true, 120); ok.Dock = DockStyle.Bottom; ok.Click += (s, e) => f.Close();
                f.Controls.Add(b); f.Controls.Add(ok);
                f.ShowDialog(MainForm.Instance);
            }
        }

        public static string ReadText(string path)
        {
            try { using (var fs = new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.ReadWrite)) using (var r = new StreamReader(fs, Encoding.UTF8, true)) return r.ReadToEnd(); }
            catch (Exception ex) { return ex.Message; }
        }

        public static string StatusText(string s)
        {
            if (s == "ausgeführt") return L.T("ausgeführt");
            if (s != null && s.StartsWith("übersprungen")) return L.T("übersprungen");
            if (s == "Fehler") return L.T("Fehler");
            return s;
        }
    }

    // ============================================================================ 1 Start
    public class StartPage : WizPage
    {
        public StartPage() { NextText = L.T("Weiter") + "  ▶"; ShowBack = false; }

        public override void OnShown()
        {
            Clear();
            Head(L.T("Willkommen"), L.T("Der Assistent führt in sechs Schritten durch die Optimierung: Bereiche wählen, Maßnahmen prüfen, Zusammenfassung ansehen, ausführen, Ergebnis. Vor jeder Änderung wird ein Wiederherstellungspunkt angelegt und jede Einstellung in einer Rücknahmedatei gesichert (Seite Wiederherstellen)."));
            var l = State.List;
            if (l == null)
            {
                var c = Theme.Section(Stack, State.ListError == null ? L.T("Lese Maßnahmen und Systemdaten …") : L.T("Maßnahmen konnten nicht geladen werden"), W);
                if (State.ListError != null)
                {
                    c.Controls.Add(Theme.Para(State.ListError, W - 40, Theme.Warn, Theme.Base));
                    c.Controls.Add(Theme.Para(L.T("Mögliche Ursachen: PowerShell durch eine Richtlinie gesperrt (ExecutionPolicy AllSigned), Virenscanner blockiert das Skript, oder Windows PowerShell 5.1 fehlt."), W - 40));
                    var retry = Theme.Btn(L.T("Erneut versuchen"), true);
                    retry.Click += (s, e) => Main.LoadList();
                    c.Controls.Add(Theme.Row(retry));
                }
                NextEnabled = false; Main.UpdateNav(); Done(); return;
            }
            NextEnabled = true;

            var sys = Theme.Section(Stack, L.T("Dieses System"), W);
            var y = l.Sys;
            AddKV(sys, L.T("Rechner"), y.Computer + (y.Domain ? L.T("  (Domänenmitglied)") : ""));
            AddKV(sys, L.T("Modell"), y.Model);
            AddKV(sys, L.T("Prozessor"), y.Cpu);
            AddKV(sys, L.T("Windows"), y.Os);
            AddKV(sys, L.T("Benutzer"), y.User);
            AddKV(sys, L.T("Gerät"), (y.Laptop ? L.T("Laptop") : L.T("Desktop")) + "   ·   " + L.T("Systemlaufwerk") + ": " + y.SysMedia + "   ·   winget: " + (y.Winget ? L.T("vorhanden") : L.T("nicht gefunden")));
            if (y.Domain) sys.Controls.Add(Theme.Para(L.T("Hinweis: Auf Firmenrechnern können Gruppenrichtlinien Einstellungen wieder überschreiben. Setze das Programm dort nur mit Erlaubnis der IT ein."), W - 40, Theme.Warn));

            var opt = Theme.Section(Stack, L.T("Optionen"), W);
            var dry = Theme.Check(L.T("Probelauf – nichts verändern, nur anzeigen, was passieren würde"));
            dry.Checked = State.DryRun; dry.CheckedChanged += (s, e) => State.DryRun = dry.Checked;
            opt.Controls.Add(dry);
            opt.Controls.Add(Theme.Para(L.T("Rückfragen innerhalb der Maßnahmen (z. B. „Programm schließen?“, „Einträge löschen?“):"), W - 40, Theme.Text));
            var r1 = new RadioButton { Text = L.T("im Konsolenfenster selbst beantworten (empfohlen; ohne Eingabe gilt nach 30 s „Nein“)"), AutoSize = true, ForeColor = Theme.Text, Checked = !State.Unattended, Margin = new Padding(12, 4, 0, 0) };
            var r2 = new RadioButton { Text = L.T("automatisch mit der sicheren Vorgabe beantworten („Nein“) – läuft ohne Eingriff durch"), AutoSize = true, ForeColor = Theme.Text, Checked = State.Unattended, Margin = new Padding(12, 2, 0, 0) };
            r2.CheckedChanged += (s, e) => State.Unattended = r2.Checked;
            opt.Controls.Add(r1); opt.Controls.Add(r2);
            if (y.Laptop)
            {
                var lap = Theme.Check(L.T("Laptop wie Desktop behandeln (volle Leistung, kürzere Akkulaufzeit, mehr Wärme)"));
                lap.Checked = State.LaptopAsDesktop; lap.CheckedChanged += (s, e) => State.LaptopAsDesktop = lap.Checked;
                opt.Controls.Add(lap);
            }
            if (l.Tweaks.Any(t => t.HasSaved))
            {
                var us = Theme.Check(L.T("Gespeicherte Auswahl vom letzten Lauf vorschlagen") + " (" + l.Tweaks.Count(t => t.HasSaved) + ")");
                us.Checked = State.UseSaved;
                us.CheckedChanged += (s, e) => { State.UseSaved = us.Checked; foreach (var t in l.Tweaks) State.ApplyDefaults(t); };
                opt.Controls.Add(us);
            }

            var an = Theme.Section(Stack, L.T("Analyse (ändert nichts)"), W, L.T("Hardware, Ereignisprotokolle, SSD-Zustand, Secure Boot, Treiber und Auffälligkeiten – als Bericht im Sicherungsordner. Dauert etwa eine Minute."));
            var ab = Theme.Btn(L.T("Systemanalyse ausführen"));
            ab.Click += async (s, e) =>
            {
                ab.Enabled = false; Main.Status(L.T("Systemanalyse läuft …"));
                var job = Script.Start(new RunOptions { Analysis = true });
                while (!job.HasExited) await Task.Delay(500);
                await Task.Delay(300);
                var res = Script.ReadResult(job);
                ab.Enabled = true;
                string rep = res.OutDir.Length > 0 ? Path.Combine(res.OutDir, "Systembericht.txt") : "";
                if (rep.Length > 0 && File.Exists(rep)) { Main.Status(L.T("Systemanalyse fertig.")); Ui.ShowText(L.T("Systemanalyse"), Ui.ReadText(rep)); }
                else Main.Error(L.T("Die Systemanalyse hat keinen Bericht geschrieben.") + (res.OutDir.Length > 0 ? "\n\n" + res.OutDir : ""));
            };
            an.Controls.Add(Theme.Row(ab));
            Done();
            Main.UpdateNav();
        }

        void AddKV(Control parent, string k, string v)
        {
            var kl = Theme.L(k, Theme.Small, Theme.Dim, false); kl.Width = 130; kl.Height = 20;
            var vl = Theme.L(v ?? "", Theme.Base); vl.MaximumSize = new Size(W - 190, 0);
            var r = Theme.Row(kl, vl); r.Margin = new Padding(0, 2, 0, 0);
            parent.Controls.Add(r);
        }

        public override void OnNext() { Main.ShowPage(1); }
    }

    // ============================================================================ 2 Bereiche
    public class CategoryPage : WizPage
    {
        public CategoryPage() { NextText = L.T("Weiter") + "  ▶"; }

        static readonly Dictionary<string, string> Desc = new Dictionary<string, string>
        {
            { "Wartung", "Wiederherstellungspunkt (immer zuerst), Programm-Updates über winget, Schwachstellen-Scan, Systemreparatur (immer zuletzt)" },
            { "Aufräumen", "Temporäre Dateien, Update-Cache, Absturzabbilder, Datenträgerbereinigung, WinSxS, verwaiste Registry- und Autostart-Einträge" },
            { "Datenschutz", "Telemetrie, Werbe-ID, Vorschläge, Aktivitätsverlauf, Websuche/Copilot/Recall" },
            { "Dienste", "Unnötige Dienste deaktivieren bzw. auf manuell" },
            { "Leistung", "Energieplan, Prozessor, Geräte-Stromsparen, Effekte, Dateisystem, Browser im Hintergrund" },
            { "Spiele / Grafik", "Spielmodus, Game DVR, Fensteroptimierung, HAGS, Speicher-Integrität (optional)" },
            { "Netzwerk", "TCP-Werte, Drosselung, WLAN-Energie, DNS mit DoH, Netzwerk-Reset" },
            { "Komfort", "Explorer, Taskleiste, klassisches Kontextmenü, lange Pfade, God Mode" },
            { "Apps", "Vorinstallierte Apps entfernen (nicht umkehrbar)" },
            { "NVIDIA", "Treiberprofil, Energieverwaltung, DLSS-Override (NVIDIA Profile Inspector)" },
            { "Remote Desktop", "RDP als Ziel/Client optimieren, Prüfung der Sitzungen" },
            { "Komponenten", "Prüfung PCIe/MSI/IRQ/Resizable BAR/RAM, MSI für die Grafikkarte, Timer" },
        };

        readonly Dictionary<string, CheckBox> _checks = new Dictionary<string, CheckBox>();

        public override void OnShown()
        {
            Clear(); _checks.Clear();
            Head(L.T("Bereiche wählen"), L.T("Welche Bereiche sollen bearbeitet werden? Im nächsten Schritt siehst und änderst du jede einzelne Maßnahme. „Empfohlen“ entspricht „A ALLES“ im Textmenü."));
            var bar = Theme.Row(Btn(L.T("Empfohlen"), () => Set(State.Recommended)), Btn(L.T("Alle"), () => Set(State.List.Categories.ToArray())), Btn(L.T("Keine"), () => Set(new string[0])));
            bar.Margin = new Padding(0, 0, 0, 10);
            Stack.Controls.Add(bar);
            var card = Theme.Section(Stack, L.T("Bereiche"), W);
            foreach (var cat in State.List.Categories)
            {
                var ts = State.List.Tweaks.Where(t => t.Cat == cat).ToList();
                int std = ts.Count(t => t.On && !t.Skipped);
                var chk = Theme.Check(L.T(cat) + "   (" + ts.Count + L.T(" Maßnahmen, ") + std + L.T(" Standard") + ")");
                chk.Font = Theme.Bold;
                chk.Checked = State.Cats.Contains(cat);
                string c2 = cat;
                chk.CheckedChanged += (s, e) => { if (chk.Checked) State.Cats.Add(c2); else State.Cats.Remove(c2); UpdateNext(); };
                chk.Margin = new Padding(0, 10, 0, 0);
                card.Controls.Add(chk);
                string d; if (Desc.TryGetValue(cat, out d)) { var p = Theme.Para(L.T(d), W - 80); p.Margin = new Padding(26, 0, 0, 0); card.Controls.Add(p); }
                _checks[cat] = chk;
            }
            Done();
            UpdateNext();
        }

        Button Btn(string t, Action a) { var b = Theme.Btn(t); b.Click += (s, e) => a(); return b; }

        void Set(string[] cats)
        {
            State.Cats.Clear();
            foreach (var c in cats) if (State.List.Categories.Contains(c)) State.Cats.Add(c);
            foreach (var kv in _checks) kv.Value.Checked = State.Cats.Contains(kv.Key);
            UpdateNext();
        }

        void UpdateNext() { NextEnabled = State.Cats.Count > 0; Main.UpdateNav(); }
        public override void OnNext() { Main.ShowPage(2); }
    }

    // ============================================================================ 3 Maßnahmen
    public class MeasuresPage : WizPage
    {
        public MeasuresPage() { NextText = L.T("Zur Zusammenfassung") + "  ▶"; }
        Label _count;

        public override void OnShown()
        {
            Clear();
            Head(L.T("Maßnahmen prüfen"), L.T("Standardmaßnahmen sind vorausgewählt, optionale nach deiner gespeicherten Auswahl. Ausgegraute Punkte entfallen auf diesem Gerät (Grund steht dabei). Die Reihenfolge legt das Skript fest: Wiederherstellungspunkt zuerst, Systemreparatur zuletzt."));
            _count = Theme.L("", Theme.Bold, Theme.Accent); _count.Margin = new Padding(0, 0, 0, 10);
            Stack.Controls.Add(_count);
            foreach (var cat in State.List.Categories.Where(c => State.Cats.Contains(c)))
            {
                var ts = State.List.Tweaks.Where(t => t.Cat == cat).ToList();
                var card = Theme.Section(Stack, L.T(cat), W);
                var checks = new List<CheckBox>();
                var bar = Theme.Row(
                    SmallBtn(L.T("Standard"), () => { foreach (var t in ts) State.ApplyDefaults(t); Refresh(ts, checks); }),
                    SmallBtn(L.T("Alle"), () => { foreach (var t in ts) t.Selected = !t.Skipped; Refresh(ts, checks); }),
                    SmallBtn(L.T("Keine"), () => { foreach (var t in ts) t.Selected = false; Refresh(ts, checks); }));
                bar.Margin = new Padding(0, 2, 0, 4);
                card.Controls.Add(bar);
                foreach (var t in ts)
                {
                    var tw = t;
                    var chk = Theme.Check(L.T(t.Title) + (t.On ? "   " + L.T("[Standard]") : ""));
                    chk.Checked = t.Selected && !t.Skipped;
                    chk.Enabled = !t.Skipped;
                    chk.Margin = new Padding(0, 10, 0, 0);
                    chk.CheckedChanged += (s, e) => { tw.Selected = chk.Checked; UpdateCount(); };
                    card.Controls.Add(chk); checks.Add(chk);
                    if (!string.IsNullOrEmpty(t.Hint)) { var p = Theme.Para(L.T(t.Hint), W - 80); p.Margin = new Padding(26, 0, 0, 0); card.Controls.Add(p); }
                    if (t.Skipped) { var p = Theme.Para(L.T("Entfällt: ") + t.Skip, W - 80, Theme.Warn); p.Margin = new Padding(26, 2, 0, 0); card.Controls.Add(p); }
                    if (t.Choices.Count > 0)
                    {
                        var cb = Theme.Combo(560);
                        foreach (var c in t.Choices) cb.Items.Add(L.T(c));
                        cb.SelectedIndex = Math.Max(0, Math.Min(t.Choices.Count - 1, t.Choice - 1));
                        cb.SelectedIndexChanged += (s, e) => tw.Choice = cb.SelectedIndex + 1;
                        cb.Enabled = !t.Skipped;
                        cb.Margin = new Padding(26, 4, 0, 0);
                        card.Controls.Add(cb);
                    }
                }
            }
            Done();
            UpdateCount();
        }

        Button SmallBtn(string t, Action a) { var b = Theme.Btn(t); b.Font = Theme.Small; b.Height = 26; b.Click += (s, e) => a(); return b; }

        void Refresh(List<Tweak> ts, List<CheckBox> checks)
        {
            for (int i = 0; i < ts.Count && i < checks.Count; i++) checks[i].Checked = ts[i].Selected && !ts[i].Skipped;
            UpdateCount();
        }

        void UpdateCount()
        {
            int n = State.Chosen.Count();
            _count.Text = n + L.T(" Maßnahmen ausgewählt");
            NextEnabled = n > 0; Main.UpdateNav();
        }

        public override void OnNext() { Main.ShowPage(3); }
    }

    // ============================================================================ 4 Zusammenfassung
    public class SummaryPage : WizPage
    {
        public SummaryPage() { NextText = "▶  " + L.T("Jetzt ausführen"); }

        public override void OnShown()
        {
            Clear();
            var ch = State.Chosen.ToList();
            NextText = "▶  " + (State.DryRun ? L.T("Probelauf starten") : L.T("Jetzt ausführen"));
            Head(L.T("Zusammenfassung"), L.T("Bitte prüfen. Nach dem Start öffnet sich ein Konsolenfenster, in dem das Skript arbeitet; das Protokoll erscheint zusätzlich hier im Programm."));

            var mode = Theme.Section(Stack, L.T("Ablauf"), W);
            mode.Controls.Add(Theme.Para((State.DryRun ? L.T("PROBELAUF: Es wird nichts verändert – alle Änderungen werden nur aufgelistet.") : L.T("ECHTER LAUF: Die ausgewählten Änderungen werden ausgeführt.")), W - 40, State.DryRun ? Theme.Accent : Theme.Warn, Theme.Bold));
            mode.Controls.Add(Theme.Para(State.Unattended ? L.T("Rückfragen: automatisch mit „Nein“ (sichere Vorgabe) – Löschen, Deinstallieren und Freigaben werden dabei übersprungen.") : L.T("Rückfragen: im Konsolenfenster (ohne Eingabe gilt nach 30 s „Nein“)."), W - 40, Theme.Text, Theme.Base));
            if (State.LaptopAsDesktop) mode.Controls.Add(Theme.Para(L.T("Laptop wird wie ein Desktop behandelt."), W - 40, Theme.Text, Theme.Base));
            mode.Controls.Add(Theme.Para(ch.Count + L.T(" Maßnahmen in ") + ch.Select(t => t.Cat).Distinct().Count() + L.T(" Bereichen."), W - 40, Theme.Text, Theme.Base));

            // Hinweise
            var warn = new List<string>();
            if (!ch.Any(t => t.Id == "restore") && !State.DryRun) warn.Add(L.T("Kein Wiederherstellungspunkt ausgewählt (Bereich Wartung). Die Rücknahmedatei wird trotzdem geschrieben."));
            if (ch.Any(t => t.Id == "x_apps")) warn.Add(L.T("Vorinstallierte Apps entfernen lässt sich nicht über die Rücknahme umkehren."));
            if (ch.Any(t => t.Id == "g_hvci")) warn.Add(L.T("Speicher-Integrität (HVCI) wird abgeschaltet – senkt den Schutz vor Kernel-Schadcode."));
            if (ch.Any(t => t.Id == "n_reset")) warn.Add(L.T("Netzwerk-Reset setzt auch statische IP-Adressen zurück."));
            if (ch.Any(t => t.Id.StartsWith("winget") || t.Id == "vulnscan")) warn.Add(L.T("winget-Updates, Tausch und Deinstallationen sind nicht über die Rücknahme umkehrbar."));
            if (ch.Any(t => t.Id.StartsWith("c_"))) warn.Add(L.T("Gelöschte Dateien (Caches, Temp, Protokolle) kommen nicht zurück."));
            if (ch.Any(t => t.Id == "repair")) warn.Add(L.T("Die Systemreparatur (DISM + SFC) läuft als letzter Schritt und dauert 10–30 Minuten."));
            if (warn.Count > 0)
            {
                var w = Theme.Section(Stack, L.T("Bitte beachten"), W);
                foreach (var s in warn) w.Controls.Add(Theme.Para("•  " + s, W - 40, Theme.Warn, Theme.Base));
            }

            foreach (var cat in ch.Select(t => t.Cat).Distinct())
            {
                var c = Theme.Section(Stack, L.T(cat), W);
                foreach (var t in ch.Where(x => x.Cat == cat))
                {
                    string extra = t.Choices.Count > 0 ? "   →  " + L.T(t.Choices[Math.Max(0, Math.Min(t.Choices.Count - 1, t.Choice - 1))]) : "";
                    c.Controls.Add(Theme.Para("✓  " + L.T(t.Title) + extra, W - 40, Theme.Text, Theme.Base));
                }
            }
            Done();
            NextEnabled = ch.Count > 0;
            Main.UpdateNav();
        }

        public override void OnNext()
        {
            var o = State.BuildOptions();
            if (o.Ids.Count == 0) return;
            if (!o.DryRun && !Main.Confirm(L.T("Jetzt ") + o.Ids.Count + L.T(" Maßnahmen ausführen?\n\nVor den Änderungen wird – sofern ausgewählt – ein Wiederherstellungspunkt angelegt. Nicht gespeicherte Arbeit in anderen Programmen vorher sichern."))) return;
            try
            {
                Script.Deploy();
                State.Result = null;
                State.Job = Script.Start(o);
                Main.ShowPage(4);
            }
            catch (Exception ex) { Main.Error(L.T("Start fehlgeschlagen: ") + ex.Message); }
        }
    }

    // ============================================================================ 5 Ausführen
    public class RunPage : WizPage
    {
        public RunPage() { NextText = null; ShowBack = false; }
        TextBox _log;
        Label _state, _step;
        ProgressBar _bar;
        Timer _timer;
        Button _front, _cancel;

        public override void OnShown()
        {
            Clear();
            Head(State.Job != null && State.Job.Options.Undo != null ? L.T("Rücknahme läuft") : L.T("Ausführen"));
            _state = Theme.L(L.T("Das Skript arbeitet im Konsolenfenster. Rückfragen bitte dort beantworten."), Theme.Base, Theme.Dim);
            Stack.Controls.Add(_state);
            _step = Theme.L("", Theme.Bold, Theme.Accent); _step.Margin = new Padding(0, 10, 0, 4);
            Stack.Controls.Add(_step);
            _bar = new ProgressBar { Width = W, Height = 14, Style = ProgressBarStyle.Marquee, MarqueeAnimationSpeed = 30 };
            Stack.Controls.Add(_bar);
            _log = Ui.Box(W, 430); _log.Margin = new Padding(0, 12, 0, 8);
            Stack.Controls.Add(_log);
            _front = Theme.Btn(L.T("Konsolenfenster anzeigen"));
            _front.Click += (s, e) => Front();
            _cancel = Theme.Btn(L.T("Abbrechen …"));
            _cancel.Click += (s, e) => Cancel();
            Stack.Controls.Add(Theme.Row(_front, _cancel));
            Done();
            if (_timer == null) { _timer = new Timer { Interval = 500 }; _timer.Tick += (s, e) => Poll(); }
            _timer.Start();
            Poll();
        }

        public override void OnHidden() { if (!State.Running && _timer != null) _timer.Stop(); }

        [System.Runtime.InteropServices.DllImport("user32.dll")] static extern bool SetForegroundWindow(IntPtr h);
        [System.Runtime.InteropServices.DllImport("user32.dll")] static extern bool ShowWindow(IntPtr h, int cmd);

        void Front()
        {
            try
            {
                var p = State.Job != null ? State.Job.Process : null;
                if (p == null || p.HasExited) return;
                p.Refresh();
                if (p.MainWindowHandle != IntPtr.Zero) { ShowWindow(p.MainWindowHandle, 9); SetForegroundWindow(p.MainWindowHandle); }
            }
            catch { }
        }

        void Cancel()
        {
            if (!State.Running) return;
            if (!Main.Confirm(L.T("Lauf wirklich abbrechen?\n\nEine gerade laufende Maßnahme wird mitten im Schritt beendet. Bereits durchgeführte Änderungen bleiben bestehen und stehen in der Rücknahmedatei.\n\nBesser: im Konsolenfenster Esc drücken (bricht nur den aktuellen Schritt ab)."))) return;
            try
            {
                var p = State.Job.Process;
                if (p != null && !p.HasExited) Process.Start(new ProcessStartInfo("taskkill", "/T /F /PID " + p.Id) { CreateNoWindow = true, UseShellExecute = false });
            }
            catch (Exception ex) { Main.Error(ex.Message); }
        }

        void Poll()
        {
            var j = State.Job;
            if (j == null) return;
            var lines = j.ReadNewLines();
            if (lines.Count > 0)
            {
                var sb = new StringBuilder();
                foreach (var l in lines) sb.Append(l).Append("\r\n");
                _log.AppendText(sb.ToString());
                if (_log.TextLength > 400000) _log.Text = _log.Text.Substring(_log.TextLength - 200000);
            }
            if (j.Steps > 0)
            {
                _bar.Style = ProgressBarStyle.Continuous; _bar.Maximum = j.Steps; _bar.Value = Math.Min(j.Step, j.Steps);
                _step.Text = L.T("Maßnahme ") + j.Step + " / " + j.Steps + ":  " + j.Current;
            }
            if (!j.HasExited) return;
            _timer.Stop();
            foreach (var l in j.ReadNewLines()) _log.AppendText(l + "\r\n");
            State.Result = Script.ReadResult(j);
            _bar.Style = ProgressBarStyle.Continuous; _bar.Value = _bar.Maximum;
            _cancel.Enabled = _front.Enabled = false;
            _state.Text = L.T("Fertig.");
            Main.Status(L.T("Lauf beendet."), State.Result.Missing);
            Main.ShowPage(5);
        }
    }

    // ============================================================================ 6 Ergebnis
    public class ResultPage : WizPage
    {
        public ResultPage() { NextText = L.T("Neuer Lauf"); ShowBack = false; }

        public override void OnShown()
        {
            Clear();
            var r = State.Result;
            if (r == null) { Head(L.T("Ergebnis")); Done(); return; }
            string title = r.Mode == "undo" ? L.T("Rücknahme abgeschlossen") : r.DryRun ? L.T("Ergebnis des Probelaufs") : L.T("Ergebnis");
            Head(title);
            if (r.Missing)
            {
                var c = Theme.Section(Stack, L.T("Kein Ergebnis vom Skript"), W);
                c.Controls.Add(Theme.Para(L.T("Das Skript hat keine Ergebnisdatei geschrieben (abgebrochen, Fenster geschlossen oder durch eine Richtlinie blockiert). Exitcode: ") + r.ExitCode, W - 40, Theme.Warn, Theme.Base));
                if (!string.IsNullOrEmpty(r.OutDir)) AddButtons(c, r);
                Done(); return;
            }
            int ok = r.Summary.Count(x => x.Status == "ausgeführt"), sk = r.Summary.Count(x => x.Status.StartsWith("übersprungen")), er = r.Summary.Count(x => x.Status == "Fehler");
            var head = Theme.Section(Stack, L.T("Überblick"), W);
            if (r.Mode == "run")
                head.Controls.Add(Theme.Para(L.T("ausgeführt: ") + ok + "    " + L.T("übersprungen: ") + sk + "    " + L.T("Fehler: ") + er + "    " +
                    (r.DryRun ? L.T("Änderungen, die ausgeführt worden wären: ") : L.T("Änderungen: ")) + r.Changes, W - 40, er > 0 ? Theme.Warn : Theme.Accent, Theme.Bold));
            if (r.NeedReboot && !r.DryRun) head.Controls.Add(Theme.Para(L.T("Bitte den PC neu starten, damit alle Änderungen wirken."), W - 40, Theme.Warn, Theme.Base));
            if (r.DryRun) head.Controls.Add(Theme.Para(L.T("Probelauf: Es wurde nichts verändert. Die Liste aller Änderungen steht in Probelauf_<PC>.txt im Sicherungsordner."), W - 40, Theme.Text, Theme.Base));
            AddButtons(head, r);

            if (r.Summary.Count > 0)
            {
                var c = Theme.Section(Stack, L.T("Maßnahmen"), W);
                var g = Ui.Grid(W - 32, Math.Min(420, 34 + r.Summary.Count * 26));
                g.Columns.Add("c", L.T("Bereich")); g.Columns.Add("t", L.T("Maßnahme")); g.Columns.Add("s", L.T("Ergebnis")); g.Columns.Add("n", L.T("Änderungen"));
                g.Columns[0].FillWeight = 22; g.Columns[1].FillWeight = 58; g.Columns[2].FillWeight = 14; g.Columns[3].FillWeight = 12;
                foreach (var x in r.Summary)
                {
                    int i = g.Rows.Add(L.T(x.Cat), L.T(x.Title) + (x.Reason.Length > 0 ? "  –  " + x.Reason : ""), Ui.StatusText(x.Status), x.Changes);
                    if (x.Status == "Fehler") g.Rows[i].DefaultCellStyle.ForeColor = Theme.Bad;
                    else if (x.Status.StartsWith("übersprungen")) g.Rows[i].DefaultCellStyle.ForeColor = Theme.Dim;
                }
                c.Controls.Add(g);
            }
            if (r.Todo.Count > 0)
            {
                var c = Theme.Section(Stack, L.T("Offene Punkte") + " (" + r.Todo.Count + ")", W, L.T("Fehler, Warnungen, Handarbeit und Hinweise aus dem Lauf (Texte aus dem Skript, deutsch)."));
                var g = Ui.Grid(W - 32, Math.Min(300, 34 + r.Todo.Count * 26));
                g.Columns.Add("a", L.T("Art")); g.Columns.Add("b", L.T("Bereich")); g.Columns.Add("t", L.T("Text"));
                g.Columns[0].FillWeight = 14; g.Columns[1].FillWeight = 30; g.Columns[2].FillWeight = 56;
                foreach (var t in r.Todo)
                {
                    int i = g.Rows.Add(L.T(t.Art), t.Bereich, t.Text);
                    if (t.Art == "Fehler") g.Rows[i].DefaultCellStyle.ForeColor = Theme.Bad;
                    else if (t.Art == "Warnung" || t.Art == "Manuell" || t.Art == "Neustart") g.Rows[i].DefaultCellStyle.ForeColor = Theme.Warn;
                }
                c.Controls.Add(g);
            }
            Done();
        }

        void AddButtons(Control parent, RunResult r)
        {
            var items = new List<Control>();
            if (!string.IsNullOrEmpty(r.OutDir))
            {
                var b1 = Theme.Btn(L.T("Sicherungsordner öffnen")); b1.Click += (s, e) => Ui.Open(r.OutDir); items.Add(b1);
                var b2 = Theme.Btn(L.T("Protokoll")); b2.Click += (s, e) => Ui.ShowText(L.T("Protokoll"), Ui.ReadText(Path.Combine(r.OutDir, "log.txt"))); items.Add(b2);
                var op = r.Files.FirstOrDefault(f => f.StartsWith("Offene_Punkte_"));
                if (op != null) { var b3 = Theme.Btn(L.T("Offene Punkte (TXT)")); b3.Click += (s, e) => Ui.ShowText(L.T("Offene Punkte"), Ui.ReadText(Path.Combine(r.OutDir, op))); items.Add(b3); }
            }
            if (r.NeedReboot && !r.DryRun)
            {
                var rb = Theme.Btn(L.T("Jetzt neu starten"), true);
                rb.Click += (s, e) =>
                {
                    if (!Main.Confirm(L.T("PC jetzt neu starten? Offene Programme werden geschlossen."))) return;
                    if (!Mock.Enabled) try { Process.Start(new ProcessStartInfo("shutdown.exe", "/r /t 5") { CreateNoWindow = true, UseShellExecute = false }); } catch (Exception ex) { Main.Error(ex.Message); }
                };
                items.Add(rb);
            }
            parent.Controls.Add(Theme.Row(items.ToArray()));
        }

        public override void OnNext()
        {
            State.Job = null; State.Result = null;
            Main.LoadList();   // Auswahl neu einlesen (gespeicherte Antworten, Offenes)
        }
    }

    // ============================================================================ Wiederherstellen
    public class RestorePage : WizPage
    {
        public RestorePage() { NextText = null; ShowBack = false; }
        DataGridView _grid;
        TextBox _view;
        Label _info;
        List<DirectoryInfo> _dirs = new List<DirectoryInfo>();

        public override void OnShown()
        {
            Clear();
            Head(L.T("Wiederherstellen"), L.T("Jeder Lauf legt einen Sicherungsordner mit Rueckgaengig.cmd an. Die Rücknahme setzt Registry, Dienste, geplante Aufgaben, Energieplan, Netzwerk- und NVIDIA-Einstellungen auf den Stand vor dem Lauf zurück. NICHT zurück kommen: gelöschte Dateien/Caches, entfernte Apps, winget-Updates und Deinstallationen – dafür gibt es den Windows-Wiederherstellungspunkt."));
            var c = Theme.Section(Stack, L.T("Sicherungen (neueste zuerst)"), W);
            _grid = Ui.Grid(W - 32, 180);
            _grid.Columns.Add("d", L.T("Datum")); _grid.Columns.Add("u", L.T("Rücknahme-Befehle")); _grid.Columns.Add("m", L.T("Größe (MB)")); _grid.Columns.Add("n", L.T("Ordner"));
            _grid.Columns[0].FillWeight = 26; _grid.Columns[1].FillWeight = 22; _grid.Columns[2].FillWeight = 16; _grid.Columns[3].FillWeight = 36;
            _grid.SelectionChanged += (s, e) => ShowSel();
            c.Controls.Add(_grid);
            var undo = Theme.Btn(L.T("Rücknahme ausführen …"), true); undo.Click += (s, e) => RunUndo();
            var open = Theme.Btn(L.T("Ordner öffnen")); open.Click += (s, e) => { var d = Sel(); Ui.Open(d != null ? d.FullName : Script.BackupDir); };
            var log = Theme.Btn(L.T("Protokoll")); log.Click += (s, e) => { var d = Sel(); if (d != null) Ui.ShowText(L.T("Protokoll"), Ui.ReadText(Path.Combine(d.FullName, "log.txt"))); };
            var del = Theme.Btn(L.T("Löschen …")); del.Click += (s, e) => Delete();
            var rs = Theme.Btn(L.T("Windows-Systemwiederherstellung …")); rs.Click += (s, e) => Ui.Open(Path.Combine(Environment.SystemDirectory, "rstrui.exe"));
            var rf = Theme.Btn(L.T("Aktualisieren")); rf.Click += (s, e) => Fill();
            c.Controls.Add(Theme.Row(undo, open, log, del));
            c.Controls.Add(Theme.Row(rs, rf));
            _info = Theme.L("", Theme.Small, Theme.Dim); _info.Margin = new Padding(0, 8, 0, 4);
            c.Controls.Add(_info);
            var v = Theme.Section(Stack, L.T("Inhalt von Rueckgaengig.cmd"), W);
            _view = Ui.Box(W - 32, 240);
            v.Controls.Add(_view);
            Done();
            Fill();
        }

        void Fill()
        {
            _dirs = Script.Backups();
            _grid.Rows.Clear();
            foreach (var d in _dirs) _grid.Rows.Add(Script.DisplayDate(d.Name), Script.UndoLines(d.FullName).Length, Script.DirMB(d.FullName).ToString("0.0"), d.Name);
            _info.Text = _dirs.Count == 0 ? L.T("Noch keine Sicherungen vorhanden.") : _dirs.Count + L.T(" Sicherungen in ") + Script.BackupDir;
            ShowSel();
        }

        DirectoryInfo Sel()
        {
            if (_grid.SelectedRows.Count == 0) return null;
            int i = _grid.SelectedRows[0].Index;
            return i >= 0 && i < _dirs.Count ? _dirs[i] : null;
        }

        void ShowSel()
        {
            var d = Sel();
            if (d == null) { _view.Text = ""; return; }
            string f = Path.Combine(d.FullName, "Rueckgaengig.cmd");
            _view.Text = File.Exists(f) ? Ui.ReadText(f) : L.T("(keine Rueckgaengig.cmd)");
        }

        void RunUndo()
        {
            var d = Sel();
            if (d == null) return;
            int n = Script.UndoLines(d.FullName).Length;
            if (n == 0) { Main.Info(L.T("Dieser Lauf enthält keine Rücknahme-Befehle (nichts geändert bzw. nur Hinweise).")); return; }
            if (State.Running) { Main.Error(L.T("Es läuft bereits ein Vorgang.")); return; }
            if (!Main.Confirm(L.T("Rücknahme des Laufs vom ") + Script.DisplayDate(d.Name) + " (" + n + L.T(" Befehle) jetzt ausführen?\n\nZurückgesetzt werden Registry, Dienste, Aufgaben, Energieplan, Netzwerk- und NVIDIA-Einstellungen. Gelöschte Dateien, entfernte Apps und winget-Änderungen kommen NICHT zurück.\n\nDanach den PC neu starten."))) return;
            try
            {
                Script.Deploy();
                State.Result = null;
                State.Job = Script.Start(new RunOptions { Undo = d.Name });
                Main.ShowPage(4);
            }
            catch (Exception ex) { Main.Error(L.T("Start fehlgeschlagen: ") + ex.Message); }
        }

        void Delete()
        {
            var d = Sel();
            if (d == null) return;
            if (!Main.Confirm(L.T("Sicherungsordner vom ") + Script.DisplayDate(d.Name) + L.T(" löschen? Die Rücknahme dieses Laufs ist danach nicht mehr möglich."))) return;
            try { d.Delete(true); } catch (Exception ex) { Main.Error(ex.Message); }
            Fill();
        }
    }

    // ============================================================================ Info
    public class InfoPage : WizPage
    {
        public InfoPage() { NextText = null; ShowBack = false; }

        public override void OnShown()
        {
            Clear();
            Head(App.Name + " " + App.Version, L.T("Grafische Oberfläche für das PowerShell-Skript PC_Optimierung_Konsole.ps1. Das Skript ist im Programm enthalten und wird nach %ProgramData%\\PcOptimierung bereitgestellt (nur Administratoren dürfen dort schreiben)."));
            var lang = Theme.Section(Stack, L.T("Sprache"), W, L.T("Oberfläche und Maßnahmenbeschreibungen gibt es auf Deutsch und Englisch. Das Protokoll, die Berichte und die Rückfragen im Konsolenfenster stammen aus dem Skript und sind deutsch."));
            var cb = Theme.Combo(160); cb.Items.AddRange(new object[] { "Deutsch", "English" }); cb.SelectedIndex = L.En ? 1 : 0;
            cb.SelectedIndexChanged += (s, e) =>
            {
                string code = cb.SelectedIndex == 1 ? "en" : "de";
                if (code == L.Code) return;
                if (State.Running) { Main.Error(L.T("Bitte warten, bis der Lauf beendet ist.")); return; }
                App.ChosenLang = code; App.Save();
                Application.Restart(); Environment.Exit(0);
            };
            lang.Controls.Add(cb);

            var t = Theme.Section(Stack, L.T("Werkzeuge"), W);
            var con = Theme.Btn(L.T("Textmenü (Konsolen-Version) starten"));
            con.Click += (s, e) =>
            {
                try { Script.Deploy(); if (!Mock.Enabled) Process.Start(new ProcessStartInfo(Script.PowerShellExe, "-NoLogo -NoProfile -ExecutionPolicy RemoteSigned -File \"" + Script.Path1 + "\"") { UseShellExecute = true, WorkingDirectory = App.DataDir }); }
                catch (Exception ex) { Main.Error(ex.Message); }
            };
            var dir = Theme.Btn(L.T("Datenordner öffnen")); dir.Click += (s, e) => Ui.Open(App.DataDir);
            var dis = Theme.Btn(L.T("Haftungsausschluss")); dis.Click += (s, e) => Disclaimer.Show(Main, false);
            t.Controls.Add(Theme.Row(con, dir, dis));
            t.Controls.Add(Theme.Para(L.T("Das Textmenü bietet zusätzlich: Treiber-/Firmware-Suche, Offene Punkte, Vergleichslauf, Skript signieren, Ordnerrechte prüfen."), W - 40));

            var a = Theme.Section(Stack, L.T("Projekt"), W);
            a.Controls.Add(Theme.Para(L.T("Open Source unter der MIT-Lizenz – Nutzung auf eigene Gefahr, ohne Gewähr."), W - 40, Theme.Text, Theme.Base));
            var link = Theme.L(App.Repo, Theme.Base, Theme.Accent); link.Cursor = Cursors.Hand; link.Click += (s, e) => Ui.Open(App.Repo);
            a.Controls.Add(link);
            a.Controls.Add(Theme.Para(L.T("Daten werden nur bei den jeweiligen Funktionen übertragen (winget-Quellen, Schwachstellen-Datenbanken, Downloads von Werkzeugen). Keine Telemetrie."), W - 40));
            Done();
        }
    }
}
