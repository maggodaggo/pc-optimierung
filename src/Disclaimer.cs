// Haftungsausschluss: muss beim ersten Start akzeptiert werden, jederzeit wieder aufrufbar.
using System;
using System.Drawing;
using System.Windows.Forms;

namespace PcOpt
{
    public static class Disclaimer
    {
        public const int Version = 1;

        public const string De =
"HAFTUNGSAUSSCHLUSS UND NUTZUNGSHINWEISE\r\n\r\n" +
"1. Kostenlose Software ohne Gewähr\r\n" +
"PC-Optimierung (Programm und PowerShell-Skript) wird unentgeltlich als Open-Source-Software unter der MIT-Lizenz bereitgestellt – „wie besehen“ (as is), ohne jede ausdrückliche oder stillschweigende Gewährleistung, insbesondere ohne Gewähr für Funktionsfähigkeit, Fehlerfreiheit, Eignung für einen bestimmten Zweck oder Verträglichkeit mit bestimmter Hardware, Software, Windows-Versionen oder Unternehmensrichtlinien.\r\n\r\n" +
"2. Nutzung auf eigenes Risiko\r\n" +
"Das Programm verändert mit Administratorrechten tiefgreifend Einstellungen von Windows: Registrierung, Gruppenrichtlinien, Dienste, geplante Aufgaben, Energiesparplan, Netzwerk- und Grafiktreibereinstellungen. Es löscht Dateien (Caches, temporäre Dateien, Protokolle), kann vorinstallierte Apps entfernen, Programme über winget aktualisieren, tauschen oder deinstallieren und Sicherheitsfunktionen abschalten, wenn du das auswählst. Solche Änderungen können zu Instabilität, Datenverlust, Fehlfunktionen von Programmen oder Geräten, Netzwerkproblemen, geringerer Sicherheit, höherem Stromverbrauch und Wärme sowie im ungünstigsten Fall zu einem nicht mehr startenden System führen. Die Nutzung erfolgt vollständig auf eigenes Risiko und in eigener Verantwortung. Auf Rechnern, die dir nicht gehören oder die von einer IT-Abteilung verwaltet werden, darfst du das Programm nur mit Erlaubnis einsetzen.\r\n\r\n" +
"3. Haftungsbeschränkung\r\n" +
"Soweit gesetzlich zulässig, ist jede Haftung der Urheber und Mitwirkenden für Schäden jeder Art ausgeschlossen, insbesondere für Schäden an Hardware, Software und Daten, für entgangenen Gewinn, Betriebsunterbrechungen, Folgeschäden sowie Kosten der Wiederherstellung. Für unentgeltlich überlassene Software haften die Urheber nach deutschem Recht grundsätzlich nur für Vorsatz und grobe Fahrlässigkeit (vgl. §§ 521, 524 BGB).\r\n\r\n" +
"4. Ausnahmen\r\n" +
"Unberührt bleiben die Haftung für Vorsatz und grobe Fahrlässigkeit, für Schäden aus der Verletzung des Lebens, des Körpers oder der Gesundheit, für arglistig verschwiegene Mängel sowie die Haftung nach dem Produkthaftungsgesetz, soweit diese gesetzlich zwingend ist.\r\n\r\n" +
"5. Eigene Vorsorge und Grenzen der Wiederherstellung\r\n" +
"Das Programm legt vor Änderungen einen Wiederherstellungspunkt an (sofern Windows das zulässt) und protokolliert Registry-, Dienst-, Energieplan- und Netzwerkänderungen in einer Rücknahmedatei. Gelöschte Dateien, entfernte Apps, winget-Updates und Deinstallationen lassen sich damit NICHT rückgängig machen. Wiederherstellungspunkt und Rücknahmedatei ersetzen keine vollständige Datensicherung; für eine aktuelle Sicherung deiner Daten bist du selbst verantwortlich.\r\n\r\n" +
"6. Marken und Dienste Dritter\r\n" +
"PC-Optimierung ist ein unabhängiges Projekt und steht in keiner Verbindung zu Microsoft, NVIDIA oder anderen genannten Herstellern. Windows, NVIDIA und weitere Namen sind Marken ihrer jeweiligen Inhaber und werden nur zur Beschreibung genannt. Optional genutzte Programme und Dienste Dritter (z. B. winget-Quellen, NVIDIA Profile Inspector, Schwachstellen-Datenbanken) unterliegen ihren eigenen Lizenzen und Bedingungen.\r\n\r\n" +
"7. Salvatorische Klausel und Rechtswahl\r\n" +
"Sollte eine Bestimmung unwirksam sein, bleibt die Wirksamkeit der übrigen Bestimmungen unberührt; an die Stelle der unwirksamen Bestimmung tritt die gesetzlich zulässige Regelung, die ihrem Zweck am nächsten kommt. Es gilt das Recht der Bundesrepublik Deutschland, soweit nicht zwingende Verbraucherschutzvorschriften des Staates, in dem du deinen gewöhnlichen Aufenthalt hast, entgegenstehen.";

