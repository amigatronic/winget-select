<#
.SYNOPSIS
    Interactive selective upgrade for winget (checkbox GUI, silent install).

.DESCRIPTION
    Lists every package reported by "winget upgrade", shows them in a window with
    checkboxes and upgrades only the ones you select, silently and without
    confirmation prompts. Table parsing is based on the column layout, so it works
    with any Windows display language.

.NOTES
    Version : 1.0.0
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
    [void]$packages.Add([pscustomobject]@{
        Name      = Get-Cell $line 0
        Id        = Get-Cell $line 1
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
    [void]$grid.Columns.Add($c)
}
foreach ($p in $packages) {
    [void]$grid.Rows.Add($false, $p.Name, $p.Id, $p.Version, $p.Available)
}

$panel = New-Object System.Windows.Forms.FlowLayoutPanel
$panel.Dock = 'Bottom'
$panel.Height = 45
$panel.FlowDirection = 'RightToLeft'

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
$panel.Controls.AddRange(@($btnOk, $btnNone, $btnAll))

$form.Controls.Add($grid)
$form.Controls.Add($panel)
$form.AcceptButton = $btnOk

# Resize the window to fit the grid content once columns have been measured
$form.Add_Shown({
    $grid.AutoResizeColumns([System.Windows.Forms.DataGridViewAutoSizeColumnsMode]::AllCells)
    $contentW = 0
    foreach ($col in $grid.Columns) { $contentW += $col.Width }
    $contentH = $grid.ColumnHeadersHeight
    foreach ($row in $grid.Rows) { $contentH += $row.Height }

    $wa = [System.Windows.Forms.Screen]::FromControl($form).WorkingArea
    $w = [Math]::Max(450, $contentW + 25)                      # +25: vertical scrollbar margin
    $h = [Math]::Max(150, $contentH + $panel.Height + 10)
    $w = [Math]::Min($w, $wa.Width - 40)
    $h = [Math]::Min($h, $wa.Height - 80)
    $form.ClientSize = New-Object System.Drawing.Size($w, $h)
    $form.Location = New-Object System.Drawing.Point(
        ($wa.Left + [int](($wa.Width - $form.Width) / 2)),
        ($wa.Top + [int](($wa.Height - $form.Height) / 2)))
})

if ($form.ShowDialog() -ne 'OK') { return }
$grid.EndEdit()

$selected = foreach ($r in $grid.Rows) {
    if ($r.Cells[0].Value -eq $true) { [pscustomobject]@{ Name = $r.Cells[1].Value; Id = $r.Cells[2].Value } }
}
if (-not $selected) { Write-Host 'Nothing selected.' -ForegroundColor Yellow; return }

# --- Silent upgrade, no confirmations ---
foreach ($pkg in $selected) {
    Write-Host "`nUpgrading $($pkg.Name) ($($pkg.Id))..." -ForegroundColor Cyan
    winget upgrade --id $pkg.Id --exact --silent --disable-interactivity --accept-package-agreements --accept-source-agreements
}
Write-Host "`nDone." -ForegroundColor Green
Read-Host 'Press Enter to exit'
