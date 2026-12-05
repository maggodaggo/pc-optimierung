// Anbindung an PC_Optimierung_Konsole.ps1: Skript bereitstellen, Maßnahmentabelle lesen, Läufe starten,
// Protokoll mitlesen und Ergebnis auswerten. Das Skript ist im Programm eingebettet.
using System;
using System.Collections;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Reflection;
using System.Text;
using System.Text.RegularExpressions;
using System.Web.Script.Serialization;

namespace PcOpt
{
    public class Tweak
    {
        public string Id, Cat, Title, Hint, Skip;
        public bool On;
        public List<string> Choices = new List<string>();
        public bool HasSaved, SavedJa;
        public string SavedChoice;
        // Auswahl in der Oberfläche
        public bool Selected;
        public int Choice = 1;   // 1-basiert
        public bool Skipped { get { return !string.IsNullOrEmpty(Skip); } }
    }

    public class SysInfo
    {
        public string Computer = "", User = "", Model = "", Cpu = "", Os = "", SysMedia = "";
        public int Build;
        public bool Laptop, Domain, Winget;
    }

    public class TweakList
    {
        public string Version = "", Root = "";
        public SysInfo Sys = new SysInfo();
        public List<Tweak> Tweaks = new List<Tweak>();
        public List<string> Categories { get { return Tweaks.Select(t => t.Cat).Distinct().ToList(); } }
    }

    public class SummaryRow
    {
        public string Id, Cat, Title, Status, Reason, Saved;
        public int Changes;
        public List<string> Actions = new List<string>();
    }

    public class TodoItem { public string Art, Bereich, Text, Id; }

    public class RunResult
    {
        public string Mode = "", OutDir = "", Version = "";
        public bool DryRun, NeedReboot, Missing;
        public int Changes, ExitCode;
        public List<SummaryRow> Summary = new List<SummaryRow>();
        public List<TodoItem> Todo = new List<TodoItem>();
        public List<string> Files = new List<string>();
    }

    public class RunOptions
    {
        public List<string> Ids = new List<string>();
        public string ChoiceMap = "";
        public bool DryRun, Unattended, LaptopAsDesktop, NoSaveAnswers;
        public string Undo, SaveCats = "";
        public bool Analysis;
    }

    public static class Script
    {
        public const string FileNamePs1 = "PC_Optimierung_Konsole.ps1";
        public static string Path1 { get { return Path.Combine(App.DataDir, FileNamePs1); } }
        public static string BackupDir { get { return Path.Combine(App.DataDir, "Sicherungen"); } }

        /// <summary>Eingebettetes Skript in den geschützten Datenordner schreiben (bei jeder Version neu).</summary>
        public static void Deploy()
        {
            App.EnsureDataDir();
            byte[] data;
            using (var st = Assembly.GetExecutingAssembly().GetManifestResourceStream(FileNamePs1))
            using (var ms = new MemoryStream()) { st.CopyTo(ms); data = ms.ToArray(); }
            try
            {
                if (File.Exists(Path1))
                {
                    var cur = File.ReadAllBytes(Path1);
                    if (cur.SequenceEqual(data)) return;
                    File.SetAttributes(Path1, FileAttributes.Normal);
                    File.Delete(Path1);   // neu anlegen statt überschreiben: übernimmt die Rechte des Ordners
                }
                File.WriteAllBytes(Path1, data);
            }
            catch (Exception ex) { App.Log("Deploy: " + ex.Message); throw; }
        }

        public static string PowerShellExe
        {
            get { return Path.Combine(Environment.SystemDirectory, "WindowsPowerShell", "v1.0", "powershell.exe"); }
        }

        static string Q(string s) { return "\"" + (s ?? "").Replace("\"", "") + "\""; }

