#requires -Version 7.5
param([switch]$Undo, [switch]$SkipFonts)
$ErrorActionPreference = 'Stop'
if (!$IsWindows) { throw 'Windows required' }
$root = "$env:LOCALAPPDATA\TerminalSetup"
$state = "$root\active.json"
$fontDir = "$env:LOCALAPPDATA\Microsoft\Windows\Fonts"
$reg = 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts'
$machine = $reg.Replace('HKCU:', 'HKLM:')
function HashOf($path) {
    if (Test-Path -LiteralPath $path) { (Get-FileHash -LiteralPath $path).Hash }
}
function FontValue($key,$name) {
    if (Test-Path $key) { (Get-Item $key).GetValue($name) }
}
function NotifyFonts {
    $result = [UIntPtr]::Zero
    [void][TerminalFonts]::SendMessageTimeout([intptr]65535,29,0,0,2,500,[ref]$result)
}
if (!$SkipFonts -or $Undo) {
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class TerminalFonts {
 [DllImport("gdi32.dll",CharSet=CharSet.Unicode)] public static extern int AddFontResource(string path);
 [DllImport("gdi32.dll",CharSet=CharSet.Unicode)] public static extern bool RemoveFontResource(string path);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern IntPtr SendMessageTimeout(IntPtr w,uint m,IntPtr p,IntPtr l,uint flags,uint ms,out UIntPtr result);
}
'@
}
function Restore($plan) {
    foreach ($f in $plan.files) {
        $current = HashOf $f.path
        if ($current -ne $f.after -and $current -ne $f.before) { throw "Changed since install: $($f.path). Backups: $($plan.folder)" }
        if ($f.before -and (HashOf $f.copy) -ne $f.before) { throw "Invalid backup: $($f.copy)" }
    }
    foreach ($f in $plan.fonts) {
        $value = FontValue $reg $f.name
        if (($value -and $value -ne $f.path) -or ((Test-Path $f.path) -and (HashOf $f.path) -ne $f.hash)) { throw "Font changed: $($f.path)" }
    }
    foreach ($f in $plan.files) {
        if ($f.before) { [IO.File]::Copy($f.copy,$f.path,$true) }
        elseif (Test-Path -LiteralPath $f.path) { Remove-Item -LiteralPath $f.path }
    }
    foreach ($f in $plan.fonts) {
        if (FontValue $reg $f.name) { Remove-ItemProperty $reg -Name $f.name }
        if (Test-Path $f.path) {
            [void][TerminalFonts]::RemoveFontResource($f.path)
            Remove-Item -LiteralPath $f.path
        }
    }
    if ($plan.fonts.Count) { NotifyFonts }
    Remove-Item -LiteralPath $state
    "Restored. Backups: $($plan.folder)"
}
if (Test-Path $state) {
    $saved = Get-Content -Raw $state | ConvertFrom-Json -AsHashtable -DateKind String
    if ($Undo) { Restore $saved; return }
    "Already installed. Use -Undo before reinstalling. Backups: $($saved.folder)"
    return
}
if ($Undo) { 'No active installation'; return }
$folder = "$root\$(Get-Date -Format yyyyMMdd-HHmmss-fff)"
$plan = @{folder=$folder; files=@(); fonts=@()}
[void][IO.Directory]::CreateDirectory($folder)
function Prepare($path,$text) {
    $n = $plan.files.Count
    $copy = "$folder\$n.bak"
    $stage = "$folder\$n.new"
    $before = HashOf $path
    if ($before) { [IO.File]::Copy($path,$copy) }
    [IO.File]::WriteAllText($stage,$text)
    $plan.files += @{path=$path;copy=$copy;stage=$stage;before=$before;after=(HashOf $stage)}
}
$profilePath = $PROFILE.CurrentUserCurrentHost
$old = if (Test-Path -LiteralPath $profilePath) { [IO.File]::ReadAllText($profilePath) } else { '' }
$colors = [IO.File]::ReadAllText("$PSScriptRoot\colors.ps1").TrimEnd()
if (!$old.Replace("`r`n","`n").Contains($colors.Replace("`r`n","`n"))) {
    if ($old -match 'Tokyo Night: PowerShell|# SIG # Begin signature block') { throw "Review existing profile: $profilePath" }
    $new = "$old`r`n`r`n$colors`r`n"
    [void][scriptblock]::Create($new)
    Prepare $profilePath $new
}
$scheme = @{
    name='Night Owl - Terminal Setup';background='#011627';foreground='#D6DEEB'
    cursorColor='#80A4C2';selectionBackground='#1D3B53'
    black='#011627';red='#F7768E';green='#9ECE6A';yellow='#E0AF68'
    blue='#7AA2F7';purple='#BB9AF7';cyan='#7DCFFF';white='#C0CAF5'
    brightBlack='#7982A9';brightRed='#FF5555';brightGreen='#C3E88D';brightYellow='#FFCB8B'
    brightBlue='#82AAFF';brightPurple='#C792EA';brightCyan='#89DDFF';brightWhite='#FFFFFF'
}
foreach ($suffix in '','Preview') {
    $path = "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminal${suffix}_8wekyb3d8bbwe\LocalState\settings.json"
    if (!(Test-Path $path)) { continue }
    $json = Get-Content -Raw $path | ConvertFrom-Json -AsHashtable -DateKind String
    $targets = @($json.profiles.list | Where-Object { $_.guid -eq '{574e775e-4f2a-5b96-ac1e-a2962a402336}' -or $_.source -eq 'Windows.Terminal.PowershellCore' })
    if (!$targets.Count) { Write-Warning "No PowerShell 7 profile: $path"; continue }
    $json.schemes = @($json.schemes | Where-Object { $_ -and $_.name -ne $scheme.name }) + @($scheme)
    foreach ($p in $targets) {
        $p.colorScheme = $scheme.name
        $p.font ??= @{}
        $p.font.face = 'JetBrains Mono'
        $p.font.size = 11
        $p.font.cellHeight = '1.3'
    }
    Prepare $path ($json | ConvertTo-Json -Depth 100 -WarningAction Stop)
}
if (!$SkipFonts) {
    foreach ($style in 'Regular','Bold','Italic','BoldItalic') {
        $name = 'JetBrains Mono' + (@{Regular='';Bold=' Bold';Italic=' Italic';BoldItalic=' Bold Italic'}[$style]) + ' (TrueType)'
        $file = "JetBrainsMono-$style.ttf"
        $src = "$PSScriptRoot\fonts\$file"
        if ((FontValue $machine $name) -or (FontValue $reg $name)) { continue }
        if (Test-Path "$fontDir\$file") { throw "Existing file: $fontDir\$file" }
        $plan.fonts += @{name=$name;path="$fontDir\$file";src=$src;hash=(Get-FileHash $src).Hash}
    }
}
$plan | ConvertTo-Json -Depth 8 | Set-Content $state
try {
    if ($plan.fonts.Count) {
        [void][IO.Directory]::CreateDirectory($fontDir)
        if (!(Test-Path $reg)) { [void](New-Item $reg) }
        foreach ($f in $plan.fonts) {
            [IO.File]::Copy($f.src,$f.path)
            if (![TerminalFonts]::AddFontResource($f.path)) { throw "Cannot register $($f.path)" }
            [void](New-ItemProperty $reg -Name $f.name -Value $f.path -PropertyType String)
        }
        NotifyFonts
    }
    foreach ($f in $plan.files) {
        if ((HashOf $f.path) -ne $f.before) { throw "File changed: $($f.path)" }
        [void][IO.Directory]::CreateDirectory((Split-Path $f.path))
        [IO.File]::Copy($f.stage,$f.path,$true)
        if ((HashOf $f.path) -ne $f.after) { throw "Write failed: $($f.path)" }
        "Updated: $($f.path)"
    }
} catch { Restore $plan; throw }
"Fonts installed: $($plan.fonts.Count). Backups: $folder"
'Restart terminals. Import Termora-Highlights-v4.json manually in Termora.'
