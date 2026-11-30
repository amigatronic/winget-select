<#
.SYNOPSIS
    Interactive selective upgrade for winget (checkbox GUI, silent install).

.DESCRIPTION
    Lists every package reported by "winget upgrade", shows them in a window with
    checkboxes and upgrades only the ones you select, silently and without
    confirmation prompts. Table parsing is based on the column layout, so it works
    with any Windows display language.

.NOTES
    Version : 1.1.0
    Requires: Windows 10/11, winget (App Installer), Windows PowerShell 5.1 or 7+
    License : MIT
#>

# Relaunch as administrator (single UAC prompt, avoids per-package prompts)
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Start-Process powershell.exe -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
    return
}

[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

# Make sure winget is available
if (-not (Get-Command winget.exe -ErrorAction SilentlyContinue)) {
    Write-Host 'winget was not found. Install App Installer from the Microsoft Store.' -ForegroundColor Red
    Read-Host 'Press Enter to exit'
    return
}

Write-Host 'Checking for upgrades...' -ForegroundColor Cyan
$lines = winget upgrade --include-unknown --accept-source-agreements | Out-String -Stream
$lines = $lines | ForEach-Object { if ($_ -like "*`r*") { ($_ -split "`r")[-1] } else { $_ } }

# Language-independent parsing: find the dashes line, derive columns from the header layout
$sepIndex = -1
for ($i = 0; $i -lt $lines.Count; $i++) {
    if ($lines[$i] -match '^-{5,}\s*$') { $sepIndex = $i; break }
}
if ($sepIndex -lt 1) {
    Write-Host 'No upgradable packages found.' -ForegroundColor Yellow
    Read-Host 'Press Enter to exit'
    return
}

# Columns are separated by 2+ spaces in the header: Name, Id, Version, Available, [Source]
$cols = [regex]::Matches($lines[$sepIndex - 1], '\S+(?: \S+)*') | ForEach-Object { $_.Index }
if ($cols.Count -lt 4) {
    Write-Host "Unexpected header: $($lines[$sepIndex - 1])" -ForegroundColor Red
    Read-Host 'Press Enter to exit'
    return
}

function Get-Cell([string]$line, [int]$n) {
    $start = $cols[$n]
    if ($line.Length -le $start) { return '' }
    $end = if ($n + 1 -lt $cols.Count) { [Math]::Min($cols[$n + 1], $line.Length) } else { $line.Length }
    return $line.Substring($start, $end - $start).Trim()
}

$packages = New-Object System.Collections.ArrayList
for ($i = $sepIndex + 1; $i -lt $lines.Count; $i++) {
    $line = $lines[$i]
    if ([string]::IsNullOrWhiteSpace($line)) { break }
    if ($line.Length -le $cols[3]) { break }   # footer line (count of upgrades)
    $id = Get-Cell $line 1
    if ([string]::IsNullOrWhiteSpace($id)) { continue }
    [void]$packages.Add([pscustomobject]@{
        Name      = Get-Cell $line 0
        Id        = $id
        Version   = Get-Cell $line 2
        Available = Get-Cell $line 3
    })
}
if ($packages.Count -eq 0) {
    Write-Host 'No upgradable packages found.' -ForegroundColor Yellow
    Read-Host 'Press Enter to exit'
    return
}

# --- GUI with checkboxes ---
$form = New-Object System.Windows.Forms.Form
$form.Text = 'Select packages to upgrade'
$form.StartPosition = 'CenterScreen'
$form.ClientSize = New-Object System.Drawing.Size(600, 400)

$grid = New-Object System.Windows.Forms.DataGridView
$grid.Dock = 'Fill'
$grid.AllowUserToAddRows = $false
$grid.AllowUserToResizeRows = $false
$grid.RowHeadersVisible = $false
$grid.SelectionMode = 'FullRowSelect'
$grid.AutoSizeColumnsMode = 'AllCells'

$chk = New-Object System.Windows.Forms.DataGridViewCheckBoxColumn
$chk.HeaderText = ''
[void]$grid.Columns.Add($chk)
foreach ($h in 'Name', 'Id', 'Version', 'Available') {
    $c = New-Object System.Windows.Forms.DataGridViewTextBoxColumn
    $c.HeaderText = $h
    $c.ReadOnly = $true
    $c.SortMode = 'Automatic'
    [void]$grid.Columns.Add($c)
}
foreach ($p in $packages) {
    [void]$grid.Rows.Add($false, $p.Name, $p.Id, $p.Version, $p.Available)
}

$panel = New-Object System.Windows.Forms.FlowLayoutPanel
$panel.Dock = 'Bottom'
$panel.Height = 45
$panel.FlowDirection = 'RightToLeft'

$btnCancel = New-Object System.Windows.Forms.Button
$btnCancel.Text = 'Cancel'
$btnCancel.Width = 80
$btnCancel.DialogResult = 'Cancel'
$btnOk = New-Object System.Windows.Forms.Button
$btnOk.Text = 'Upgrade selected'
$btnOk.Width = 130
$btnOk.DialogResult = 'OK'
$btnNone = New-Object System.Windows.Forms.Button
$btnNone.Text = 'Select none'
$btnNone.Add_Click({ foreach ($r in $grid.Rows) { $r.Cells[0].Value = $false } })
$btnAll = New-Object System.Windows.Forms.Button
$btnAll.Text = 'Select all'
$btnAll.Add_Click({ foreach ($r in $grid.Rows) { $r.Cells[0].Value = $true } })
$panel.Controls.AddRange(@($btnCancel, $btnOk, $btnNone, $btnAll))

$form.Controls.Add($grid)
$form.Controls.Add($panel)
$form.AcceptButton = $btnOk
$form.CancelButton = $btnCancel

# Resize the window to fit the grid content once columns have been measured
$form.Add_Shown({
    $grid.AutoResizeColumns([System.Windows.Forms.DataGridViewAutoSizeColumnsMode]::AllCells)
    $contentW = 0
    foreach ($col in $grid.Columns) { $contentW += $col.Width }
    $contentH = $grid.ColumnHeadersHeight
    foreach ($row in $grid.Rows) { $contentH += $row.Height }

    $wa = [System.Windows.Forms.Screen]::FromControl($form).WorkingArea
    $w = [Math]::Max(520, $contentW + 25)                      # 520: room for the four buttons
    $h = [Math]::Max(150, $contentH + $panel.Height + 10)
    $w = [Math]::Min($w, $wa.Width - 40)
    $h = [Math]::Min($h, $wa.Height - 80)
    $form.ClientSize = New-Object System.Drawing.Size($w, $h)
    $form.Location = New-Object System.Drawing.Point(
        ($wa.Left + [int](($wa.Width - $form.Width) / 2)),
        ($wa.Top + [int](($wa.Height - $form.Height) / 2)))
})

$dialogResult = $form.ShowDialog()
$grid.EndEdit()
if ($dialogResult -ne 'OK') { $form.Dispose(); return }

$selected = foreach ($r in $grid.Rows) {
    if ($r.Cells[0].Value -eq $true) { [pscustomobject]@{ Name = $r.Cells[1].Value; Id = $r.Cells[2].Value } }
}
$form.Dispose()
if (-not $selected) { Write-Host 'Nothing selected.' -ForegroundColor Yellow; return }

# --- Silent upgrade, no confirmations (live output, per-package result) ---
$succeeded = New-Object System.Collections.ArrayList
$failed = New-Object System.Collections.ArrayList
foreach ($pkg in $selected) {
    Write-Host "`nUpgrading $($pkg.Name) ($($pkg.Id))..." -ForegroundColor Cyan
    winget upgrade --id $pkg.Id --exact --silent --disable-interactivity --accept-package-agreements --accept-source-agreements
    $code = $LASTEXITCODE
    if ($code -eq 0) {
        [void]$succeeded.Add($pkg)
    } else {
        [void]$failed.Add([pscustomobject]@{ Name = $pkg.Name; Id = $pkg.Id; ExitCode = $code })
        Write-Host "Upgrade failed with exit code $code." -ForegroundColor Red
    }
}

Write-Host "`n$($succeeded.Count) upgrade(s) completed." -ForegroundColor Green
if ($failed.Count -gt 0) {
    Write-Host "$($failed.Count) upgrade(s) failed:" -ForegroundColor Red
    foreach ($f in $failed) {
        Write-Host "- $($f.Name) [$($f.Id), exit code $($f.ExitCode)]" -ForegroundColor Red
    }
}
Read-Host "`nPress Enter to exit"