        public static string BuildArgs(RunOptions o, string resultJson)
        {
            // Bewusst ohne "-ExecutionPolicy Bypass" (wird von Virenscannern gern als verdächtig gewertet):
            // RemoteSigned genügt, weil das Skript lokal liegt und keine Internet-Markierung trägt.
            var sb = new StringBuilder("-NoLogo -NoProfile -ExecutionPolicy RemoteSigned -File " + Q(Path1));
            if (o.Undo != null) sb.Append(" -Undo " + Q(o.Undo));
            else if (o.Analysis) sb.Append(" -Analysis");
            else
            {
                sb.Append(" -Run " + Q(string.Join(",", o.Ids)));
                if (!string.IsNullOrEmpty(o.ChoiceMap)) sb.Append(" -ChoiceMap " + Q(o.ChoiceMap));
                if (o.NoSaveAnswers) sb.Append(" -NoSaveAnswers");
                else if (!string.IsNullOrEmpty(o.SaveCats)) sb.Append(" -SaveCats " + Q(o.SaveCats));
            }
            if (o.DryRun) sb.Append(" -DryRun");
            if (o.Unattended) sb.Append(" -Unattended");
            if (o.LaptopAsDesktop) sb.Append(" -LaptopAsDesktop");
            sb.Append(" -ResultJson " + Q(resultJson));
            return sb.ToString();
        }

        static string TempJson(string tag) { return Path.Combine(App.DataDir, "gui_" + tag + ".json"); }

        // ------------------------------------------------------------------ Maßnahmentabelle
        public static TweakList LoadList(out string error)
        {
            error = null;
            string json;
            if (Mock.Enabled) json = Mock.ListJson();
            else
            {
                string f = TempJson("list");
                try { if (File.Exists(f)) File.Delete(f); } catch { }
                var psi = new ProcessStartInfo(PowerShellExe, "-NoLogo -NoProfile -ExecutionPolicy RemoteSigned -File " + Q(Path1) + " -ListJson " + Q(f))
                { UseShellExecute = false, CreateNoWindow = true, RedirectStandardOutput = true, RedirectStandardError = true };
                string err = "";
                try
                {
                    using (var p = Process.Start(psi))
                    {
                        var so = p.StandardOutput.ReadToEndAsync();
                        var se = p.StandardError.ReadToEndAsync();
                        if (!p.WaitForExit(180000)) { try { p.Kill(); } catch { } error = L.T("Zeitüberschreitung beim Lesen der Maßnahmen."); return null; }
                        err = (se.Result + "\n" + so.Result).Trim();
                    }
                }
                catch (Exception ex) { error = ex.Message; return null; }
                if (!File.Exists(f)) { error = L.T("Das Skript hat keine Maßnahmenliste geschrieben. Ausgabe:") + "\n" + Tail(err, 1500); return null; }
                json = File.ReadAllText(f, Encoding.UTF8);
            }
            try { return ParseList(json); }
            catch (Exception ex) { error = "JSON: " + ex.Message; return null; }
        }

        static string Tail(string s, int n) { return s.Length > n ? "…" + s.Substring(s.Length - n) : s; }

        static string S(IDictionary d, string k) { return d != null && d.Contains(k) && d[k] != null ? Convert.ToString(d[k]) : ""; }
        static bool B(IDictionary d, string k) { return d != null && d.Contains(k) && d[k] is bool && (bool)d[k]; }
        static int I(IDictionary d, string k) { try { return d != null && d.Contains(k) && d[k] != null ? Convert.ToInt32(d[k]) : 0; } catch { return 0; } }
        static IEnumerable<object> A(IDictionary d, string k)
        {
            if (d == null || !d.Contains(k) || d[k] == null) return new object[0];
            var e = d[k] as IEnumerable;
            // ein einzelnes Objekt statt einer Liste (PowerShell entpackt Ein-Element-Arrays)
            if (e == null || d[k] is string || d[k] is IDictionary) return new[] { d[k] };
            return e.Cast<object>();
        }

        static JavaScriptSerializer Ser() { return new JavaScriptSerializer { MaxJsonLength = int.MaxValue, RecursionLimit = 100 }; }

