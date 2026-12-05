using System;
using System.Diagnostics;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Runtime.Versioning;
using System.Security.Principal;
using System.Windows.Forms;

[assembly: AssemblyTitle("PC-Optimierung")]
[assembly: AssemblyProduct("PC-Optimierung")]
[assembly: AssemblyDescription("Assistent für Aufräumen, Datenschutz und Leistung unter Windows (PowerShell-Skript mit GUI)")]
[assembly: AssemblyVersion("1.0.0.0")]
[assembly: AssemblyFileVersion("1.0.0.0")]
[assembly: TargetFramework(".NETFramework,Version=v4.8", FrameworkDisplayName = ".NET Framework 4.8")]

namespace PcOpt
{
    static class Program
    {
        [DllImport("user32.dll")] static extern bool SetProcessDPIAware();

        static bool IsAdmin()
        {
            try { return new WindowsPrincipal(WindowsIdentity.GetCurrent()).IsInRole(WindowsBuiltInRole.Administrator); }
            catch { return false; }
        }

        [STAThread]
        static void Main(string[] args)
        {
            if (Environment.GetEnvironmentVariable("PCOPT_SELFTEST") == "1") { Environment.Exit(SelfTest.Run()); return; }
            bool win = Environment.OSVersion.Platform == PlatformID.Win32NT;
            try { if (win) SetProcessDPIAware(); } catch { }
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            if (win && !Mock.Enabled && !IsAdmin())
            {
                // Das Manifest verlangt Adminrechte; dieser Zweig greift nur, wenn das Manifest ignoriert wurde.
                try { Process.Start(new ProcessStartInfo(Application.ExecutablePath) { Verb = "runas", UseShellExecute = true }); }
                catch { MessageBox.Show(L.T("PC-Optimierung braucht Administratorrechte."), App.Name, MessageBoxButtons.OK, MessageBoxIcon.Warning); }
                return;
            }
            try { App.EnsureDataDir(); } catch { }
            App.Load();
            if (App.DisclaimerAccepted < Disclaimer.Version)
            {
                if (!Disclaimer.Show(null, true)) return;
                App.DisclaimerAccepted = Disclaimer.Version;
                if (App.ChosenLang != null) L.Set(App.ChosenLang);
                App.Save();
            }
            Application.ThreadException += (s, e) => Report(e.Exception);
            AppDomain.CurrentDomain.UnhandledException += (s, e) => Report(e.ExceptionObject as Exception);
            Application.Run(new MainForm());
        }

        static void Report(Exception ex)
        {
            try
            {
                App.Log(ex == null ? "?" : ex.ToString());
                MessageBox.Show(L.T("Unerwarteter Fehler:") + "\n\n" + (ex != null ? ex.Message : "?") + "\n\n" + L.T("Details: ") + System.IO.Path.Combine(App.DataDir, "app.log"), App.Name, MessageBoxButtons.OK, MessageBoxIcon.Error);
            }
            catch { }
        }
    }
}
