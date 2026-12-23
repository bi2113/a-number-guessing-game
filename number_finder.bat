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
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.IO;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Text.RegularExpressions;
using System.Threading;
using System.Windows.Forms;
using Microsoft.Win32;


// ---------------------------------------------------------------- theme

static class Theme
{
    public static int Mode;   // 0 = follow Windows, 1 = light, 2 = dark
    public static bool Dark;
    public static Color Back, Surface, Text, Subtle, Accent, Button, Border, Hit;

    public static void Update()
    {
        Dark = Mode == 2 || (Mode == 0 && WindowsIsDark());
        if (Dark)
        {
            Back = Color.FromArgb(24, 24, 28); Surface = Color.FromArgb(38, 38, 44);
            Text = Color.FromArgb(240, 240, 244); Subtle = Color.FromArgb(150, 150, 162);
            Accent = Color.FromArgb(10, 132, 255); Button = Color.FromArgb(54, 54, 62);
            Border = Color.FromArgb(76, 76, 88); Hit = Color.FromArgb(34, 110, 56);
        }
        else
        {
            Back = Color.FromArgb(244, 244, 247); Surface = Color.White;
            Text = Color.FromArgb(20, 20, 24); Subtle = Color.FromArgb(112, 112, 124);
            Accent = Color.FromArgb(0, 110, 230); Button = Color.FromArgb(226, 226, 233);
            Border = Color.FromArgb(206, 206, 214); Hit = Color.FromArgb(168, 230, 178);
        }
    }

    static bool WindowsIsDark()
    {
        try
        {
            object v = Registry.GetValue(
                @"HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize",
                "AppsUseLightTheme", 1);
            return v is int && (int)v == 0;
        }
        catch (Exception) { return false; }
    }

    public static void Apply(Control root)
    {
        root.ForeColor = Text;
        if (root is Form) root.BackColor = Back;
        foreach (Control c in root.Controls)
        {
            RoundBox box = c as RoundBox;
            if (box != null) { box.Restyle(); continue; }
            if (c is RoundButton || c is TriesList) { c.Invalidate(); continue; }
            c.BackColor = Back;
            c.ForeColor = Text;
            Apply(c);
        }
    }

    [DllImport("dwmapi.dll")]
    static extern int DwmSetWindowAttribute(IntPtr hwnd, int attribute, ref int value, int size);

    public static void DarkTitleBar(Form form)
    {
        try
        {
            int on = Dark ? 1 : 0;
            DwmSetWindowAttribute(form.Handle, 20, ref on, 4);
            DwmSetWindowAttribute(form.Handle, 19, ref on, 4);
        }
        catch (Exception) { }   // older Windows: keep the normal title bar
    }
}

static class Draw
{
    public static GraphicsPath Round(Rectangle r, int radius)
    {
        int d = radius * 2;
        GraphicsPath p = new GraphicsPath();
        p.AddArc(r.X, r.Y, d, d, 180, 90);
        p.AddArc(r.Right - d, r.Y, d, d, 270, 90);
        p.AddArc(r.Right - d, r.Bottom - d, d, d, 0, 90);
        p.AddArc(r.X, r.Bottom - d, d, d, 90, 90);
        p.CloseFigure();
        return p;
    }

    public static Color Shade(Color c, float amount)
    {
        Func<int, int> f = v => (int)(amount > 0 ? v + (255 - v) * amount : v * (1 + amount));
        return Color.FromArgb(f(c.R), f(c.G), f(c.B));
    }
}

// ---------------------------------------------------------------- controls

class RoundButton : Button
{
    public bool Primary, Selected;
    bool hot, down;

    public RoundButton()
    {
        FlatStyle = FlatStyle.Flat;
        DoubleBuffered = true;
        Font = new Font("Segoe UI", 10.5f);
        Cursor = Cursors.Hand;
    }

    protected override bool ShowFocusCues { get { return false; } }
    protected override void OnMouseEnter(EventArgs e) { hot = true; Invalidate(); base.OnMouseEnter(e); }
    protected override void OnMouseLeave(EventArgs e) { hot = false; down = false; Invalidate(); base.OnMouseLeave(e); }
    protected override void OnMouseDown(MouseEventArgs e) { down = true; Invalidate(); base.OnMouseDown(e); }
    protected override void OnMouseUp(MouseEventArgs e) { down = false; Invalidate(); base.OnMouseUp(e); }

