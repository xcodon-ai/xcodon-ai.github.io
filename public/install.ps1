# xcodon installer for Windows 10 and 11.
#
#   irm https://xcodon.ai/install.ps1 | iex
#
# With options:
#   & ([scriptblock]::Create((irm https://xcodon.ai/install.ps1))) -Wheel C:\path\xcodon-X.Y.Z-py3-none-any.whl
#   powershell -ExecutionPolicy Bypass -File install.ps1 -Wheel .\xcodon-X.Y.Z-py3-none-any.whl
#
# xcodon runs inside WSL2 (Windows Subsystem for Linux). This script turns WSL on and installs
# Ubuntu when they are missing, runs install.sh inside Ubuntu, and adds xcodon to the Start menu.
# It is safe to run again: each run goes on from what is already there, and upgrades xcodon.
#
# Options (each also reads the environment variable in brackets):
#   -Version V      install xcodon V, default the latest                    [XCODON_VERSION]
#   -Wheel PATH     install this wheel (a file or a URL)                    [XCODON_WHEEL]
#   -Distro NAME    use this WSL system, default Ubuntu                     [XCODON_DISTRO]
#   -NoLauncher     no Start menu entry
#   -Check          report what this computer has; change nothing
#   -Uninstall      remove xcodon and its Start menu entry (WSL, Ubuntu and projects are kept)
#
# $env:GITHUB_TOKEN is passed on to install.sh, which needs it while the repository is private.
#
# Keep this file plain ASCII: Windows PowerShell 5.1 misreads anything else.
param(
    [string]$Version = $env:XCODON_VERSION,
    [string]$Wheel = $env:XCODON_WHEEL,
    [string]$Distro = $env:XCODON_DISTRO,
    [switch]$NoLauncher,
    [switch]$Check,
    [switch]$Uninstall
)

$XcodonInstallUrl = 'https://xcodon.ai/install.sh'
$XcodonMark = 'Written by the xcodon installer'
$XcodonRerun = 'Then run this installer again. It goes on from here.'

function Write-Step([string]$Text) { Write-Host ''; Write-Host "==> $Text" -ForegroundColor Cyan }

# ---------------------------------------------------------------------------------------------
# This computer
# ---------------------------------------------------------------------------------------------

function Get-WindowsBuild { [Environment]::OSVersion.Version.Build }

function Get-WslPath {
    # A 32-bit PowerShell sees another System32, which has no wsl.exe.
    $dir = 'System32'
    if ([Environment]::Is64BitOperatingSystem -and -not [Environment]::Is64BitProcess) { $dir = 'Sysnative' }
    Join-Path (Join-Path $env:SystemRoot $dir) 'wsl.exe'
}

function Test-VmPlatformOff {
    # Readable without administrator rights. InstallState: 1 on, 2 off.
    try {
        $f = Get-CimInstance -ClassName Win32_OptionalFeature -Filter "Name='VirtualMachinePlatform'" -ErrorAction Stop
        return ($null -ne $f -and $f.InstallState -eq 2)
    } catch { return $false }
}

# ---------------------------------------------------------------------------------------------
# Running wsl.exe
# ---------------------------------------------------------------------------------------------

function Join-Arguments([string[]]$Items) {
    # Start-Process joins its arguments with spaces and does not quote them.
    ($Items | ForEach-Object { if ($_ -match '\s') { '"' + $_ + '"' } else { $_ } }) -join ' '
}

function Read-Wsl([string[]]$Items) {
    # Runs wsl.exe and returns its output as lines. $LASTEXITCODE holds the result.
    $ErrorActionPreference = 'Continue'  # 5.1 turns redirected error output into exceptions
    $out = & (Get-WslPath) @Items 2>$null
    # Older versions print UTF-16, which arrives with a zero after each letter.
    @($out | ForEach-Object { ("$_" -replace "`0", '').TrimEnd() } | Where-Object { $_ })
}

function Invoke-Wsl([string[]]$Items, [string]$Folder) {
    # Runs wsl.exe in this window, so the user sees it and can type. Returns the exit code.
    # WSL opens the Windows folder $Folder as the Linux working directory, so no path has to be
    # translated. Not Start-Process -Wait: that also waits for WSL's own background processes.
    $start = @{
        FilePath = (Get-WslPath); ArgumentList = (Join-Arguments $Items)
        NoNewWindow = $true; PassThru = $true
    }
    if ($Folder) { $start.WorkingDirectory = $Folder }
    $p = Start-Process @start
    $null = $p.Handle  # without this, Windows PowerShell loses the exit code
    $p.WaitForExit()
    $p.ExitCode
}

function Test-WslOn {
    if (Test-VmPlatformOff) { return $false }
    $null = Read-Wsl @('--status')
    if ($LASTEXITCODE -eq 0) { return $true }
    @(Get-Distros).Count -gt 0  # early Windows 10 versions have no --status
}

