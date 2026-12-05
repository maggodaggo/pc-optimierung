// Hauptfenster: links die Schritte des Assistenten plus Wiederherstellen/Info, rechts die Seite, unten Zurück/Weiter.
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Linq;
using System.Threading.Tasks;
using System.Windows.Forms;

namespace PcOpt
{
    /// <summary>Gemeinsamer Zustand des Assistenten.</summary>
    public static class State
    {
        public static TweakList List;
        public static string ListError;
        public static bool DryRun = false, Unattended = false, LaptopAsDesktop = false, UseSaved = true;
        public static HashSet<string> Cats = new HashSet<string>();
        public static Job Job;
        public static RunResult Result;
        public static bool Running { get { return Job != null && !Job.HasExited; } }

        /// <summary>Empfohlene Bereiche (entspricht "A  ALLES" im Textmenü).</summary>
        public static readonly string[] Recommended = { "Wartung", "Aufräumen", "Datenschutz", "Dienste", "Leistung", "Spiele / Grafik" };

        public static IEnumerable<Tweak> Chosen
        {
            get { return List == null ? Enumerable.Empty<Tweak>() : List.Tweaks.Where(t => Cats.Contains(t.Cat) && t.Selected && !t.Skipped); }
        }

        /// <summary>Vorauswahl: Standardmaßnahmen an, optionale nach gespeicherter Antwort.</summary>
        public static void ApplyDefaults(Tweak t)
        {
            t.Selected = !t.Skipped && (t.On || (UseSaved && t.HasSaved && t.SavedJa));
            t.Choice = 1;
            if (UseSaved && t.HasSaved && t.SavedJa && t.Choices.Count > 0)
            {
                int i = t.Choices.IndexOf(t.SavedChoice);
                if (i >= 0) t.Choice = i + 1;
            }
        }

        public static RunOptions BuildOptions()
        {
            var ids = Chosen.Select(t => t.Id).ToList();
            var cm = string.Join(";", Chosen.Where(t => t.Choices.Count > 0).Select(t => t.Id + "=" + t.Choice));
            return new RunOptions { Ids = ids, ChoiceMap = cm, DryRun = DryRun, Unattended = Unattended, LaptopAsDesktop = LaptopAsDesktop, SaveCats = string.Join("|", Cats) };
        }
    }

    public class MainForm : Form
    {
        public static MainForm Instance;
        Panel _content, _navBar;
        Label _status;
        Button _back, _next;
        readonly List<Button> _navButtons = new List<Button>();
        readonly List<WizPage> _pages = new List<WizPage>();
        int _cur = -1;
        public const int StepCount = 6;   // Seiten 0..5 = Assistent, danach Wiederherstellen und Info

        public MainForm()
        {
            Instance = this;
            SuspendLayout();
            AutoScaleDimensions = new SizeF(96F, 96F);
            AutoScaleMode = AutoScaleMode.Dpi;
            Text = App.Name + " " + App.Version + "  ·  " + L.T("Skript") + " " + (State.List != null ? State.List.Version : "");
            BackColor = Theme.Bg; ForeColor = Theme.Text; Font = Theme.Base;
            ClientSize = new Size(1180, 800);
            MinimumSize = new Size(1000, 640);
            StartPosition = FormStartPosition.CenterScreen;
            try { Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath); } catch { }

            var statusBar = new Panel { Dock = DockStyle.Bottom, Height = 28, BackColor = Theme.Side };
            _status = new Label { Dock = DockStyle.Fill, ForeColor = Theme.Dim, Font = Theme.Small, TextAlign = ContentAlignment.MiddleLeft, Padding = new Padding(12, 0, 0, 0), Text = L.T("Bereit.") };
            statusBar.Controls.Add(_status);

            // ---------- Navigation ----------
            var nav = new Panel { Dock = DockStyle.Left, Width = 220, BackColor = Theme.Side, Padding = new Padding(0, 0, 0, 0) };
            var brand = new Panel { Dock = DockStyle.Top, Height = 70, BackColor = Theme.Side };
            brand.Controls.Add(new Label { Text = App.Name, Font = Theme.H1, ForeColor = Theme.Accent, AutoSize = true, Location = new Point(16, 12) });
            brand.Controls.Add(new Label { Text = L.T("Aufräumen · Datenschutz · Leistung"), Font = Theme.Small, ForeColor = Theme.Dim, AutoSize = true, Location = new Point(18, 44) });
            _content = new Panel { Dock = DockStyle.Fill, BackColor = Theme.Bg };