    protected override void OnPaint(PaintEventArgs e)
    {
        Graphics g = e.Graphics;
        g.SmoothingMode = SmoothingMode.AntiAlias;
        g.Clear(Parent != null ? Parent.BackColor : Theme.Back);
        bool accent = Primary || Selected;
        Color fill = accent ? Theme.Accent : Theme.Button;
        if (down) fill = Draw.Shade(fill, -0.14f);
        else if (hot) fill = Draw.Shade(fill, Theme.Dark ? 0.12f : -0.06f);
        using (GraphicsPath path = Draw.Round(new Rectangle(0, 0, Width - 1, Height - 1), 10))
        using (SolidBrush brush = new SolidBrush(fill))
            g.FillPath(brush, path);
        Color fore = !Enabled ? Theme.Subtle : (accent ? Color.White : Theme.Text);
        TextRenderer.DrawText(g, Text, Font, ClientRectangle, fore,
            TextFormatFlags.HorizontalCenter | TextFormatFlags.VerticalCenter | TextFormatFlags.NoPadding);
    }
}

class RoundBox : Panel
{
    public readonly TextBox Input = new TextBox();

    public RoundBox()
    {
        DoubleBuffered = true;
        Input.BorderStyle = BorderStyle.None;
        Input.Font = new Font("Segoe UI", 12f);
        Controls.Add(Input);
    }

    public void Restyle()
    {
        Input.BackColor = Theme.Surface;
        Input.ForeColor = Theme.Text;
        Invalidate();
    }

    protected override void OnLayout(LayoutEventArgs e)
    {
        base.OnLayout(e);
        Input.SetBounds(14, (Height - Input.Height) / 2, Width - 28, Input.Height);
    }

    protected override void OnClick(EventArgs e) { Input.Focus(); base.OnClick(e); }

    protected override void OnPaint(PaintEventArgs e)
    {
        Graphics g = e.Graphics;
        g.SmoothingMode = SmoothingMode.AntiAlias;
        g.Clear(Parent != null ? Parent.BackColor : Theme.Back);
        using (GraphicsPath path = Draw.Round(new Rectangle(0, 0, Width - 1, Height - 1), 10))
        using (SolidBrush brush = new SolidBrush(Theme.Surface))
        using (Pen pen = new Pen(Theme.Border))
        {
            g.FillPath(brush, path);
            g.DrawPath(pen, path);
        }
    }
}

/// The list of every try. Only the rows on screen are drawn, and the scroll bar is
/// mapped onto the whole list, so millions of tries stay smooth and none are dropped.
class TriesList : Control
{
    public delegate void RowFn(long index, out long number, out long guess, out bool hit);
    public RowFn Provider;

    const int RowHeight = 26;
    const int BarWidth = 12;
    long rows;
    double fraction;       // 0 = top, 1 = bottom
    bool dragging;
    readonly Font font = new Font("Consolas", 10.5f);

    public TriesList()
    {
        DoubleBuffered = true;
        SetStyle(ControlStyles.ResizeRedraw, true);
    }

    public void SetRows(long count, bool follow)
    {
        rows = count;
        if (follow) fraction = 1;
        if (count == 0) fraction = 0;
        Invalidate();
    }

    double VisibleRows { get { return (double)Height / RowHeight; } }

    int ThumbHeight { get { return (int)Math.Max(28, Height * Math.Min(1.0, VisibleRows / Math.Max(1, rows))); } }

    void SetFromMouse(int y)
    {
        int room = Math.Max(1, Height - ThumbHeight);
        fraction = Math.Max(0, Math.Min(1, (double)(y - ThumbHeight / 2) / room));
        Invalidate();
    }

    protected override void OnMouseDown(MouseEventArgs e)
    {
        if (rows > VisibleRows && e.X >= Width - BarWidth - 4) { dragging = true; SetFromMouse(e.Y); }
        base.OnMouseDown(e);
    }

    protected override void OnMouseMove(MouseEventArgs e) { if (dragging) SetFromMouse(e.Y); base.OnMouseMove(e); }
    protected override void OnMouseUp(MouseEventArgs e) { dragging = false; base.OnMouseUp(e); }

