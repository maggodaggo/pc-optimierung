// Programmweite Einstellungen und der geschützte Datenordner.
using System;
using System.Collections.Generic;
using System.IO;
using System.Security.AccessControl;
using System.Security.Principal;
using System.Text;

namespace PcOpt
{
    public static class App
    {
        public const string Version = "1.0.0";
        public const string Name = "PC-Optimierung";
        public const string Repo = "https://github.com/maggodaggo/pc-optimierung";

        public static int DisclaimerAccepted;
        public static string ChosenLang;
        static readonly Dictionary<string, string> _extra = new Dictionary<string, string>();

        /// <summary>
        /// %ProgramData%\PcOptimierung - Skript, Sicherungen, Einstellungen. Der Ordner wird so geschützt, dass nur
        /// Administratoren und SYSTEM schreiben dürfen: das Skript läuft mit Adminrechten, ein für Benutzer
        /// beschreibbarer Ordner wäre sonst ein Weg zur Rechteausweitung.
        /// </summary>
        public static string DataDir
        {
            get
            {
                if (Mock.Enabled) return Mock.DataDir;
                return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.CommonApplicationData), "PcOptimierung");
            }
        }

        public static string SettingsFile { get { return Path.Combine(DataDir, "settings.txt"); } }

        public static void EnsureDataDir()
        {
            Directory.CreateDirectory(DataDir);
            if (Mock.Enabled || Environment.OSVersion.Platform != PlatformID.Win32NT) return;
            try
            {
                var admins = new SecurityIdentifier(WellKnownSidType.BuiltinAdministratorsSid, null);
                var system = new SecurityIdentifier(WellKnownSidType.LocalSystemSid, null);
                var users = new SecurityIdentifier(WellKnownSidType.BuiltinUsersSid, null);
                var ds = new DirectorySecurity();
                ds.SetAccessRuleProtection(true, false);   // keine geerbten Rechte (ProgramData erlaubt Benutzern das Anlegen von Dateien)
                ds.SetOwner(admins);
                var inh = InheritanceFlags.ContainerInherit | InheritanceFlags.ObjectInherit;
                ds.AddAccessRule(new FileSystemAccessRule(admins, FileSystemRights.FullControl, inh, PropagationFlags.None, AccessControlType.Allow));
                ds.AddAccessRule(new FileSystemAccessRule(system, FileSystemRights.FullControl, inh, PropagationFlags.None, AccessControlType.Allow));
                ds.AddAccessRule(new FileSystemAccessRule(users, FileSystemRights.ReadAndExecute, inh, PropagationFlags.None, AccessControlType.Allow));
                Directory.SetAccessControl(DataDir, ds);
            }
            catch (Exception ex) { Log("ACL: " + ex.Message); }
        }

        public static void Load()
        {
            try
            {
                if (!File.Exists(SettingsFile)) return;
                foreach (var l in File.ReadAllLines(SettingsFile, Encoding.UTF8))
                {
                    int i = l.IndexOf('=');
                    if (i <= 0) continue;
                    string k = l.Substring(0, i).Trim(), v = l.Substring(i + 1).Trim();
                    if (k == "disclaimer") int.TryParse(v, out DisclaimerAccepted);
                    else if (k != "lang") _extra[k] = v;
                }
            }
            catch { }
        }

        public static string Get(string key, string def = "") { string v; return _extra.TryGetValue(key, out v) ? v : def; }
        public static void Set(string key, string value) { _extra[key] = value; }

        public static void Save()
        {
            try
            {
                EnsureDataDir();
                var sb = new StringBuilder();
                sb.AppendLine("disclaimer=" + DisclaimerAccepted);
                sb.AppendLine("lang=" + (ChosenLang ?? L.Code));
                foreach (var kv in _extra) sb.AppendLine(kv.Key + "=" + kv.Value);
                File.WriteAllText(SettingsFile, sb.ToString(), new UTF8Encoding(false));
            }
            catch { }
        }

        public static void Log(string text)
        {
            try { File.AppendAllText(Path.Combine(DataDir, "app.log"), DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss") + "  " + text + "\r\n", Encoding.UTF8); } catch { }
        }

        /// <summary>Dateiname aus einem Windows-Pfad, auch unter Mono/Linux.</summary>
        public static string FileName(string p) { if (p == null) return ""; int i = Math.Max(p.LastIndexOf('\\'), p.LastIndexOf('/')); return i >= 0 ? p.Substring(i + 1) : p; }
    }
}
