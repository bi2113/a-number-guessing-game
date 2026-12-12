using System;
using System.Drawing;
using System.Text.RegularExpressions;
using System.Windows.Forms;

class NumberFinder : Form
{
    int[] guesses; int shown, total, target, max;
    readonly Timer timer = new Timer { Interval = 30 };
    readonly Random rng = new Random();
    readonly Label big, msg; readonly TextBox box; readonly Button find; readonly ListView list;

    T Add<T>(int x, int y, int w, int h, string text) where T : Control, new()
    {
        T c = new T(); c.SetBounds(x, y, w, h); c.Text = text; Controls.Add(c); return c;
    }

    NumberFinder()
    {
        Text = "A number guessing game";
        ClientSize = new Size(540, 340);
        StartPosition = FormStartPosition.CenterScreen;
        FormBorderStyle = FormBorderStyle.FixedSingle;
        MaximizeBox = false;
        BackColor = Color.White;
        Font = new Font("Segoe UI", 10);

        Button clear = Add<Button>(12, 12, 70, 28, "Clear");
        big = Add<Label>(12, 100, 290, 60, "-");
        big.Font = new Font("Segoe UI", 28, FontStyle.Bold);
        big.TextAlign = ContentAlignment.MiddleCenter;
        msg = Add<Label>(12, 165, 290, 50, "Type a number (0 - 1,000,000)");
        msg.TextAlign = ContentAlignment.TopCenter;
        box = Add<TextBox>(12, 302, 200, 26, "");
        find = Add<Button>(220, 300, 82, 29, "Find");
        AcceptButton = find;

        list = Add<ListView>(314, 12, 214, 316, "");
        list.View = View.Details;
        list.FullRowSelect = true;
        list.HeaderStyle = ColumnHeaderStyle.Nonclickable;
        list.Columns.Add("Try", 90);
        list.Columns.Add("Guess", 95);
        list.VirtualMode = true;
        list.RetrieveVirtualItem += (s, e) =>
        {
            var item = new ListViewItem((e.ItemIndex + 1).ToString("N0"));
            item.SubItems.Add(guesses[e.ItemIndex].ToString("N0"));
            if (guesses[e.ItemIndex] == target) item.BackColor = Color.LightGreen;
            e.Item = item;
        };

        timer.Tick += (s, e) =>
        {
            shown = Math.Min(total, shown + (total + 149) / 150);
            list.VirtualListSize = shown;
            list.EnsureVisible(shown - 1);
            big.Text = guesses[shown - 1].ToString("N0");
            if (shown == total)
                Stop(string.Format("Found in {0:N0} tries (range 0 - {1:N0})", total, max));
        };

        find.Click += (s, e) => Find();
        clear.Click += (s, e) =>
        {
            Stop("Type a number (0 - 1,000,000)");
            list.VirtualListSize = 0;
            box.Clear();
            big.Text = "-";
        };
        Shown += (s, e) => box.Focus();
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

    void Find()
    {
        if (timer.Enabled) { Stop(string.Format("Stopped after {0:N0} tries", shown)); return; }

        string text = box.Text.Trim();
        if (Regex.IsMatch(text, @"^\d{1,3}([.,]\d{3})+$")) text = Regex.Replace(text, "[.,]", "");
        int n;
        if (!Regex.IsMatch(text, @"^\d{1,7}$") || (n = int.Parse(text)) > 1000000)
        {
            msg.Text = "Type a whole number from 0 to 1,000,000.";
            return;
        }

        list.VirtualListSize = 0;
        target = n;
        max = Math.Max(100, (n + 99) / 100 * 100);   // automatic range

        // Random guesses without repeats, until the number comes up
        guesses = new int[max + 1];
        for (int k = 0; k <= max; k++) guesses[k] = k;
        int i = 0, guess;
        do
        {
            int j = rng.Next(i, guesses.Length);
            guess = guesses[j];
            guesses[j] = guesses[i];
            guesses[i++] = guess;
        } while (guess != n);

        total = i;
        shown = 0;
        msg.Text = string.Format("Searching 0 - {0:N0}...", max);
        find.Text = "Stop";
        box.Enabled = false;
        timer.Start();
    }


    [STAThread]
    static void Main()
    {
        Application.EnableVisualStyles();
        Application.Run(new NumberFinder());
    }
}