function Get-Distros {
    # `wsl -l -v` rows: "* Ubuntu   Running   2". The heading is translated; the rows are not
    # needed beyond the star, the name and the last number.
    foreach ($line in (Read-Wsl @('-l', '-v'))) {
        if ($line -match '^\s*(\*?)\s*(\S.*?)\s{2,}\S.*?\s+([12])$') {
            [pscustomobject]@{ Name = $Matches[2]; Default = ($Matches[1] -eq '*'); Version = [int]$Matches[3] }
        }
    }
}

function Select-Distro([string]$Wanted) {
    $all = @(Get-Distros)
    if ($Wanted) { return $all | Where-Object { $_.Name -eq $Wanted } | Select-Object -First 1 }
    # Several Ubuntu systems: WSL 2 before WSL 1, then the one WSL opens by default.
    $all | Where-Object { $_.Name -like 'Ubuntu*' } |
        Sort-Object @{ Expression = 'Version'; Descending = $true }, @{ Expression = 'Default'; Descending = $true } |
        Select-Object -First 1
}

# ---------------------------------------------------------------------------------------------
# Setting up WSL and Ubuntu
# ---------------------------------------------------------------------------------------------

function Start-Elevated([string]$File, [string]$Arguments) {
    $p = Start-Process -FilePath $File -ArgumentList $Arguments -Verb RunAs -PassThru
    $null = $p.Handle
    $p.WaitForExit()
    $p.ExitCode
}

function Enable-Wsl {
    # Only WSL itself is installed as administrator. Ubuntu belongs to one Windows user, and the
    # administrator who approves this may be somebody else.
    Write-Step 'Turning on WSL (Windows asks for administrator approval)'
    $manual = "Open PowerShell as administrator and run:  wsl --install --no-distribution`n" +
        "Then restart Windows. $XcodonRerun"
    try { $code = Start-Elevated (Get-WslPath) '--install --no-distribution' }
    catch { throw "WSL was not turned on: $($_.Exception.Message)`n$manual" }
    if (@(0, 1641, 3010) -notcontains $code) {  # 1641 and 3010: done, restart needed
        throw "WSL could not be turned on (exit code $code).`n$manual"
    }
    Write-Host ''
    Write-Host 'WSL is on. Restart Windows now.' -ForegroundColor Yellow
    Write-Host $XcodonRerun
}

function Install-Ubuntu {
    Write-Step 'Installing Ubuntu'
    Write-Host 'Ubuntu asks you to choose a user name and a password.'
    Write-Host 'When you then see a line that ends in $, type  exit  and press Enter.' -ForegroundColor Yellow
    $code = Invoke-Wsl @('--install', '-d', 'Ubuntu')
    # Older versions of WSL set Ubuntu up in a window of its own and return at once.
    for ($i = 0; $i -lt 5; $i++) {
        $found = Select-Distro 'Ubuntu'
        if ($found -or $code -ne 0) { break }
        $null = Read-Host 'Finish in the Ubuntu window, then press Enter here'
    }
    if (-not $found) {
        throw ("Ubuntu could not be installed (exit code $code).`n" +
            "- If you have not restarted Windows since WSL was turned on, restart it now.`n" +
            "- If the message above names virtualization, turn it on in the computer's BIOS or UEFI settings.`n" +
            "- On a managed computer, your IT group may have to allow WSL.`n$XcodonRerun")
    }
    if ((Get-LinuxUserId $found.Name) -eq '0') {  # set-up has not asked for a user yet
        $null = Invoke-Wsl @('-d', $found.Name)
    }
    $found
}

function Get-LinuxUserId([string]$Name) { "$(Read-Wsl @('-d', $Name, '-e', 'id', '-u'))".Trim() }

# ---------------------------------------------------------------------------------------------
# install.sh
# ---------------------------------------------------------------------------------------------

function Get-File([string]$Url, [string]$Path) {
    $ProgressPreference = 'SilentlyContinue'  # the progress bar makes 5.1 downloads very slow
    try { Invoke-WebRequest -UseBasicParsing -Uri $Url -OutFile $Path }
    catch { throw "Could not download $Url`n$($_.Exception.Message)" }
}