            AddPage(nav, "1  " + L.T("Start"), new StartPage());
            AddPage(nav, "2  " + L.T("Bereiche"), new CategoryPage());
            AddPage(nav, "3  " + L.T("Maßnahmen"), new MeasuresPage());
            AddPage(nav, "4  " + L.T("Zusammenfassung"), new SummaryPage());
            AddPage(nav, "5  " + L.T("Ausführen"), new RunPage());
            AddPage(nav, "6  " + L.T("Ergebnis"), new ResultPage());
            var sep = new Panel { Dock = DockStyle.Top, Height = 18, BackColor = Theme.Side };
            nav.Controls.Add(sep); sep.BringToFront();
            AddPage(nav, "↺  " + L.T("Wiederherstellen"), new RestorePage());
            AddPage(nav, "ⓘ  " + L.T("Info / Sprache"), new InfoPage());
            nav.Controls.Add(brand); brand.SendToBack();

            var ver = new Label { Text = "v" + App.Version + "  ·  MIT", Font = Theme.Small, ForeColor = Theme.Dim, AutoSize = true, Dock = DockStyle.Bottom, Padding = new Padding(16, 0, 0, 12) };
            var disc = new Label { Text = "§  " + L.T("Haftungsausschluss"), AutoSize = false, Height = 26, Dock = DockStyle.Bottom, TextAlign = ContentAlignment.MiddleLeft,
                Padding = new Padding(14, 0, 0, 0), ForeColor = Theme.Dim, Font = new Font(Theme.Small, FontStyle.Underline), Cursor = Cursors.Hand, UseMnemonic = false };
            disc.MouseEnter += (s, e) => disc.ForeColor = Theme.Accent;
            disc.MouseLeave += (s, e) => disc.ForeColor = Theme.Dim;
            disc.Click += (s, e) => Disclaimer.Show(this, false);
            nav.Controls.Add(ver); nav.Controls.Add(disc);

            // ---------- Zurück / Weiter ----------
            _navBar = new Panel { Dock = DockStyle.Bottom, Height = 56, BackColor = Theme.Side };
            _back = Theme.Btn("◀  " + L.T("Zurück"), false, 130);
            _next = Theme.Btn(L.T("Weiter") + "  ▶", true, 190);
            _back.Anchor = _next.Anchor = AnchorStyles.Top | AnchorStyles.Right;
            _navBar.Controls.Add(_back); _navBar.Controls.Add(_next);
            _navBar.Resize += (s, e) => { _next.Location = new Point(_navBar.Width - _next.Width - 20, 12); _back.Location = new Point(_next.Left - _back.Width - 10, 12); };
            _back.Click += (s, e) => { if (_cur > 0 && _cur < StepCount) ShowPage(_cur - 1); };
            _next.Click += (s, e) => { if (_cur >= 0 && _cur < _pages.Count) _pages[_cur].OnNext(); };

            var right = new Panel { Dock = DockStyle.Fill };
            right.Controls.Add(_content);
            right.Controls.Add(_navBar);
            Controls.Add(right);
            Controls.Add(nav);
            Controls.Add(statusBar);

            ResumeLayout(false);
            PerformLayout();
            var wa = Screen.PrimaryScreen.WorkingArea;
            MinimumSize = new Size(Math.Min(MinimumSize.Width, wa.Width), Math.Min(MinimumSize.Height, wa.Height));
            Size = new Size(Math.Min(Width, (int)(wa.Width * 0.96)), Math.Min(Height, (int)(wa.Height * 0.96)));

            Shown += (s, e) => Init();
            FormClosing += (s, e) =>
            {
                if (State.Running && !Confirm(L.T("Ein Lauf ist noch aktiv. Das Konsolenfenster läuft weiter, das Ergebnis siehst du dann nur im Sicherungsordner.\n\nProgramm trotzdem schließen?"))) e.Cancel = true;
            };
        }

        void AddPage(Panel nav, string text, WizPage page)
        {
            var b = new Button
            {
                Text = "   " + text, Dock = DockStyle.Top, Height = 40, FlatStyle = FlatStyle.Flat, TextAlign = ContentAlignment.MiddleLeft,
                ForeColor = Theme.Text, BackColor = Theme.Side, Font = Theme.Base, Cursor = Cursors.Hand, UseVisualStyleBackColor = false
            };
            b.FlatAppearance.BorderSize = 0;
            b.FlatAppearance.MouseOverBackColor = Theme.Card;
            int idx = _pages.Count;
            b.Click += (s, e) => { if (CanGo(idx)) ShowPage(idx); };
            _navButtons.Add(b);
            _pages.Add(page);
            page.Visible = false;
            _content.Controls.Add(page);
            nav.Controls.Add(b);
            b.BringToFront();
        }

        /// <summary>Schritte nur der Reihe nach; während eines Laufs bleibt die Ausführungsseite stehen.</summary>
        bool CanGo(int idx)
        {
            if (idx >= StepCount) return !State.Running || idx == StepCount + 1;
            if (State.Running) return idx == 4;
            if (State.List == null) return idx == 0;
            if (idx == 4) return State.Job != null;
            if (idx == 5) return State.Result != null;
            if (idx >= 2 && State.Cats.Count == 0) return false;
            return true;
        }