        public const string En =
"DISCLAIMER AND TERMS OF USE\r\n\r\n" +
"1. Free software without warranty\r\n" +
"PC-Optimierung (program and PowerShell script) is provided free of charge as open-source software under the MIT License, \"as is\", without any express or implied warranty, in particular without any warranty of functionality, freedom from errors, fitness for a particular purpose, or compatibility with any specific hardware, software, Windows version or company policy.\r\n\r\n" +
"2. Use at your own risk\r\n" +
"With administrator rights, the program makes far-reaching changes to Windows settings: registry, group policies, services, scheduled tasks, power plan, network and graphics driver settings. It deletes files (caches, temporary files, logs), can remove preinstalled apps, update, swap or uninstall programs via winget and turn off security features if you select this. Such changes may cause instability, data loss, malfunction of programs or devices, network problems, reduced security, higher power consumption and heat and, in the worst case, a system that no longer starts. You use the program entirely at your own risk and responsibility. On computers that you do not own or that are managed by an IT department, you may only use the program with permission.\r\n\r\n" +
"3. Limitation of liability\r\n" +
"To the extent permitted by law, the authors and contributors accept no liability for damages of any kind, in particular for damage to hardware, software or data, loss of profit, business interruption, consequential damages or costs of recovery. Under German law, the authors of software provided free of charge are in principle liable only for intent and gross negligence (cf. sections 521 and 524 of the German Civil Code, BGB).\r\n\r\n" +
"4. Exceptions\r\n" +
"This does not affect liability for intent and gross negligence, for injury to life, body or health, for fraudulently concealed defects, or liability under the German Product Liability Act, insofar as such liability is mandatory by law.\r\n\r\n" +
"5. Your own precautions and limits of restoring\r\n" +
"Before making changes, the program creates a restore point (if Windows allows it) and records registry, service, power plan and network changes in an undo file. Deleted files, removed apps, winget updates and uninstallations can NOT be undone this way. The restore point and the undo file do not replace a full data backup; you are responsible for keeping a current backup of your data.\r\n\r\n" +
"6. Trademarks and third-party services\r\n" +
"PC-Optimierung is an independent project and is not affiliated with Microsoft, NVIDIA or any other manufacturer mentioned. Windows, NVIDIA and other names are trademarks of their respective owners and are used for descriptive purposes only. Optional third-party programs and services (e.g. winget sources, NVIDIA Profile Inspector, vulnerability databases) are subject to their own licenses and terms.\r\n\r\n" +
"7. Severability and governing law\r\n" +
"If any provision is invalid, the validity of the remaining provisions is not affected; the invalid provision shall be replaced by the legally permissible provision that comes closest to its purpose. The laws of the Federal Republic of Germany apply, unless mandatory consumer protection laws of your country of habitual residence provide otherwise.";

