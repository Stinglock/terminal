# work terminal look for Windows Terminal: SpaceMono Nerd Font, "work" colour scheme,
# and an ssh tab for your box. Safe to re-run. Works in Windows PowerShell 5.1 and PowerShell 7.
#   .\setup.ps1 -SshHost dev-home -Theme crimson  # adds a "dev-home" tab that runs: ssh dev-home
# all three schemes (work, crimson, amber) are always added; -Theme picks the one for the tab
#   .\setup.ps1 -SshHost dev-home -AllProfiles    # also gives every other tab the font + colours
param(
    [string]$SshHost = "",
    [string]$TabName = "",
    [ValidateSet("work", "crimson", "amber")]
    [string]$Theme = "work",            # work box = work, dev-home = crimson, dev-vps = amber
    [string]$Font = "SpaceMono Nerd Font",
    [int]$FontSize = 11,
    [switch]$AllProfiles
)
$ErrorActionPreference = "Stop"

# 1. font (per user, no admin)
$fontDir = "$env:LOCALAPPDATA\Microsoft\Windows\Fonts"
if (-not (Get-ChildItem $fontDir -Filter "SpaceMonoNerdFont*.ttf" -ErrorAction SilentlyContinue)) {
    Write-Host "installing $Font..."
    $zip = "$env:TEMP\SpaceMono.zip"; $dir = "$env:TEMP\SpaceMono"
    Invoke-WebRequest https://github.com/ryanoasis/nerd-fonts/releases/latest/download/SpaceMono.zip -OutFile $zip
    Expand-Archive $zip $dir -Force
    New-Item -ItemType Directory -Force $fontDir | Out-Null
    Get-ChildItem $dir -Filter *.ttf | ForEach-Object {
        Copy-Item $_.FullName $fontDir -Force
        New-ItemProperty "HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts" -Name "$($_.BaseName) (TrueType)" -Value "$fontDir\$($_.Name)" -Force | Out-Null
    }
} else { Write-Host "font already installed" }

# 2. colour scheme (+ ssh tab) as a Windows Terminal fragment, so settings.json isn't touched
$schemes = @(
    [ordered]@{ name = "work"; background = "#06454E"; foreground = "#FFFFFF"; cursorColor = "#ED5316"; selectionBackground = "#04838C"
        black = "#06454E"; red = "#ED5316"; green = "#A5D6A7"; yellow = "#FFFFFF"; blue = "#FFFFFF"; purple = "#FFFFFF"; cyan = "#FFFFFF"; white = "#FFFFFF"
        brightBlack = "#66999E"; brightRed = "#ED5316"; brightGreen = "#A5D6A7"; brightYellow = "#FFFFFF"; brightBlue = "#FFFFFF"; brightPurple = "#FFFFFF"; brightCyan = "#FFFFFF"; brightWhite = "#FFFFFF" },
    [ordered]@{ name = "crimson"; background = "#16181C"; foreground = "#F2F2F2"; cursorColor = "#FF0033"; selectionBackground = "#2C3038"
        black = "#16181C"; red = "#FF0033"; green = "#5FD75F"; yellow = "#F2F2F2"; blue = "#F2F2F2"; purple = "#F2F2F2"; cyan = "#F2F2F2"; white = "#F2F2F2"
        brightBlack = "#7C828C"; brightRed = "#FF0033"; brightGreen = "#5FD75F"; brightYellow = "#F2F2F2"; brightBlue = "#F2F2F2"; brightPurple = "#F2F2F2"; brightCyan = "#F2F2F2"; brightWhite = "#F2F2F2" },
    [ordered]@{ name = "amber"; background = "#15120E"; foreground = "#F5EFE6"; cursorColor = "#FF8C1A"; selectionBackground = "#332B20"
        black = "#15120E"; red = "#FF8C1A"; green = "#5FD75F"; yellow = "#F5EFE6"; blue = "#F5EFE6"; purple = "#F5EFE6"; cyan = "#F5EFE6"; white = "#F5EFE6"
        brightBlack = "#8F8474"; brightRed = "#FF8C1A"; brightGreen = "#5FD75F"; brightYellow = "#F5EFE6"; brightBlue = "#F5EFE6"; brightPurple = "#F5EFE6"; brightCyan = "#F5EFE6"; brightWhite = "#F5EFE6" }
)
$fontObj = [ordered]@{ face = $Font; size = $FontSize; cellHeight = "1.15" }
$frag = [ordered]@{ schemes = $schemes }
if ($SshHost) {
    if (-not $TabName) { $TabName = $SshHost }
    $frag.profiles = @([ordered]@{
        name = $TabName; commandline = "ssh $SshHost"; colorScheme = $Theme; font = $fontObj
        cursorShape = "bar"; padding = "8"; tabColor = ($schemes | Where-Object { $_.name -eq $Theme }).background; startingDirectory = "%USERPROFILE%"
    })
}
$fragDir = "$env:LOCALAPPDATA\Microsoft\Windows Terminal\Fragments\work"
New-Item -ItemType Directory -Force $fragDir | Out-Null
$frag | ConvertTo-Json -Depth 10 | Set-Content "$fragDir\work.json" -Encoding UTF8
Write-Host "wrote $fragDir\work.json"

# 3. optional: font + colours for every tab (edits settings.json, backed up first)
if ($AllProfiles) {
    $paths = @(
        "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json",
        "$env:LOCALAPPDATA\Packages\Microsoft.WindowsTerminalPreview_8wekyb3d8bbwe\LocalState\settings.json",
        "$env:LOCALAPPDATA\Microsoft\Windows Terminal\settings.json"
    )
    $settings = $paths | Where-Object { Test-Path $_ } | Select-Object -First 1
    if (-not $settings) { Write-Warning "Windows Terminal settings.json not found; open Terminal once and re-run" }
    else {
        Copy-Item $settings "$settings.bak-he-$(Get-Date -Format yyyyMMdd-HHmmss)"
        $raw = (Get-Content $settings -Raw) -replace '(?m)^\s*//.*$', ''
        $json = $raw | ConvertFrom-Json
        $defaults = $json.profiles.defaults
        if (-not $defaults) { $json.profiles | Add-Member -NotePropertyName defaults -NotePropertyValue ([pscustomobject]@{}) -Force; $defaults = $json.profiles.defaults }
        $defaults | Add-Member -NotePropertyName colorScheme -NotePropertyValue $Theme -Force
        $defaults | Add-Member -NotePropertyName font -NotePropertyValue ([pscustomobject]$fontObj) -Force
        $json | ConvertTo-Json -Depth 32 | Set-Content $settings -Encoding UTF8
        Write-Host "set font + colours for all tabs in $settings (backup next to it)"
    }
}

# 4. hide ssh's "Permanently added ... to known hosts" noise
$sshCfg = "$env:USERPROFILE\.ssh\config"
if ((Test-Path $sshCfg) -and -not (Select-String -Path $sshCfg -Pattern '^\s*LogLevel' -Quiet)) {
    Copy-Item $sshCfg "$sshCfg.bak-he"
    Set-Content $sshCfg -Value ("LogLevel ERROR`r`n" + (Get-Content $sshCfg -Raw)) -Encoding ASCII
    Write-Host "added LogLevel ERROR to $sshCfg"
}

Write-Host "done. close every Windows Terminal window and reopen it."
