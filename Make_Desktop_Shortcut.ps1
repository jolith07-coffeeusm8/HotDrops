# Make_Desktop_Shortcut.ps1  -  creates "ASHD Hot Drops.lnk" on your Desktop.
# The shortcut opens ASHD_HotDrops.html in its own app-style window (no tabs / address bar) using Edge or Chrome,
# with the Hot Drops icon. It does NOT change any browser profile or setting, so your saved data stays exactly where it is
# (saves live inside the browser, per browser + per file location - keep using the same browser and the same file location).
# No admin rights needed. Only file created: "ASHD Hot Drops.lnk" (plus an optional copy in your Start menu if you say Y).
# Options:  -Browser edge|chrome   force a browser     -StartMenu   also add to Start menu without asking     -NoPrompt   never ask questions

param(
    [ValidateSet('auto', 'edge', 'chrome')][string]$Browser = 'auto',
    [switch]$StartMenu,
    [switch]$NoPrompt
)
$ErrorActionPreference = 'Stop'

function Say($msg, $color) { if ($color) { Write-Host $msg -ForegroundColor $color } else { Write-Host $msg } }

try {
    Say ''
    Say '=== ASHD Hot Drops - make desktop shortcut ===' 'Yellow'

    $here = Split-Path -Parent $MyInvocation.MyCommand.Path
    if (-not $here) { $here = (Get-Location).Path }
    $html = Join-Path $here 'ASHD_HotDrops.html'
    $ico  = Join-Path $here 'ASHD_HotDrops.ico'

    if (-not (Test-Path -LiteralPath $html)) {
        Say ('ASHD_HotDrops.html was not found next to this script (' + $here + ').') 'Red'
        if ($here -like '*\AppData\Local\Temp\*' -or $here -like '*\Temp\*') {
            Say 'It looks like you are running this from inside the zip. Right-click the zip > Extract All..., then run Make_Desktop_Shortcut.bat from the extracted folder.' 'Red'
        } else {
            Say 'Keep ASHD_HotDrops.html, ASHD_HotDrops.ico and this script together in one folder, then run Make_Desktop_Shortcut.bat again.' 'Red'
        }
        exit 1
    }
    if ($here -like '*\AppData\Local\Temp\*') {
        Say 'Warning: this folder looks temporary (inside a zip preview?). If the shortcut stops working later, extract the zip to a permanent folder and run this again.' 'DarkYellow'
    }

    # ---- find browsers ----
    function Find-Exe($appPathName, $extra) {
        foreach ($root in @('HKCU', 'HKLM')) {
            foreach ($sub in @('SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\', 'SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\App Paths\')) {
                try {
                    $v = (Get-ItemProperty -Path ($root + ':\' + $sub + $appPathName) -ErrorAction Stop).'(default)'
                    if ($v -and (Test-Path -LiteralPath $v)) { return $v }
                } catch { }
            }
        }
        foreach ($p in $extra) { if ($p -and (Test-Path -LiteralPath $p)) { return $p } }
        return $null
    }
    $pf   = $env:ProgramFiles
    $pf86 = ${env:ProgramFiles(x86)}
    $edge = Find-Exe 'msedge.exe' @((Join-Path $pf86 'Microsoft\Edge\Application\msedge.exe'), (Join-Path $pf 'Microsoft\Edge\Application\msedge.exe'))
    $chrome = Find-Exe 'chrome.exe' @((Join-Path $pf 'Google\Chrome\Application\chrome.exe'), (Join-Path $pf86 'Google\Chrome\Application\chrome.exe'), (Join-Path $env:LOCALAPPDATA 'Google\Chrome\Application\chrome.exe'))

    # default browser (so the shortcut uses the same browser you normally open the file with, keeping your saves)
    $default = ''
    try {
        $prog = (Get-ItemProperty -Path 'HKCU:\SOFTWARE\Microsoft\Windows\Shell\Associations\UrlAssociations\http\UserChoice' -ErrorAction Stop).ProgId
        if ($prog -like 'MSEdge*') { $default = 'edge' } elseif ($prog -like 'ChromeHTML*') { $default = 'chrome' }
    } catch { }

    $choice = $Browser
    if ($choice -eq 'auto') {
        if ($default -eq 'edge' -and $edge) { $choice = 'edge' }
        elseif ($default -eq 'chrome' -and $chrome) { $choice = 'chrome' }
        elseif ($edge) { $choice = 'edge' }
        elseif ($chrome) { $choice = 'chrome' }
    }
    $exe = $null; $bname = ''
    if ($choice -eq 'edge' -and $edge) { $exe = $edge; $bname = 'Microsoft Edge' }
    elseif ($choice -eq 'chrome' -and $chrome) { $exe = $chrome; $bname = 'Google Chrome' }
    if (-not $exe) {
        Say 'Could not find Microsoft Edge or Google Chrome on this PC (or the one you asked for with -Browser).' 'Red'
        Say 'This helper only works with Edge or Chrome. You can still open ASHD_HotDrops.html normally in any browser.' 'Red'
        exit 2
    }

    # ---- build the shortcut ----
    $uri = ([System.Uri]$html).AbsoluteUri          # file:///C:/Folder%20Name/ASHD_HotDrops.html  (spaces handled)
    $appArgs = '--app="' + $uri + '"'
    $desktop = [Environment]::GetFolderPath('Desktop')
    $lnkPath = Join-Path $desktop 'ASHD Hot Drops.lnk'
    $existed = Test-Path -LiteralPath $lnkPath

    function Write-Lnk($path) {
        $ws = New-Object -ComObject WScript.Shell
        $lnk = $ws.CreateShortcut($path)
        $lnk.TargetPath = $exe
        $lnk.Arguments = $appArgs
        $lnk.WorkingDirectory = $here
        $lnk.Description = 'ASHD Hot Drops - BattleTech Alpha Strike companion'
        $lnk.WindowStyle = 1
        if (Test-Path -LiteralPath $ico) { $lnk.IconLocation = $ico + ',0' } else { $lnk.IconLocation = $exe + ',0' }
        $lnk.Save()
        [void][System.Runtime.InteropServices.Marshal]::ReleaseComObject($ws)
    }
    Write-Lnk $lnkPath
    if (-not (Test-Path -LiteralPath $lnkPath)) { throw 'The shortcut file was not created.' }

    Say ''
    if ($existed) { Say 'Updated your existing "ASHD Hot Drops" shortcut.' 'Green' } else { Say 'Created the "ASHD Hot Drops" shortcut on your Desktop.' 'Green' }
    Say ('  Shortcut : ' + $lnkPath)
    Say ('  Opens    : ' + $html)
    Say ('  Browser  : ' + $bname + '  (' + $exe + ')')
    if (-not (Test-Path -LiteralPath $ico)) { Say '  (ASHD_HotDrops.ico was not found next to the HTML, so the browser icon is used.)' 'DarkYellow' }

    # ---- optional Start menu copy ----
    $doStart = [bool]$StartMenu
    if (-not $doStart -and -not $NoPrompt) {
        try {
            if ([Environment]::UserInteractive -and $Host.UI.RawUI) {
                $ans = Read-Host 'Also add it to your Start menu? (Y/N, default N)'
                if ($ans -match '^\s*[Yy]') { $doStart = $true }
            }
        } catch { }
    }
    if ($doStart) {
        $sm = [Environment]::GetFolderPath('Programs')
        $smLnk = Join-Path $sm 'ASHD Hot Drops.lnk'
        Write-Lnk $smLnk
        Say ('  Start menu: ' + $smLnk) 'Green'
    }

    Say ''
    Say 'Tips:' 'Yellow'
    Say ' * Open it from the Desktop. Right-click its taskbar button while it is running > "Pin to taskbar" to keep it there.'
    Say (' * Your saved data is stored inside ' + $bname + ' for this file location. Always start the app through this shortcut or by opening the same file in ' + $bname + ' - a different browser or a moved file will look empty (use MENU > Import / Export to move saves).')
    Say ' * Moving or renaming the folder breaks the shortcut: run Make_Desktop_Shortcut.bat again from the new place (saves may then start empty - export a backup first).'
    exit 0
}
catch {
    Say ''
    Say ('Sorry - something went wrong: ' + $_.Exception.Message) 'Red'
    Say 'No other files were changed. You can still open ASHD_HotDrops.html directly.' 'Red'
    exit 3
}
