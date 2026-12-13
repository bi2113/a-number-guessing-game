<# :
@echo off
set "SELF=%~f0"
start "" /min powershell -NoProfile -STA -WindowStyle Hidden -Command "iex (Get-Content -LiteralPath $env:SELF -Raw)"
exit /b
#>

# Show any startup error in a message box instead of failing silently
try {
    Add-Type -AssemblyName System.Windows.Forms, System.Drawing
    $code = @'
using System;
using System.Collections.Generic;
using System.Drawing;
using System.IO;
using System.Text.RegularExpressions;
using System.Windows.Forms;

public class NumberFinder : Form
{
    // up to Limit: no repeated guesses. Above it: guesses are made live, latest Keep are listed
    const long Limit = 10000000, Max = 9007199254740991;
    const int Keep = 100000;
    static readonly int[] Rates = { 2, 5, 10, 25, 50, 200, 1000, 10000, 100000, 0 };   // 0 = instant
    static readonly string SettingsFile = Path.Combine(
        Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData),
        "ANumberGuessingGame", "settings.txt");

    readonly List<long> guesses = new List<long>();
    int[] pool;
    long tries, target, top, range;
    int position, speed = 4;
    bool dark, sound, live;
    double pending;
    ulong seed = (ulong)DateTime.Now.Ticks | 1;

    readonly Timer timer = new Timer { Interval = 30 };
    readonly Form settings = new Form();
    readonly Label big, msg;
    readonly TextBox box, rangeBox;
    readonly CheckBox darkBox, soundBox;
    readonly TrackBar slider;
    readonly Button find, save;
    readonly ListView list;

    static T Add<T>(Control parent, int x, int y, int w, int h, string text) where T : Control, new()
    {
        T c = new T(); c.SetBounds(x, y, w, h); c.Text = text; parent.Controls.Add(c); return c;
    }

    NumberFinder()
    {
        Text = "A number guessing game";
        ClientSize = new Size(580, 360);
        StartPosition = FormStartPosition.CenterScreen;
        FormBorderStyle = FormBorderStyle.FixedSingle;
        MaximizeBox = false;
        Font = new Font("Segoe UI", 10);
        // settings has its own window
        settings.Text = "Settings";
        settings.ClientSize = new Size(314, 360);
        settings.FormBorderStyle = FormBorderStyle.FixedDialog;
        settings.StartPosition = FormStartPosition.CenterParent;
        settings.MaximizeBox = false;
        settings.MinimizeBox = false;
        settings.ShowInTaskbar = false;
        settings.Font = Font;

        // main screen
        Button clear = Add<Button>(this, 12, 12, 70, 30, "Clear");
        Button gear = Add<Button>(this, 90, 12, 36, 30, "\u2699");
        gear.Font = new Font("Segoe UI Symbol", 11);
        big = Add<Label>(this, 6, 100, 302, 60, "-");
        big.Font = new Font("Segoe UI", 22, FontStyle.Bold);
        big.TextAlign = ContentAlignment.MiddleCenter;
        msg = Add<Label>(this, 12, 165, 290, 70, "Type a number");
        msg.TextAlign = ContentAlignment.TopCenter;
        box = Add<TextBox>(this, 12, 322, 200, 26, "");
        find = Add<Button>(this, 220, 320, 82, 29, "Find");

        // settings screen
        darkBox = Add<CheckBox>(settings, 14, 48, 280, 26, "Dark mode");
        soundBox = Add<CheckBox>(settings, 14, 78, 280, 26, "Sound when found");
        Add<Label>(settings, 12, 118, 80, 24, "Range: 0 -");
        rangeBox = Add<TextBox>(settings, 94, 115, 160, 26, "");
        Add<Label>(settings, 12, 146, 295, 40, "Any size. Higher = longer wait.\nLeave empty for automatic.").Font = new Font("Segoe UI", 8.5f);
        Add<Label>(settings, 12, 202, 290, 22, "Speed:  slow  >  instant");
        slider = Add<TrackBar>(settings, 8, 226, 220, 45, "");
        slider.Maximum = Rates.Length - 1;
        Button reset = Add<Button>(settings, 232, 228, 70, 29, "Reset");
        reset.Click += (s, e) => slider.Value = 4;   // default speed
        save = Add<Button>(settings, 12, 320, 82, 29, "Save");
        Button back = Add<Button>(settings, 102, 320, 82, 29, "Back");

        list = Add<ListView>(this, 314, 12, 254, 336, "");
        list.View = View.Details;
        list.FullRowSelect = true;
        list.HeaderStyle = ColumnHeaderStyle.Nonclickable;
        list.Columns.Add("Try", 90);
        list.Columns.Add("Guess", 140);
        list.VirtualMode = true;
        list.RetrieveVirtualItem += (s, e) =>
        {
            long guess = pool != null ? pool[e.ItemIndex] : guesses[e.ItemIndex];
            long number = pool != null ? e.ItemIndex + 1 : tries - guesses.Count + e.ItemIndex + 1;
            var item = new ListViewItem(number.ToString("N0"));
            item.SubItems.Add(guess.ToString("N0"));
            if (guess == target) { item.BackColor = Color.LightGreen; item.ForeColor = Color.Black; }
            e.Item = item;
        };

        timer.Tick += (s, e) => Step();
        find.Click += (s, e) => Find();
        clear.Click += (s, e) =>
        {
            Stop("Type a number");
            list.VirtualListSize = 0;
            box.Clear();
            big.Text = "-";
        };
        gear.Click += (s, e) =>
        {
            darkBox.Checked = dark;
            soundBox.Checked = sound;
            rangeBox.Text = range > 0 ? range.ToString() : "";
            slider.Value = speed;
            settings.ShowDialog(this);
        };
        back.Click += (s, e) => settings.Close();
        settings.AcceptButton = save;
        settings.CancelButton = back;
        save.Click += (s, e) => Save();

        LoadSettings();
        ApplyTheme(this);
        ApplyTheme(settings);
        AcceptButton = find;
        Shown += (s, e) => box.Focus();
    }

    // accepts 5000000, 5,000,000 or 5.000.000
    static bool Parse(string text, out long value)
    {
        value = 0;
        text = text.Trim();
        if (Regex.IsMatch(text, @"^\d{1,3}([.,]\d{3})+$")) text = Regex.Replace(text, "[.,]", "");
        return Regex.IsMatch(text, @"^\d{1,16}$") && long.TryParse(text, out value) && value <= Max;
    }

    ulong NextRandom()
    {
        seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17;
        return seed;
    }

    void Find()
    {
        if (timer.Enabled) { Stop(string.Format("Stopped after {0:N0} tries", tries)); return; }

        long n, limit = range > 0 ? range : Max;
        if (!Parse(box.Text, out n) || n > limit)
        {
            msg.Text = string.Format("Type a whole number from 0 to {0:N0}.", limit);
            return;
        }

        list.VirtualListSize = 0;
        target = n;
        top = range > 0 ? range : Math.Min(Max, Math.Max(100, (n + 99) / 100 * 100));
        live = top > Limit;
        guesses.Clear();
        pool = null;
        if (!live)
        {
            // shuffle step by step until the number comes up, so nothing repeats
            pool = new int[top + 1];
            for (int k = 0; k < pool.Length; k++) pool[k] = k;
            int i = 0, guess;
            do
            {
                int j = i + (int)(NextRandom() % (ulong)(pool.Length - i));
                guess = pool[j];
                pool[j] = pool[i];
                pool[i++] = guess;
            } while (guess != n);
            position = i;   // tries needed
        }

        tries = 0;
        pending = 0;
        msg.Text = string.Format("Searching 0 - {0:N0}...", top);
        find.Text = "Stop";
        box.Enabled = false;
        timer.Start();
    }

    void Step()
    {
        pending += Rates[speed] * 0.03;
        int step = Rates[speed] == 0 ? (live ? Keep : position) : (int)pending;
        if (step == 0) return;
        pending = Math.Max(0, pending - step);

        bool found = false;
        long last = 0;
        if (live)
        {
            for (int k = 0; k < step && !found; k++)
            {
                last = (long)(NextRandom() % (ulong)(top + 1));
                guesses.Add(last);
                tries++;
                found = last == target;
            }
            if (guesses.Count > Keep) guesses.RemoveRange(0, guesses.Count - Keep);
        }
        else
        {
            tries = Math.Min(position, tries + step);
            last = pool[tries - 1];
            found = tries == position;
        }

        list.VirtualListSize = live ? guesses.Count : (int)tries;
        list.EnsureVisible(list.VirtualListSize - 1);
        list.Invalidate();
        big.Text = last.ToString("N0");
        if (found)
        {
            Stop(string.Format("Found in {0:N0} tries (range 0 - {1:N0})", tries, top));
            if (sound) System.Media.SystemSounds.Asterisk.Play();
        }
    }

    void Stop(string text)
    {
        timer.Stop();
        find.Text = "Find";
        box.Enabled = true;
        msg.Text = text;
        box.Focus();
        box.SelectAll();
    }

    void Save()
    {
        long value = 0;
        if (rangeBox.Text.Trim() != "" && (!Parse(rangeBox.Text, out value) || value < 1))
        {
            MessageBox.Show(settings, "Range must be a whole number, or empty for automatic.", Text);
            return;
        }
        range = value;
        dark = darkBox.Checked;
        sound = soundBox.Checked;
        speed = slider.Value;
        ApplyTheme(this);
        ApplyTheme(settings);
        list.Invalidate();
        settings.Close();
        try
        {
            Directory.CreateDirectory(Path.GetDirectoryName(SettingsFile));
            File.WriteAllText(SettingsFile, string.Join("|", dark, sound, range, speed));
            if (!timer.Enabled) msg.Text = "Settings saved.";
        }
        catch (Exception) { msg.Text = "Applied, but the settings could not be saved."; }
    }

    void LoadSettings()
    {
        try
        {
            string[] v = File.ReadAllText(SettingsFile).Split(new[] { '|' });
            dark = v[0] == "True";
            sound = v[1] == "True";
            range = long.Parse(v[2]);
            speed = Math.Max(0, Math.Min(Rates.Length - 1, int.Parse(v[3])));
        }
        catch (Exception) { }   // first run or old file: keep the defaults
    }

    void ApplyTheme(Control root)
    {
        root.BackColor = dark ? Color.FromArgb(30, 30, 34) : Color.White;
        root.ForeColor = dark ? Color.Gainsboro : Color.Black;
        var button = root as Button;
        if (button != null) button.FlatStyle = dark ? FlatStyle.Flat : FlatStyle.Standard;
        foreach (Control c in root.Controls) ApplyTheme(c);
    }

    public static void Run()
    {
        Application.EnableVisualStyles();
        Application.Run(new NumberFinder());
    }
}
'@
    Add-Type -TypeDefinition $code -ReferencedAssemblies System, System.Windows.Forms, System.Drawing
    [NumberFinder]::Run()
}
catch {
    [void][Windows.Forms.MessageBox]::Show("$_", 'A number guessing game could not start')
}