        public static TweakList ParseList(string json)
        {
            var root = (IDictionary)Ser().DeserializeObject(json.TrimStart('\uFEFF'));
            var r = new TweakList { Version = S(root, "Version"), Root = S(root, "Root") };
            var s = root["Sys"] as IDictionary;
            r.Sys = new SysInfo
            {
                Computer = S(s, "Computer"), User = S(s, "User"), Model = S(s, "Model"), Cpu = S(s, "Cpu"), Os = S(s, "Os"),
                SysMedia = S(s, "SysMedia"), Build = I(s, "Build"), Laptop = B(s, "Laptop"), Domain = B(s, "Domain"), Winget = B(s, "Winget")
            };
            foreach (var o in A(root, "Tweaks"))
            {
                var d = o as IDictionary; if (d == null) continue;
                var t = new Tweak { Id = S(d, "Id"), Cat = S(d, "Cat"), Title = S(d, "Title"), Hint = S(d, "Hint"), On = B(d, "On"), Skip = S(d, "Skip") };
                foreach (var c in A(d, "Choices")) if (c != null && Convert.ToString(c) != "") t.Choices.Add(Convert.ToString(c));
                var sv = d.Contains("Saved") ? d["Saved"] as IDictionary : null;
                if (sv != null) { t.HasSaved = true; t.SavedJa = B(sv, "Ja"); t.SavedChoice = S(sv, "Wahl"); }
                r.Tweaks.Add(t);
            }
            return r;
        }

        public static RunResult ParseResult(string json)
        {
            var root = (IDictionary)Ser().DeserializeObject(json.TrimStart('\uFEFF'));
            var r = new RunResult
            {
                Mode = S(root, "Mode"), OutDir = S(root, "OutDir"), Version = S(root, "Version"), DryRun = B(root, "DryRun"),
                NeedReboot = B(root, "NeedReboot"), Changes = I(root, "Changes")
            };
            foreach (var o in A(root, "Summary"))
            {
                var d = o as IDictionary; if (d == null) continue;
                var row = new SummaryRow { Id = S(d, "Id"), Cat = S(d, "Cat"), Title = S(d, "Title"), Status = S(d, "Status"), Reason = S(d, "Reason"), Saved = S(d, "Saved"), Changes = I(d, "Changes") };
                foreach (var a in A(d, "Actions")) row.Actions.Add(Convert.ToString(a));
                r.Summary.Add(row);
            }
            foreach (var o in A(root, "Todo"))
            {
                var d = o as IDictionary; if (d == null) continue;
                r.Todo.Add(new TodoItem { Art = S(d, "Art"), Bereich = S(d, "Bereich"), Text = S(d, "Text"), Id = S(d, "Id") });
            }
            foreach (var f in A(root, "Files")) r.Files.Add(Convert.ToString(f));
            return r;
        }

        // ------------------------------------------------------------------ Läufe
        /// <summary>Startet einen Lauf in einem eigenen Konsolenfenster (Rückfragen werden dort beantwortet).</summary>
        public static Job Start(RunOptions o)
        {
            string tag = o.Undo != null ? "undo" : o.Analysis ? "analysis" : "run";
            string rj = TempJson("result_" + tag);
            try { if (File.Exists(rj)) File.Delete(rj); } catch { }
            var job = new Job { ResultFile = rj, Started = DateTime.Now, Options = o };
            if (Mock.Enabled) { Mock.StartJob(job); return job; }
            var psi = new ProcessStartInfo(PowerShellExe, BuildArgs(o, rj)) { UseShellExecute = true, WindowStyle = o.Analysis ? ProcessWindowStyle.Minimized : ProcessWindowStyle.Normal, WorkingDirectory = App.DataDir };
            App.Log("Start: " + psi.Arguments);
            job.Process = Process.Start(psi);
            return job;
        }

        public static RunResult ReadResult(Job job)
        {
            try
            {
                if (File.Exists(job.ResultFile))
                {
                    var r = ParseResult(File.ReadAllText(job.ResultFile, Encoding.UTF8));
                    r.ExitCode = job.ExitCode;
                    return r;
                }
            }
            catch (Exception ex) { App.Log("Ergebnis: " + ex.Message); }
            return new RunResult { Missing = true, ExitCode = job.ExitCode, OutDir = job.OutDir ?? "" };
        }

        // ------------------------------------------------------------------ Sicherungen
        public static readonly Regex BackupName = new Regex(@"^\d{8}_\d{6}$");

