// Testmodus ohne Windows (PCOPT_MOCK=1): liefert eine Maßnahmenliste aus der eingebetteten Tabelle und
// simuliert Läufe mit Protokoll und Ergebnis. Nur für Oberflächentests und Screenshots.
using System;
using System.Collections;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Reflection;
using System.Text;
using System.Threading;
using System.Web.Script.Serialization;

namespace PcOpt
{
    public static class Mock
    {
        public static bool Enabled { get { return Environment.GetEnvironmentVariable("PCOPT_MOCK") == "1"; } }
        public static string DataDir { get { return Path.Combine(Path.GetTempPath(), "pcopt-mock"); } }

        static string Meta()
        {
            using (var st = Assembly.GetExecutingAssembly().GetManifestResourceStream("tweaks_meta.json"))
            using (var r = new StreamReader(st, Encoding.UTF8)) return r.ReadToEnd();
        }

        public static string ListJson()
        {
            var ser = new JavaScriptSerializer { MaxJsonLength = int.MaxValue };
            var meta = (IDictionary)ser.DeserializeObject(Meta());
            var skip = new Dictionary<string, string> {
                { "s_sysmain", "Systemlaufwerk ist keine SSD (HDD) - SysMain bleibt an" },
                { "r_host", "Windows Home - kein RDP-Ziel" },
                { "nv_dlss", "keine NVIDIA-Grafikkarte mit DLSS gefunden" } };
            var list = new List<object>();
            foreach (IDictionary t in (IEnumerable)meta["Tweaks"])
            {
                var d = new Dictionary<string, object>();
                foreach (DictionaryEntry e in t) d[(string)e.Key] = e.Value;
                string id = (string)t["Id"];
                d["Skip"] = skip.ContainsKey(id) ? skip[id] : null;
                if (id == "n_dns") d["Saved"] = new Dictionary<string, object> { { "Ja", true }, { "Wahl", "Quad9 9.9.9.9 (mit Schadseiten-Filter)" } };
                if (id == "c_bin") d["Saved"] = new Dictionary<string, object> { { "Ja", false }, { "Wahl", "" } };
                list.Add(d);
            }
            var root = new Dictionary<string, object> {
                { "Version", meta["Version"] }, { "Root", DataDir },
                { "Sys", new Dictionary<string, object> { { "Computer", "DESKTOP-TEST" }, { "User", "user" }, { "Model", "Micro-Star MS-7C37 (MPG X570 GAMING PRO CARBON WIFI)" },
                    { "Cpu", "AMD Ryzen 7 5800X 8-Core Processor" }, { "Os", "Windows 11 Pro 25H2 (Build 26200)" }, { "Build", 26200 }, { "Laptop", false }, { "Domain", false }, { "Winget", true }, { "SysMedia", "SSD" } } },
                { "Tweaks", list } };
            return ser.Serialize(root);
        }

        public static void StartJob(Job job)
        {
            Directory.CreateDirectory(Script.BackupDir);
            string dir = Path.Combine(Script.BackupDir, job.Started.ToString("yyyyMMdd_HHmmss"));
            Directory.CreateDirectory(dir);
            var o = job.Options;
            var lines = new List<string>();
            var ids = o.Undo != null || o.Analysis ? new List<string>() : o.Ids;
            var meta = Script.ParseList(ListJson());
            int n = 0;
            var rows = new List<object>();
            var undo = new StringBuilder("@echo off\r\nchcp 65001 >nul\r\nREM Macht die Aenderungen dieses Laufs rueckgaengig.\r\nREM Einzelne Zeilen koennen auch einzeln ausgefuehrt werden.\r\n");
            foreach (var id in ids)
            {
                var t = meta.Tweaks.First(x => x.Id == id);
                n++;
                lines.Add("\r\n===== " + t.Cat + ": " + t.Title + "   [" + n + "/" + ids.Count + ", " + DateTime.Now.ToString("HH:mm:ss") + "] =====");
                lines.Add("  [OK]   " + (o.DryRun ? "würde ausführen: Set-ItemProperty ..." : "erledigt"));
                int ch = t.Id.StartsWith("c_") ? 0 : 2;
                if (!o.DryRun && ch > 0) undo.Append("reg add \"HKEY_LOCAL_MACHINE\\SOFTWARE\\Test\" /v \"" + t.Id + "\" /t REG_DWORD /d 0 /f\r\n");
                rows.Add(new Dictionary<string, object> { { "Id", t.Id }, { "Cat", t.Cat }, { "Title", t.Title }, { "Saved", t.On ? "Std" : "ja" },
                    { "Status", t.Id == "n_reset" ? "Fehler" : "ausgeführt" }, { "Reason", "" }, { "Changes", ch }, { "Actions", new string[0] } });
            }
            File.WriteAllText(Path.Combine(dir, "Rueckgaengig.cmd"), undo.ToString(), new UTF8Encoding(false));
            if (o.Analysis) { lines.Add("\r\n===== Systemanalyse ====="); File.WriteAllText(Path.Combine(dir, "Systembericht.txt"), "Systemanalyse DESKTOP-TEST\r\nCPU: AMD Ryzen 7 5800X\r\nRAM: 32 GB DDR4-3600\r\nGPU: NVIDIA GeForce RTX 3070\r\nSecure Boot: an\r\n", Encoding.UTF8); }
            if (o.Undo != null) lines.Add("\r\n===== Rückgängig: " + o.Undo + " =====");
            lines.Add("\r\n===== Fertig nach 0:12 =====");
            var todo = new List<object> { new Dictionary<string, object> { { "Art", "Neustart" }, { "Bereich", "Allgemein" }, { "Text", "PC neu starten, damit die Änderungen wirken" }, { "Id", "" } } };
            if (ids.Contains("n_reset")) todo.Add(new Dictionary<string, object> { { "Art", "Fehler" }, { "Bereich", "Netzwerk: Netzwerkstack komplett zurücksetzen (Winsock/IP)" }, { "Text", "netsh winsock reset: Zugriff verweigert" }, { "Id", "n_reset" } });
            var res = new Dictionary<string, object> { { "Version", meta.Version }, { "Mode", o.Undo != null ? "undo" : o.Analysis ? "analysis" : "run" }, { "DryRun", o.DryRun },
                { "OutDir", dir }, { "NeedReboot", !o.DryRun }, { "Changes", rows.Sum(r => (int)((Dictionary<string, object>)r)["Changes"]) },
                { "Summary", rows }, { "Todo", todo }, { "Files", new[] { "log.txt", "Rueckgaengig.cmd" } } };
            int i = 0;
            var log = Path.Combine(dir, "log.txt");
            Timer tm = null;
            tm = new Timer(_ =>
            {
                if (i < lines.Count) { File.AppendAllText(log, lines[i++] + "\r\n", Encoding.UTF8); return; }
                File.WriteAllText(job.ResultFile, new JavaScriptSerializer().Serialize(res), new UTF8Encoding(false));
                job.MockExit = 0; job.MockDone = true; tm.Dispose();
            }, null, 300, int.Parse(Environment.GetEnvironmentVariable("PCOPT_MOCK_MS") ?? "250"));
            GC.KeepAlive(tm);
            _timers.Add(tm);
        }
        static readonly List<Timer> _timers = new List<Timer>();
    }
}