    protected override void OnMouseWheel(MouseEventArgs e)
    {
        double span = Math.Max(1, rows - VisibleRows);
        fraction = Math.Max(0, Math.Min(1, fraction - e.Delta / 120.0 * 3 / span));
        Invalidate();
        base.OnMouseWheel(e);
    }

    protected override void OnPaint(PaintEventArgs e)
    {
        Graphics g = e.Graphics;
        g.SmoothingMode = SmoothingMode.AntiAlias;
        g.Clear(Parent != null ? Parent.BackColor : Theme.Back);
        Rectangle box = new Rectangle(0, 0, Width - 1, Height - 1);
        using (GraphicsPath path = Draw.Round(box, 10))
        {
            using (SolidBrush brush = new SolidBrush(Theme.Surface)) g.FillPath(brush, path);
            g.SetClip(path);
        }

        if (rows > 0 && Provider != null)
        {
            // map the scroll position onto the full list of rows
            double span = Math.Max(0, rows - VisibleRows);
            double exact = fraction * span;
            long first = (long)exact;
            int shift = (int)((exact - first) * RowHeight);
            int count = (int)Math.Ceiling(VisibleRows) + 1;
            for (int k = 0; k < count; k++)
            {
                long index = first + k;
                if (index >= rows) break;
                long number, guess;
                bool hit;
                Provider(index, out number, out guess, out hit);
                Rectangle row = new Rectangle(0, k * RowHeight - shift, Width, RowHeight);
                if (hit) using (SolidBrush b = new SolidBrush(Theme.Hit)) g.FillRectangle(b, row);
                TextRenderer.DrawText(g, number.ToString("N0"), font,
                    new Rectangle(14, row.Y, 160, RowHeight), Theme.Subtle,
                    TextFormatFlags.Left | TextFormatFlags.VerticalCenter | TextFormatFlags.NoPadding);
                TextRenderer.DrawText(g, guess.ToString("N0"), font,
                    new Rectangle(Width / 2 - 20, row.Y, Width / 2 + 20 - BarWidth - 16, RowHeight), Theme.Text,
                    TextFormatFlags.Right | TextFormatFlags.VerticalCenter | TextFormatFlags.NoPadding);
            }

            if (rows > VisibleRows)
            {
                int thumb = ThumbHeight;
                int top = (int)(fraction * (Height - thumb));
                using (GraphicsPath bar = Draw.Round(new Rectangle(Width - BarWidth - 2, top + 2, 6, thumb - 4), 3))
                using (SolidBrush b = new SolidBrush(Theme.Border))
                    g.FillPath(b, bar);
            }
        }

        g.ResetClip();
        using (GraphicsPath path = Draw.Round(box, 10))
        using (Pen pen = new Pen(Theme.Border))
            g.DrawPath(pen, path);
    }
}

// ---------------------------------------------------------------- settings window

class SettingsForm : Form
{
    public int Mode, Speed;
    public bool Sound;
    public string Range = "";

    readonly RoundButton[] modes = new RoundButton[3];
    readonly CheckBox soundBox = new CheckBox();
    readonly RoundBox rangeBox = new RoundBox();
    readonly TrackBar slider = new TrackBar();

    T Add<T>(T c, int x, int y, int w, int h, string text) where T : Control
    {
        c.SetBounds(x, y, w, h);
        c.Text = text;
        Controls.Add(c);
        return c;
    }

