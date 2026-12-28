# Compatible with Windows PowerShell 5.1.
param([switch]$ShowStatus)
$ErrorActionPreference = 'Stop'
# Manual edition. Remove the previous automation, if installed.
# No scheduled task, background watcher, or recurring checks are created.
$taskName = 'Vivaldi Custom Mods Restore'
$oldTask = Get-ScheduledTask | Where-Object { $_.TaskPath -eq '\' -and $_.TaskName -eq $taskName }
if ($oldTask) {
    Write-Host 'Removing the previous automatic restore task...'
    Disable-ScheduledTask -TaskName $taskName -TaskPath '\' | Out-Null
    # Stop all instances (including the event-driven watcher) before unregistering.
    Stop-ScheduledTask -TaskName $taskName -TaskPath '\' | Out-Null
    Unregister-ScheduledTask -TaskName $taskName -TaskPath '\' -Confirm:$false
    if (Get-ScheduledTask | Where-Object { $_.TaskPath -eq '\' -and $_.TaskName -eq $taskName }) {
        throw 'The old automation task could not be removed.'
    }
    Write-Host 'Previous automation removed.'
}
$base = Join-Path $env:LOCALAPPDATA 'Vivaldi\Custom Mods'
$mods = Join-Path $base 'JS'
$log = Join-Path $base 'restore.log'
New-Item -ItemType Directory -Force -Path $mods | Out-Null
function Log([string]$message) {
    Add-Content -LiteralPath $log -Value ('{0} {1}' -f (Get-Date -Format s), $message) -Encoding UTF8
    if ($ShowStatus) { Write-Host $message }
}
$files = @(Get-ChildItem -LiteralPath $mods -File -Filter '*.js' | Sort-Object Name)
if (!$files.Count) {
    Log "ERROR: No JavaScript mods found in $mods. Copy your original .js files there."
    throw 'No JavaScript mods found.'
}
$safeFiles = @(foreach ($file in $files) {
    if ($file.Name -match '^[a-zA-Z0-9_.-]+\.js$') { $file }
    else { Log "Skipped unsafe filename $($file.Name)" }
})
if (!$safeFiles.Count) { throw 'No supported JavaScript mod filenames found.' }
$roots = @((Join-Path $env:LOCALAPPDATA 'Vivaldi\Application'))
if ($env:ProgramFiles) { $roots += Join-Path $env:ProgramFiles 'Vivaldi\Application' }
if (${env:ProgramFiles(x86)}) { $roots += Join-Path ${env:ProgramFiles(x86)} 'Vivaldi\Application' }
$found = 0
$failed = 0
foreach ($root in ($roots | Select-Object -Unique)) {
    if (!(Test-Path -LiteralPath $root -PathType Container)) { continue }
    try {
        $version = Get-ChildItem -LiteralPath $root -Directory | Where-Object {
            $_.Name -match '^\d+\.\d+\.\d+\.\d+$' -and (Test-Path -LiteralPath (Join-Path $_.FullName 'resources\vivaldi\window.html') -PathType Leaf)
        } | Sort-Object { [version]$_.Name } -Descending | Select-Object -First 1
        if (!$version) { continue }
        $found++
        $target = Join-Path $version.FullName 'resources\vivaldi'
        $html = Join-Path $target 'window.html'
        if ($ShowStatus) { Write-Host "Checking $html" }
        $original = [IO.File]::ReadAllText($html)
        $body = [regex]::new('(?i)</body\s*>')
        if (!$body.IsMatch($original)) { throw "No closing body tag in $html; nothing changed." }
        $updated = $original
        $copied = 0
        $newline = if ($original.Contains("`r`n")) { "`r`n" } else { "`n" }
        foreach ($file in $safeFiles) {
            $dest = Join-Path $target $file.Name
            if (!(Test-Path -LiteralPath $dest) -or (Get-FileHash -LiteralPath $dest).Hash -ne (Get-FileHash -LiteralPath $file.FullName).Hash) {
                Copy-Item -LiteralPath $file.FullName -Destination $dest -Force
                $copied++
                Log "Copied $($file.Name) to $target"
            }
            $pattern = '(?i)<script\b[^>]*\bsrc\s*=\s*["''](?:\./)?' + [regex]::Escape($file.Name) + '["'']'
            if ($updated -notmatch $pattern) {
                $tag = '<script src="' + $file.Name + '"></script>'
                $match = $body.Match($updated)
                $updated = $updated.Insert($match.Index, $tag + $newline)
            }
        }
        if ($updated -cne $original) {
            $backup = Join-Path $base ('window-' + $version.Name + '-' + (Get-Date -Format 'yyyyMMdd-HHmmssfff') + '-' + [guid]::NewGuid().ToString('N').Substring(0,8) + '.html.bak')
            Copy-Item -LiteralPath $html -Destination $backup
            Log "Backed up $html to $backup"
            $temp = Join-Path $target ('window.mod-' + [guid]::NewGuid().ToString('N') + '.tmp')
            try {
                [IO.File]::WriteAllText($temp, $updated, (New-Object System.Text.UTF8Encoding($false)))
                # A plain $null is converted to an empty string by Windows PowerShell.
                # NullString passes a real .NET null. The separate backup already exists.
                [IO.File]::Replace($temp, $html, [NullString]::Value)
                if ([IO.File]::ReadAllText($html) -cne $updated) { throw "Verification failed after replacing $html" }
            } finally {
                if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Force }
            }
            Log "SUCCESS: Patched and verified $html. Restart Vivaldi to load the mods."
        } elseif ($copied) {
            Log "SUCCESS: Updated mod files in $target; script tags already present. Restart Vivaldi."
        } elseif ($ShowStatus) {
            Log "SUCCESS: $html is already patched; mod files are up to date."
        }
    } catch {
        $failed++
        Log "ERROR: $root : $($_.Exception.Message)"
        Write-Warning "Restore failed for $root. See $log. Program Files installations may require administrator permissions."
    }
}
if (!$found) {
    Log 'ERROR: No versioned Vivaldi installation with resources\vivaldi\window.html was found in the standard locations.'
    throw 'Vivaldi installation not found.'
}
if ($failed) { throw "Restore failed for $failed installation(s). See $log." }