function Copy-InstallFiles([string]$Folder, [string]$WheelSource, [string]$ScriptFolder) {
    # Puts install.sh, and the wheel if one was given, into $Folder. Returns the wheel's name.
    $sh = Join-Path $Folder 'install.sh'
    $beside = $null
    if ($ScriptFolder) { $beside = Join-Path $ScriptFolder 'install.sh' }
    if ($beside -and (Test-Path -LiteralPath $beside)) { Copy-Item -LiteralPath $beside -Destination $sh }
    else { Get-File $XcodonInstallUrl $sh }
    # A Git checkout on Windows may have changed the line ends, and bash cannot run those.
    $text = [IO.File]::ReadAllText($sh) -replace "`r`n", "`n"
    if (-not $text.StartsWith('#!')) { throw "$XcodonInstallUrl did not return the installer (a proxy or sign-in page?)." }
    [IO.File]::WriteAllText($sh, $text, (New-Object Text.UTF8Encoding $false))

    if (-not $WheelSource) { return '' }
    if ($WheelSource -match '^https?://') {
        $name = ([Uri]$WheelSource).Segments[-1]
        Get-File $WheelSource (Join-Path $Folder $name)
    } else {
        $name = Split-Path -Leaf $WheelSource
        Copy-Item -LiteralPath $WheelSource -Destination (Join-Path $Folder $name)
    }
    $name
}

function Invoke-InstallSh([string]$Name, [string[]]$Options, [string]$Folder) {
    Invoke-Wsl (@('-d', $Name, '-e', 'bash', './install.sh') + $Options) $Folder
}

# ---------------------------------------------------------------------------------------------
# Start menu
# ---------------------------------------------------------------------------------------------

function Get-ShortcutPath { Join-Path ([Environment]::GetFolderPath('Programs')) 'xcodon.lnk' }
function Get-IconFolder { Join-Path $env:LOCALAPPDATA 'xcodon' }
function Get-Shortcut([string]$Path) { (New-Object -ComObject WScript.Shell).CreateShortcut($Path) }

function ConvertTo-Ico([string]$Png, [string]$Ico) {
    # An .ico file may hold a PNG as it is, after a 22-byte header.
    [byte[]]$image = [IO.File]::ReadAllBytes($Png)
    $width = $image[18] * 256 + $image[19]
    $height = $image[22] * 256 + $image[23]
    if ($width -gt 256 -or $height -gt 256) { throw 'icon too large' }
    [byte[]]$header = @(0, 0, 1, 0, 1, 0, ($width % 256), ($height % 256), 0, 0, 1, 0, 32, 0) +
        [BitConverter]::GetBytes([int]$image.Length) + [BitConverter]::GetBytes([int]22)
    [IO.File]::WriteAllBytes($Ico, [byte[]]($header + $image))
}

function Copy-Icon([string]$Name, [string]$LinuxFile) {
    # Returns the icon's path, or '' when there is none: the entry then has the default icon.
    try {
        $folder = Get-IconFolder
        $null = New-Item -ItemType Directory -Force -Path $folder
        $png = Join-Path $folder 'xcodon.png'
        if ((Invoke-Wsl @('-d', $Name, '-e', 'cp', $LinuxFile, './xcodon.png') $folder) -ne 0) { return '' }
        $ico = Join-Path $folder 'xcodon.ico'
        ConvertTo-Ico $png $ico
        Remove-Item -LiteralPath $png
        $ico
    } catch { '' }
}

function Add-StartMenuEntry([string]$Name) {
    $dir = "$(Read-Wsl @('-d', $Name, '-e', 'printenv', 'HOME'))".Trim() + '/.xcodon'
    $null = Read-Wsl @('-d', $Name, '-e', 'test', '-x', "$dir/xcodon-web")
    if ($LASTEXITCODE -ne 0) { return $false }
    $path = Get-ShortcutPath
    $link = Get-Shortcut $path
    if ((Test-Path -LiteralPath $path) -and $link.Description -notlike "$XcodonMark*") {
        Write-Warning "$path exists and was not made by this installer; leaving it alone"
        return $false
    }
    $link.TargetPath = Get-WslPath
    $link.Arguments = Join-Arguments @('-d', $Name, '-e', "$dir/xcodon-web")
    $link.Description = "$XcodonMark. Opens the xcodon web UI."
    $icon = Copy-Icon $Name "$dir/launcher-icon.png"
    if ($icon) { $link.IconLocation = "$icon,0" }
    $link.Save()
    $true
}

function Remove-StartMenuEntry {
    $path = Get-ShortcutPath
    if ((Test-Path -LiteralPath $path) -and (Get-Shortcut $path).Description -like "$XcodonMark*") {
        Remove-Item -LiteralPath $path
    }
    foreach ($file in 'xcodon.ico', 'xcodon.png') {
        $file = Join-Path (Get-IconFolder) $file
        if (Test-Path -LiteralPath $file) { Remove-Item -LiteralPath $file }
    }
}

# ---------------------------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------------------------

