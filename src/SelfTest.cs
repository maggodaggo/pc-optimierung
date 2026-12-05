// Selbsttest ohne Windows (PCOPT_SELFTEST=1): JSON-Auswertung wie von PowerShell 5.1 erzeugt, Aufrufparameter,
// Übersetzungen der Maßnahmen. Wird im CI-Build ausgeführt.
using System;
using System.Linq;

namespace PcOpt
{
    static class SelfTest
    {
        static int _fail;
        static void Check(bool ok, string what) { Console.WriteLine((ok ? "  ok    " : "  FAIL  ") + what); if (!ok) _fail++; }

        public static int Run()
        {
            Console.WriteLine("PC-Optimierung Selbsttest");
            // Ergebnis mit Ein-Element-"Listen", wie ConvertTo-Json sie für entpackte Arrays schreibt
            string res = "\uFEFF{\"Version\":\"3.4.0\",\"Mode\":\"run\",\"DryRun\":false,\"OutDir\":\"C:\\\\ProgramData\\\\PcOptimierung\\\\Sicherungen\\\\20261205_210000\"," +
                "\"NeedReboot\":true,\"Changes\":3,\"Summary\":{\"Id\":\"f_plan\",\"Cat\":\"Leistung\",\"Title\":\"Energieplan\",\"Saved\":\"Std\",\"Status\":\"ausgeführt\",\"Reason\":\"\",\"Changes\":3,\"Actions\":\"x\"}," +
                "\"Todo\":{\"Art\":\"Neustart\",\"Bereich\":\"Allgemein\",\"Text\":\"PC neu starten\",\"Id\":\"\"},\"Files\":\"log.txt\"}";
            var r = Script.ParseResult(res);
            Check(r.Summary.Count == 1 && r.Summary[0].Id == "f_plan" && r.Summary[0].Changes == 3, "Zusammenfassung mit einem Eintrag");
            Check(r.Todo.Count == 1 && r.Todo[0].Art == "Neustart", "Offene Punkte mit einem Eintrag");
            Check(r.Files.Count == 1 && r.Files[0] == "log.txt", "Dateiliste mit einem Eintrag");
            Check(r.NeedReboot && r.OutDir.EndsWith("20261205_210000"), "Neustart und Sicherungsordner");

            string list = "{\"Version\":\"3.4.0\",\"Root\":\"C:\\\\x\",\"Sys\":{\"Computer\":\"PC\",\"Build\":26200,\"Laptop\":true,\"Domain\":false,\"Winget\":true}," +
                "\"Tweaks\":[{\"Id\":\"n_dns\",\"Cat\":\"Netzwerk\",\"Title\":\"DNS\",\"Hint\":\"\",\"On\":false,\"Choices\":[\"A\",\"B\"],\"Skip\":\"\",\"Saved\":{\"Ja\":true,\"Wahl\":\"B\"}}," +
                "{\"Id\":\"s_sysmain\",\"Cat\":\"Dienste\",\"Title\":\"SysMain\",\"Hint\":\"h\",\"On\":false,\"Choices\":[],\"Skip\":\"keine SSD\",\"Saved\":null}]}";
            var l = Script.ParseList(list);
            Check(l.Tweaks.Count == 2 && l.Sys.Laptop && l.Sys.Build == 26200, "Maßnahmenliste und Systemdaten");
            var dns = l.Tweaks[0];
            State.UseSaved = true; State.ApplyDefaults(dns);
            Check(dns.Selected && dns.Choice == 2, "gespeicherte Auswahl mit Option übernommen");
            State.ApplyDefaults(l.Tweaks[1]);
            Check(l.Tweaks[1].Skipped && !l.Tweaks[1].Selected, "entfallende Maßnahme nicht ausgewählt");

            var args = Script.BuildArgs(new RunOptions { Ids = { "restore", "n_dns", "repair" }, ChoiceMap = "n_dns=2", DryRun = true, Unattended = true, SaveCats = "Wartung|Netzwerk" }, "C:\\r.json");
            Check(args.Contains("-Run \"restore,n_dns,repair\"") && args.Contains("-ChoiceMap \"n_dns=2\"") && args.Contains("-DryRun") && args.Contains("-Unattended")
                && args.Contains("-SaveCats \"Wartung|Netzwerk\"") && !args.Contains("Bypass"), "Aufrufparameter");
            Check(Script.BuildArgs(new RunOptions { Undo = "20261205_210000" }, "r").Contains("-Undo \"20261205_210000\""), "Aufruf Rücknahme");

            // Maßnahmentabelle aus dem eingebetteten Skript: Systemreparatur ist die letzte Maßnahme
            var meta = Script.ParseList(Mock.ListJson());
            Check(meta.Tweaks.Last().Id == "repair", "Systemreparatur steht zuletzt");
            Check(meta.Tweaks.First().Id == "restore", "Wiederherstellungspunkt steht zuerst");
            L.Set("en");
            foreach (var t in meta.Tweaks) { L.T(t.Title); L.T(t.Cat); L.T(t.Hint); foreach (var c in t.Choices) L.T(c); }
            Check(L.T("Wiederherstellungspunkt + Registry-Sicherung") == "Restore point + registry backup" && L.Missing.Count == 0, "englische Texte der Maßnahmen (" + L.Missing.Count + " fehlen)");
            Console.WriteLine(_fail == 0 ? "ALL TESTS PASSED" : _fail + " TEST(S) FAILED");
            return _fail == 0 ? 0 : 1;
        }
    }
}