        public static List<DirectoryInfo> Backups()
        {
            var d = new DirectoryInfo(BackupDir);
            if (!d.Exists) return new List<DirectoryInfo>();
            return d.GetDirectories().Where(x => BackupName.IsMatch(x.Name)).OrderByDescending(x => x.Name).ToList();
        }

        public static string[] UndoLines(string dir)
        {
            string f = Path.Combine(dir, "Rueckgaengig.cmd");
            if (!File.Exists(f)) return new string[0];
            return File.ReadAllLines(f, Encoding.UTF8).Where(l => l.Trim().Length > 0 && !Regex.IsMatch(l, @"^\s*(@echo|REM\b|chcp\b)", RegexOptions.IgnoreCase)).ToArray();
        }

        public static double DirMB(string dir)
        {
            try { return new DirectoryInfo(dir).GetFiles("*", SearchOption.AllDirectories).Sum(f => f.Length) / 1048576.0; } catch { return 0; }
        }

        public static string DisplayDate(string name)
        {
            DateTime dt;
            if (DateTime.TryParseExact(name, "yyyyMMdd_HHmmss", null, System.Globalization.DateTimeStyles.None, out dt)) return dt.ToString("dd.MM.yyyy HH:mm");
            return name;
        }
    }

    /// <summary>Ein laufender Skriptlauf: Prozess, Protokoll mitlesen, Fortschritt.</summary>
    public class Job
    {
        public Process Process;
        public RunOptions Options;
        public string ResultFile, OutDir;
        public DateTime Started;
        public int MockExit = -1;
        public bool MockDone;
        long _pos;
        static readonly Regex Prog = new Regex(@"\[(\d+)/(\d+), \d\d:\d\d:\d\d\]");
        public int Step, Steps;
        public string Current = "";

        public bool HasExited
        {
            get
            {
                if (Process == null) return MockDone;
                try { return Process.HasExited; } catch { return true; }
            }
        }

        public int ExitCode
        {
            get
            {
                if (Process == null) return MockExit;
                try { return Process.HasExited ? Process.ExitCode : -1; } catch { return -1; }
            }
        }

        /// <summary>Sicherungsordner dieses Laufs finden (entsteht beim ersten Protokolleintrag).</summary>
        void FindOutDir()
        {
            if (OutDir != null) return;
            string min = Started.AddSeconds(-3).ToString("yyyyMMdd_HHmmss");
            var d = Script.Backups().Where(x => string.CompareOrdinal(x.Name, min) >= 0).OrderBy(x => x.Name).FirstOrDefault();
            if (d != null) OutDir = d.FullName;
        }

        /// <summary>Neue Protokollzeilen seit dem letzten Aufruf.</summary>
        public List<string> ReadNewLines()
        {
            var res = new List<string>();
            FindOutDir();
            if (OutDir == null) return res;
            string f = Path.Combine(OutDir, "log.txt");
            if (!File.Exists(f)) return res;
            try
            {
                using (var fs = new FileStream(f, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete))
                {
                    if (fs.Length < _pos) _pos = 0;
                    fs.Seek(_pos, SeekOrigin.Begin);
                    var buf = new byte[fs.Length - _pos];
                    int n = fs.Read(buf, 0, buf.Length);
                    if (n <= 0) return res;
                    // nur vollständige Zeilen verarbeiten (UTF-8 kann mitten in einem Zeichen abgeschnitten sein)
                    int last = Array.LastIndexOf(buf, (byte)'\n', n - 1);
                    if (last < 0) return res;
                    string text = Encoding.UTF8.GetString(buf, 0, last + 1).TrimStart('\uFEFF');
                    _pos += last + 1;
                    foreach (var raw in text.Split('\n'))
                    {
                        string l = raw.TrimEnd('\r');
                        if (l.Length == 0) continue;
                        var m = Prog.Match(l);
                        if (m.Success && l.StartsWith("=====")) { Step = int.Parse(m.Groups[1].Value); Steps = int.Parse(m.Groups[2].Value); Current = l.Trim('=', ' ').Split(new[] { "   [" }, StringSplitOptions.None)[0]; }
                        res.Add(l);
                    }
                }
            }
            catch { }
            return res;
        }
    }
}