        /// <summary>Zeigt den Haftungsausschluss. requireAccept = erster Start (Ablehnen beendet das Programm).</summary>
        public static bool Show(IWin32Window owner, bool requireAccept)
        {
            using (var f = new Form())
            {
                f.Text = "PC-Optimierung – " + (L.En ? "Disclaimer" : "Haftungsausschluss");
                f.BackColor = Theme.Bg; f.ForeColor = Theme.Text; f.Font = Theme.Base;
                f.AutoScaleDimensions = new SizeF(96F, 96F); f.AutoScaleMode = AutoScaleMode.Dpi;
                f.ClientSize = new Size(760, 620); f.MinimumSize = new Size(560, 420);
                f.StartPosition = owner == null ? FormStartPosition.CenterScreen : FormStartPosition.CenterParent;
                f.MinimizeBox = false; f.MaximizeBox = false; f.ShowInTaskbar = owner == null;
                try { f.Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath); } catch { }

                bool en = L.En;
                var head = new Panel { Dock = DockStyle.Top, Height = 46, BackColor = Theme.Side };
                var title = new Label { Text = en ? "Please read before use" : "Bitte vor der Nutzung lesen", Font = Theme.H2, ForeColor = Theme.Accent, AutoSize = true, Location = new Point(14, 12) };
                var lang = Theme.Combo(120);
                lang.Items.AddRange(new object[] { "Deutsch", "English" });
                lang.SelectedIndex = en ? 1 : 0;
                lang.Anchor = AnchorStyles.Top | AnchorStyles.Right;
                head.Controls.Add(title); head.Controls.Add(lang);
                head.Resize += (s, e) => lang.Location = new Point(head.Width - lang.Width - 14, 11);

                var box = new TextBox
                {
                    Multiline = true, ReadOnly = true, ScrollBars = ScrollBars.Vertical, Dock = DockStyle.Fill,
                    BackColor = Theme.Card, ForeColor = Theme.Text, BorderStyle = BorderStyle.None, Font = Theme.Base,
                    Text = en ? En : De, TabStop = false
                };
                var boxWrap = new Panel { Dock = DockStyle.Fill, Padding = new Padding(14, 12, 14, 12), BackColor = Theme.Bg };
                boxWrap.Controls.Add(box);

                var foot = new Panel { Dock = DockStyle.Bottom, Height = requireAccept ? 92 : 56, BackColor = Theme.Side };
                var chk = Theme.Check(en ? "I have read the disclaimer and accept it." : "Ich habe den Haftungsausschluss gelesen und akzeptiere ihn.");
                chk.Location = new Point(14, 12);
                chk.BackColor = Theme.Side;
                var ok = Theme.Btn(requireAccept ? (en ? "Accept" : "Akzeptieren") : "OK", true, 140);
                var no = Theme.Btn(en ? "Decline and exit" : "Ablehnen und beenden", false, 190);
                ok.Anchor = no.Anchor = AnchorStyles.Bottom | AnchorStyles.Right;
                foot.Controls.Add(ok);
                if (requireAccept) { foot.Controls.Add(chk); foot.Controls.Add(no); ok.Enabled = false; }
                foot.Resize += (s, e) =>
                {
                    ok.Location = new Point(foot.Width - ok.Width - 14, foot.Height - ok.Height - 12);
                    no.Location = new Point(ok.Left - no.Width - 10, ok.Top);
                };
                chk.CheckedChanged += (s, e) => ok.Enabled = chk.Checked;
                lang.SelectedIndexChanged += (s, e) =>
                {
                    bool e2 = lang.SelectedIndex == 1;
                    box.Text = e2 ? En : De;
                    title.Text = e2 ? "Please read before use" : "Bitte vor der Nutzung lesen";
                    chk.Text = e2 ? "I have read the disclaimer and accept it." : "Ich habe den Haftungsausschluss gelesen und akzeptiere ihn.";
                    if (requireAccept) { ok.Text = e2 ? "Accept" : "Akzeptieren"; no.Text = e2 ? "Decline and exit" : "Ablehnen und beenden"; }
                    f.Text = "PC-Optimierung – " + (e2 ? "Disclaimer" : "Haftungsausschluss");
                    if (requireAccept) App.ChosenLang = e2 ? "en" : "de"; // Sprache gleich für das Programm übernehmen
                };
                ok.Click += (s, e) => { f.DialogResult = DialogResult.OK; f.Close(); };
                no.Click += (s, e) => { f.DialogResult = DialogResult.Cancel; f.Close(); };

                f.Controls.Add(boxWrap); f.Controls.Add(foot); f.Controls.Add(head);
                f.AcceptButton = requireAccept ? null : ok;
                var res = owner == null ? f.ShowDialog() : f.ShowDialog(owner);
                return res == DialogResult.OK;
            }
        }
    }
}
