<# :
@echo off
set "SELF=%~f0"
start "" powershell -NoProfile -STA -WindowStyle Hidden -Command "iex (Get-Content -LiteralPath $env:SELF -Raw)"
exit /b
#>

Add-Type -AssemblyName System.Windows.Forms, System.Drawing
[Windows.Forms.Application]::EnableVisualStyles()

$s = @{ guesses = $null; shown = 0; total = 0; target = 0; max = 0 }

function New-Control($type, $x, $y, $w, $h, $text) {
    $c = New-Object "System.Windows.Forms.$type"
    $c.SetBounds($x, $y, $w, $h)
    $c.Text = $text
    $form.Controls.Add($c)
    return $c
}

$form = New-Object Windows.Forms.Form
$form.Text = 'A number guessing game'
$form.ClientSize = New-Object Drawing.Size(540, 340)
$form.StartPosition = 'CenterScreen'
$form.FormBorderStyle = 'FixedSingle'
$form.MaximizeBox = $false
$form.BackColor = [Drawing.Color]::White
$form.Font = New-Object Drawing.Font('Segoe UI', 10)

$clear = New-Control Button 12 12 70 28 'Clear'
$big = New-Control Label 12 100 290 60 '-'
$big.Font = New-Object Drawing.Font('Segoe UI', 28, [Drawing.FontStyle]::Bold)
$big.TextAlign = 'MiddleCenter'
$msg = New-Control Label 12 165 290 50 'Type a number (0 - 1,000,000)'
$msg.TextAlign = 'TopCenter'
$box = New-Control TextBox 12 302 200 26 ''
$find = New-Control Button 220 300 82 29 'Find'
$form.AcceptButton = $find

$list = New-Control ListView 314 12 214 316 ''
$list.View = 'Details'
$list.FullRowSelect = $true
$list.HeaderStyle = 'Nonclickable'
[void]$list.Columns.Add('Try', 90)
[void]$list.Columns.Add('Guess', 95)
$list.VirtualMode = $true
$list.add_RetrieveVirtualItem({
    param($sender, $e)
    $i = $e.ItemIndex
    $item = New-Object Windows.Forms.ListViewItem(('{0:N0}' -f ($i + 1)))
    [void]$item.SubItems.Add(('{0:N0}' -f $s.guesses[$i]))
    if ($s.guesses[$i] -eq $s.target) { $item.BackColor = [Drawing.Color]::LightGreen }
    $e.Item = $item
})

$timer = New-Object Windows.Forms.Timer
$timer.Interval = 30

function Stop-Search($text) {
    $timer.Stop()
    $find.Text = 'Find'
    $box.Enabled = $true
    $msg.Text = $text
    $box.Focus()
    $box.SelectAll()
}

$timer.add_Tick({
    $step = [int][Math]::Ceiling($s.total / 150)
    $s.shown = [Math]::Min($s.total, $s.shown + $step)
    $list.VirtualListSize = $s.shown
    $list.EnsureVisible($s.shown - 1)
    $big.Text = '{0:N0}' -f $s.guesses[$s.shown - 1]
    if ($s.shown -eq $s.total) {
        Stop-Search ('Found in {0:N0} tries (range 0 - {1:N0})' -f $s.total, $s.max)
    }
})

$find.add_Click({
    if ($timer.Enabled) {
        Stop-Search ('Stopped after {0:N0} tries' -f $s.shown)
        return
    }
    $text = $box.Text.Trim()
    if ($text -match '^\d{1,3}([.,]\d{3})+$') { $text = $text -replace '[.,]', '' }
    if ($text -notmatch '^\d{1,7}$' -or [int]$text -gt 1000000) {
        $msg.Text = 'Type a whole number from 0 to 1,000,000.'
        return
    }

    # Range is automatic: round up to the next hundred (115 -> 200, 254 -> 300)
    $n = [int]$text
    $max = [int][Math]::Max(100, [Math]::Ceiling($n / 100) * 100)

    $list.VirtualListSize = 0
    $msg.Text = 'Searching...'
    $form.Refresh()

    # Random guesses without repeats, until the number comes up
    $pool = [int[]](0..$max)
    $rng = New-Object Random
    $i = 0
    do {
        $j = $rng.Next($i, $pool.Length)
        $guess = $pool[$j]
        $pool[$j] = $pool[$i]
        $pool[$i] = $guess
        $i++
    } while ($guess -ne $n)

    $s.guesses = $pool
    $s.total = $i
    $s.shown = 0
    $s.target = $n
    $s.max = $max
    $msg.Text = 'Searching 0 - {0:N0}...' -f $max
    $find.Text = 'Stop'
    $box.Enabled = $false
    $timer.Start()
})

$clear.add_Click({
    Stop-Search 'Type a number (0 - 1,000,000)'
    $list.VirtualListSize = 0
    $box.Clear()
    $big.Text = '-'
})

$form.add_Shown({ $box.Focus() })
[void]$form.ShowDialog()