function Install-Xcodon {
    param([string]$Version, [string]$Wheel, [string]$Distro, [string]$ScriptFolder,
        [switch]$NoLauncher, [switch]$Check, [switch]$Uninstall)
    $ErrorActionPreference = 'Stop'

    $build = Get-WindowsBuild
    if ($build -lt 19041) { throw "xcodon needs Windows 10 version 2004 (build 19041) or newer; this is build $build." }
    if (-not (Test-Path -LiteralPath (Get-WslPath))) { throw "$(Get-WslPath) is missing. Run Windows Update, then try again." }
    if ($Wheel -and $Wheel -notmatch '^https?://') {
        if (-not (Test-Path -LiteralPath $Wheel -PathType Leaf)) { throw "No such wheel: $Wheel" }
        $Wheel = (Resolve-Path -LiteralPath $Wheel).ProviderPath
    }

    Write-Step 'Checking this computer'
    Write-Host "windows: build $build"
    $on = Test-WslOn
    $target = $null
    if ($on) { $target = Select-Distro $Distro }
    if (-not $on) { Write-Host 'wsl:     not turned on' }
    elseif (-not $target) { Write-Host "wsl:     on, without $(if ($Distro) { $Distro } else { 'Ubuntu' })" }
    else { Write-Host "wsl:     $($target.Name) (WSL $($target.Version))" }

    if (-not $target -and ($Check -or $Uninstall)) {
        if ($Uninstall) { Remove-StartMenuEntry; Write-Host 'xcodon is not installed in WSL.' }
        return
    }
    if (-not $on) { Enable-Wsl; return }
    if (-not $target) {
        if ($Distro -and $Distro -ne 'Ubuntu') {
            $names = @(Get-Distros | ForEach-Object { $_.Name }) -join ', '
            throw "There is no WSL system named $Distro. Found: $(if ($names) { $names } else { 'none' })"
        }
        $target = Install-Ubuntu
    }
    if ($target.Version -ne 2 -and -not $Check -and -not $Uninstall) {
        throw ("$($target.Name) runs on WSL 1; xcodon needs WSL 2. Convert it (this keeps its files):`n" +
            "  wsl --set-version $($target.Name) 2`n$XcodonRerun")
    }
    if ((Get-LinuxUserId $target.Name) -eq '0') {
        Write-Warning "$($target.Name) has no normal user; xcodon is set up for its root user."
    }

    $folder = Join-Path ([IO.Path]::GetTempPath()) ('xcodon-' + [Guid]::NewGuid().ToString('N'))
    $null = New-Item -ItemType Directory -Path $folder
    try {
        $source = $Wheel
        if ($Check -or $Uninstall) { $source = '' }
        $name = Copy-InstallFiles $folder $source $ScriptFolder
        $options = @()
        if ($Check) { $options += '--check' }
        elseif ($Uninstall) { $options += '--uninstall' }
        else {
            if ($name) { $options += @('--wheel', "./$name") }
            if ($Version) { $options += @('--version', $Version) }
            if ($NoLauncher) { $options += '--no-launcher' }
        }
        $code = Invoke-InstallSh $target.Name $options $folder
        if ($code -ne 0) { throw "install.sh stopped in $($target.Name) (exit code $code); see the message above." }
    } finally { Remove-Item -LiteralPath $folder -Recurse -Force -ErrorAction SilentlyContinue }

    if ($Check) { return }
    if ($Uninstall) { Remove-StartMenuEntry; return }
    $added = $false
    if (-not $NoLauncher) { $added = Add-StartMenuEntry $target.Name }
    Write-Step 'xcodon is ready'
    if ($added) { Write-Host 'Open xcodon from the Start menu. It opens in your browser.' }
    else { Write-Host "Open $($target.Name) from the Start menu and run:  xcodon onboard" }
}

# Tests load the functions above and stop here.
if ($env:XCODON_PS1_LOAD_ONLY) { return }

$xcodonSaved = @{ WSL_UTF8 = $env:WSL_UTF8; WSLENV = $env:WSLENV }
$xcodonFailed = $false
try {
    $env:WSL_UTF8 = '1'
    # WSL passes on only the variables named here. The token never shows on a command line.
    if ($env:GITHUB_TOKEN) { $env:WSLENV = (@('GITHUB_TOKEN/u', $env:WSLENV) | Where-Object { $_ }) -join ':' }
    Install-Xcodon -Version $Version -Wheel $Wheel -Distro $Distro -ScriptFolder $PSScriptRoot `
        -NoLauncher:$NoLauncher -Check:$Check -Uninstall:$Uninstall
} catch {
    $xcodonFailed = $true
    Write-Host ''
    Write-Host "error: $($_.Exception.Message)" -ForegroundColor Red
} finally {
    $env:WSL_UTF8 = $xcodonSaved.WSL_UTF8
    $env:WSLENV = $xcodonSaved.WSLENV
}
# `exit` under `irm | iex` would close the user's window, so only a script file sets an exit code.
if ($xcodonFailed -and $PSCommandPath) { exit 1 }