    public SettingsForm(int mode, bool sound, string range, int speed, int speedSteps, int defaultSpeed)
    {
        Text = "Settings";
        ClientSize = new Size(400, 470);
        FormBorderStyle = FormBorderStyle.FixedDialog;
        StartPosition = FormStartPosition.CenterParent;
        MaximizeBox = false;
        MinimizeBox = false;
        ShowInTaskbar = false;
        Font = new Font("Segoe UI", 10f);

        Add(new Label(), 20, 20, 360, 22, "Appearance");
        string[] names = { "System", "Light", "Dark" };
        for (int i = 0; i < 3; i++)
        {
            int index = i;
            modes[i] = Add(new RoundButton(), 20 + i * 120, 48, 112, 40, names[i]);
            modes[i].Selected = i == mode;
            modes[i].Click += (s, e) =>
            {
                Mode = index;
                for (int k = 0; k < 3; k++) { modes[k].Selected = k == index; modes[k].Invalidate(); }
            };
        }
        Mode = mode;

        Add(soundBox, 20, 110, 360, 28, "Sound when found");
        soundBox.Checked = sound;

        Add(new Label(), 20, 164, 90, 24, "Range: 0 -");
        Add(rangeBox, 112, 156, 268, 40, "");
        rangeBox.Input.Text = range;
        Label note = Add(new Label(), 20, 202, 360, 40, "Any size. Higher = longer wait.\nLeave empty for automatic.");
        note.Tag = "subtle";

        Add(new Label(), 20, 262, 360, 22, "Speed:  slow  >  instant");
        Add(slider, 14, 288, 290, 45, "");
        slider.Maximum = speedSteps - 1;
        slider.Value = speed;
        slider.TickStyle = TickStyle.None;
        RoundButton reset = Add(new RoundButton(), 314, 292, 66, 36, "Reset");
        reset.Click += (s, e) => slider.Value = defaultSpeed;

        RoundButton save = Add(new RoundButton(), 20, 400, 176, 46, "Save");
        save.Primary = true;
        save.Click += (s, e) => Save();
        RoundButton back = Add(new RoundButton(), 204, 400, 176, 46, "Back");
        back.DialogResult = DialogResult.Cancel;
        CancelButton = back;

        Theme.Apply(this);
        note.ForeColor = Theme.Subtle;
        Shown += (s, e) => Theme.DarkTitleBar(this);
    }

    void Save()
    {
        string text = rangeBox.Input.Text.Trim();
        long value;
        if (text != "" && (!MainForm.Parse(text, out value) || value < 1))
        {
            MessageBox.Show(this, "Range must be a whole number, or empty for automatic.", "Settings");
            return;
        }
        Range = text == "" ? "" : MainForm.Parse(text, out value) ? value.ToString() : "";
        Sound = soundBox.Checked;
        Speed = slider.Value;
        DialogResult = DialogResult.OK;
    }
}

// ---------------------------------------------------------------- main window