        public void ShowPage(int idx)
        {
            if (_cur >= 0 && _cur != idx) { _pages[_cur].OnHidden(); _pages[_cur].Visible = false; }
            _cur = idx;
            var p = _pages[idx];
            p.Visible = true; p.BringToFront();
            for (int i = 0; i < _navButtons.Count; i++)
            {
                bool can = i == idx || CanGo(i);
                _navButtons[i].BackColor = i == idx ? Theme.Card : Theme.Side;
                _navButtons[i].ForeColor = i == idx ? Theme.Accent : can ? Theme.Text : Theme.Line;
                _navButtons[i].Font = i == idx ? Theme.Bold : Theme.Base;
            }
            try { p.OnShown(); } catch (Exception ex) { Status(L.T("Fehler beim Laden: ") + ex.Message, true); App.Log(ex.ToString()); }
            UpdateNav();
            if (Mock.Enabled) try { System.IO.File.WriteAllLines(System.IO.Path.Combine(App.DataDir, "missing-translations.txt"), L.Missing); } catch { }
        }

        public void ShowPage(Type t) { for (int i = 0; i < _pages.Count; i++) if (_pages[i].GetType() == t) { ShowPage(i); return; } }

        public void UpdateNav()
        {
            if (_cur < 0) return;
            var p = _pages[_cur];
            _navBar.Visible = p.NextText != null || (_cur > 0 && _cur < StepCount && p.ShowBack);
            _next.Visible = p.NextText != null;
            if (p.NextText != null) { _next.Text = p.NextText; _next.Enabled = p.NextEnabled; }
            _back.Visible = _cur > 0 && _cur < StepCount && p.ShowBack && !State.Running;
            for (int i = 0; i < _navButtons.Count; i++)
                if (i != _cur) _navButtons[i].ForeColor = CanGo(i) ? Theme.Text : Theme.Line;
        }

        public void Status(string m, bool err = false)
        {
            if (InvokeRequired) { BeginInvoke(new Action(() => Status(m, err))); return; }
            _status.Text = DateTime.Now.ToString("HH:mm:ss") + "   " + m;
            _status.ForeColor = err ? Theme.Warn : Theme.Dim;
        }

        public bool Confirm(string text) { return MessageBox.Show(this, text, App.Name, MessageBoxButtons.YesNo, MessageBoxIcon.Question) == DialogResult.Yes; }
        public void Info(string text) { MessageBox.Show(this, text, App.Name, MessageBoxButtons.OK, MessageBoxIcon.Information); }
        public void Error(string text) { MessageBox.Show(this, text, App.Name, MessageBoxButtons.OK, MessageBoxIcon.Warning); }

        public async void LoadList()
        {
            State.List = null; State.ListError = null;
            ShowPage(0);
            Status(L.T("Lese Maßnahmen und Systemdaten …"));
            string err = null;
            var list = await Task.Run(() =>
            {
                try { Script.Deploy(); }
                catch (Exception ex) { err = L.T("Skript konnte nicht bereitgestellt werden: ") + ex.Message; return null; }
                return Script.LoadList(out err);
            });
            State.List = list; State.ListError = err;
            if (list != null)
            {
                Text = App.Name + " " + App.Version + "  ·  " + L.T("Skript") + " " + list.Version;
                if (State.Cats.Count == 0) foreach (var c in State.Recommended) if (list.Categories.Contains(c)) State.Cats.Add(c);
                foreach (var t in list.Tweaks) State.ApplyDefaults(t);
                Status(L.T("Bereit.") + "  " + list.Tweaks.Count + L.T(" Maßnahmen geladen."));
            }
            else Status(L.T("Maßnahmen konnten nicht geladen werden."), true);
            ShowPage(0);
        }

        void Init()
        {
            int start;
            LoadList();
            if (int.TryParse(Environment.GetEnvironmentVariable("PCOPT_PAGE"), out start) && start > 0 && start < _pages.Count)
            {
                var t = new Timer { Interval = 400 };
                t.Tick += (s, e) => { if (State.List == null) return; t.Stop(); ShowPage(start); };
                t.Start();
            }
        }
    }

    /// <summary>Basisseite mit Angaben für die Weiter-Schaltfläche.</summary>
    public class WizPage : Page
    {
        public string NextText;
        public bool NextEnabled = true, ShowBack = true;
        public virtual void OnNext() { }
        protected MainForm Main { get { return MainForm.Instance; } }
        protected int W { get { return ContentWidth; } }

        protected void Clear() { Stack.SuspendLayout(); foreach (Control c in Stack.Controls.Cast<Control>().ToList()) c.Dispose(); Stack.Controls.Clear(); }
        protected void Done() { Stack.ResumeLayout(); }

        protected Label Head(string title, string sub = null)
        {
            var l = Theme.L(title, Theme.H1);
            l.Margin = new Padding(0, 0, 0, 4);
            Stack.Controls.Add(l);
            if (sub != null) { var p = Theme.Para(sub, W, Theme.Dim, Theme.Base); p.Margin = new Padding(0, 0, 0, 14); Stack.Controls.Add(p); }
            return l;
        }
    }
}