class MainForm : Form
{
    // Up to Limit nothing repeats. Above it, each guess is worked out from its try number
    // and a random seed, so every try can be listed without storing any of them.
    const long Limit = 10000000, Max = 9007199254740991;
    const string Hint = "Type a number";
    static readonly int[] Rates = { 2, 5, 10, 25, 50, 200, 1000, 10000, 100000, 0 };   // 0 = instant
    const int DefaultSpeed = 4;
    static readonly string SettingsFile = Path.Combine(
        Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData),
        "ANumberGuessingGame", "settings.txt");

    int[] pool;
    bool live, running;
    ulong seed;
    long tries, rows, needed, target, top, range;
    int speed = DefaultSpeed, job;
    bool sound;
    double pending;

    readonly System.Windows.Forms.Timer timer = new System.Windows.Forms.Timer { Interval = 16 };
    readonly Label big = new Label(), msg = new Label();
    readonly RoundButton clearBtn = new RoundButton(), gearBtn = new RoundButton(), findBtn = new RoundButton();
    readonly RoundBox input = new RoundBox();
    readonly TriesList list = new TriesList();

    T Add<T>(T c, int x, int y, int w, int h, string text) where T : Control
    {
        c.SetBounds(x, y, w, h);
        c.Text = text;
        Controls.Add(c);
        return c;
    }

    public MainForm()
    {
        Text = "A number guessing game";
        try
        {
            string exe = Application.ExecutablePath;
            if (exe.EndsWith("NumberFinder.exe", StringComparison.OrdinalIgnoreCase))
                Icon = Icon.ExtractAssociatedIcon(exe);
        }
        catch (Exception) { }
        ClientSize = new Size(440, 640);
        StartPosition = FormStartPosition.CenterScreen;
        FormBorderStyle = FormBorderStyle.FixedSingle;
        MaximizeBox = false;
        Font = new Font("Segoe UI", 10f);

        Add(clearBtn, 16, 16, 84, 38, "Clear");
        Add(gearBtn, 108, 16, 48, 38, "\u2699");
        gearBtn.Font = new Font("Segoe UI Symbol", 13f);

        Add(big, 16, 70, 408, 62, "-");
        big.Font = new Font("Segoe UI", 28f, FontStyle.Bold);
        big.TextAlign = ContentAlignment.MiddleCenter;
        big.AutoEllipsis = true;
        Add(msg, 16, 134, 408, 52, Hint);
        msg.Font = new Font("Segoe UI", 10.5f);
        msg.TextAlign = ContentAlignment.TopCenter;

        Add(list, 16, 192, 408, 366, "");
        list.Provider = RowAt;

        Add(input, 16, 574, 312, 46, "");
        Add(findBtn, 336, 574, 88, 46, "Find");
        findBtn.Primary = true;
        AcceptButton = findBtn;

        timer.Tick += (s, e) => Tick();
        findBtn.Click += (s, e) => Find();
        clearBtn.Click += (s, e) => Clear();
        gearBtn.Click += (s, e) => ShowSettings();

        LoadSettings();
        ApplyTheme();
        Shown += (s, e) => { Theme.DarkTitleBar(this); input.Input.Focus(); };
    }

    void ApplyTheme()
    {
        Theme.Update();
        BackColor = Theme.Back;
        Theme.Apply(this);
        msg.ForeColor = Theme.Subtle;
        Theme.DarkTitleBar(this);
        Invalidate(true);
    }

    // accepts 5000000, 5,000,000 or 5.000.000
    public static bool Parse(string text, out long value)
    {
        value = 0;
        text = text.Trim();
        if (Regex.IsMatch(text, @"^\d{1,3}([.,]\d{3})+$")) text = Regex.Replace(text, "[.,]", "");
        return Regex.IsMatch(text, @"^\d{1,16}$") && long.TryParse(text, out value) && value <= Max;
    }

    static long Guess(ulong seed, long index, long top)
    {
        unchecked
        {
            ulong z = seed + (ulong)index * 0x9E3779B97F4A7C15UL;
            z = (z ^ (z >> 30)) * 0xBF58476D1CE4E5B9UL;
            z = (z ^ (z >> 27)) * 0x94D049BB133111EBUL;
            z ^= z >> 31;
            return (long)(z % (ulong)(top + 1));
        }
    }

    void RowAt(long index, out long number, out long guess, out bool hit)
    {
        number = 0; guess = -1; hit = false;
        if (index < 0 || index >= rows) return;
        if (!live && (pool == null || index >= pool.Length)) return;
        number = index + 1;
        guess = live ? Guess(seed, index, top) : pool[(int)index];
        hit = guess == target && !running;
    }

    void Find()
    {
        if (running) { StopSearch("Stopped after " + tries.ToString("N0") + " tries"); return; }

        long n, limit = range > 0 ? range : Max;
        if (!Parse(input.Input.Text, out n) || n > limit)
        {
            msg.Text = "Type a whole number from 0 to " + limit.ToString("N0") + ".";
            return;
        }

        rows = 0;
        list.SetRows(0, false);
        target = n;
        top = range > 0 ? range : Math.Min(Max, Math.Max(100, (n + 99) / 100 * 100));
        live = top > Limit;
        pool = null;
        seed = BitConverter.ToUInt64(Guid.NewGuid().ToByteArray(), 0);
        tries = 0;
        pending = 0;
        running = true;
        findBtn.Text = "Stop";
        input.Input.Enabled = false;
        job++;
        int id = job;

        if (live) { Begin(); return; }

        // Shuffle in the background so big ranges never freeze the window.
        msg.Text = "Preparing...";
        int size = (int)top, wanted = (int)n;
        int randomSeed = unchecked((int)(seed ^ (seed >> 32)));
        ThreadPool.QueueUserWorkItem(delegate(object state)
        {
            int[] shuffled = new int[size + 1];
            for (int k = 0; k < shuffled.Length; k++) shuffled[k] = k;
            Random random = new Random(randomSeed);
            int i = 0, guess;
            do
            {
                int j = random.Next(i, shuffled.Length);   // no repeats
                guess = shuffled[j];
                shuffled[j] = shuffled[i];
                shuffled[i] = guess;
                i++;
            } while (guess != wanted);
            int count = i;
            try
            {
                BeginInvoke(new Action(delegate
                {
                    if (IsDisposed || job != id || !running) return;
                    pool = shuffled;
                    needed = count;
                    Begin();
                }));
            }
            catch (InvalidOperationException) { }   // window closed meanwhile
        });
    }

    void Begin()
    {
        msg.Text = "Searching 0 - " + top.ToString("N0") + "...";
        timer.Start();
    }

    void Tick()
    {
        int rate = Rates[speed];
        pending += rate * 0.016;
        long step = rate == 0 ? (live ? long.MaxValue : needed) : (long)pending;
        if (step == 0) return;
        pending = Math.Max(0, pending - step);

        bool found = false;
        long last = 0;
        if (live)
        {
            // instant mode works for a few milliseconds per tick, so the window stays smooth
            Stopwatch clock = Stopwatch.StartNew();
            long k = 0;
            while (k < step && !found)
            {
                last = Guess(seed, tries, top);
                tries++;
                found = last == target;
                k++;
                if (rate == 0 && (k & 0xFFFF) == 0 && clock.ElapsedMilliseconds > 10) break;
            }
        }
        else
        {
            tries = Math.Min(needed, tries + step);
            last = pool[(int)(tries - 1)];
            found = tries == needed;
        }
        rows = tries;

        big.Text = last.ToString("N0");
        list.SetRows(rows, true);
        if (found)
        {
            StopSearch("Found in " + tries.ToString("N0") + " tries (range 0 - " + top.ToString("N0") + ")");
            if (sound) System.Media.SystemSounds.Asterisk.Play();
        }
    }

    void StopSearch(string text)
    {
        job++;
        timer.Stop();
        running = false;
        findBtn.Text = "Find";
        input.Input.Enabled = true;
        msg.Text = text;
        list.Invalidate();
        input.Input.Focus();
        input.Input.SelectAll();
    }

    void Clear()
    {
        StopSearch(Hint);
        rows = 0;
        pool = null;
        list.SetRows(0, false);
        big.Text = "-";
        input.Input.Clear();
    }

    void ShowSettings()
    {
        string current = range > 0 ? range.ToString() : "";
        using (SettingsForm form = new SettingsForm(Theme.Mode, sound, current, speed, Rates.Length, DefaultSpeed))
        {
            if (form.ShowDialog(this) != DialogResult.OK) return;
            Theme.Mode = form.Mode;
            sound = form.Sound;
            long value;
            range = form.Range != "" && Parse(form.Range, out value) ? value : 0;
            speed = form.Speed;
        }
        ApplyTheme();
        SaveSettings();
        if (!running) msg.Text = "Settings saved.";
    }

    // settings file: appearance | sound | range | speed
    void LoadSettings()
    {
        try
        {
            string[] v = File.ReadAllText(SettingsFile).Split(new char[] { '|' });
            Theme.Mode = Math.Max(0, Math.Min(2, int.Parse(v[0])));
            sound = v[1] == "True";
            range = long.Parse(v[2]);
            speed = Math.Max(0, Math.Min(Rates.Length - 1, int.Parse(v[3])));
        }
        catch (Exception) { }   // first run or an older file: keep the defaults
    }

    void SaveSettings()
    {
        try
        {
            Directory.CreateDirectory(Path.GetDirectoryName(SettingsFile));
            string[] parts = { Theme.Mode.ToString(), sound.ToString(), range.ToString(), speed.ToString() };
            File.WriteAllText(SettingsFile, string.Join("|", parts));
        }
        catch (Exception) { }   // settings are optional, so never block the game
    }

    [STAThread]
    static void Main()
    {
        Application.EnableVisualStyles();
        Application.SetCompatibleTextRenderingDefault(false);
        try { Application.Run(new MainForm()); }
        catch (Exception e) { MessageBox.Show(e.ToString(), "A number guessing game could not start"); }
    }
}

public static class Launcher
{
    public static void Run()
    {
        Application.EnableVisualStyles();
        try { Application.SetCompatibleTextRenderingDefault(false); } catch (InvalidOperationException) { }
        Application.Run(new MainForm());
    }
}

'@
    Add-Type -TypeDefinition $code -ReferencedAssemblies System, System.Core, System.Windows.Forms, System.Drawing
    [Launcher]::Run()
}
catch {
    [void][Windows.Forms.MessageBox]::Show("$_", 'A number guessing game could not start')
}
