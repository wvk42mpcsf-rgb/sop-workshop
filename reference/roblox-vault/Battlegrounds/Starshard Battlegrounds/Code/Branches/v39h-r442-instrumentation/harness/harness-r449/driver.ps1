param([int]$TimeoutMin = 20, [string]$Place, [string]$Run)
$ErrorActionPreference = "Continue"
$base = Join-Path $env:TEMP "starshard-v39h"
$place = Join-Path $base $Place
$dir = Join-Path $base $Run; New-Item -ItemType Directory -Force $dir | Out-Null
$shots = Join-Path $dir "shots"; New-Item -ItemType Directory -Force $shots | Out-Null
$logsOut = Join-Path $dir "logs"; New-Item -ItemType Directory -Force $logsOut | Out-Null
$status = Join-Path $dir "driver_status.txt"
$lnch = Join-Path $dir "lnch.txt"
function S($m) { $t = (Get-Date).ToString("HH:mm:ss"); Add-Content $status "$t $m" }
$NEVER = @(20932, 26828, 27860, 35924, 20500, 35772, 22664, 25556, 27944, 30864, 34460, 6632, 16360, 16404, 20188, 36588)
Add-Type @"
using System; using System.Runtime.InteropServices;
public class W {
 [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
 [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr hdc, uint f);
 [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
 [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr a, int x, int y, int cx, int cy, uint f);
 public struct RECT { public int L, T, R, B; }
}
"@
[W]::SetProcessDPIAware() | Out-Null
Add-Type -AssemblyName System.Drawing
$plugDir = Join-Path $env:LOCALAPPDATA "Roblox\Plugins"
$plugCreated = $false
if (-not (Test-Path $plugDir)) { New-Item -ItemType Directory $plugDir | Out-Null; $plugCreated = $true }
$plug = Join-Path $plugDir "zz_starshard_v39h_tmp.lua"
$src = [System.IO.File]::ReadAllText((Join-Path $base "plugin_src.lua")).TrimStart([char]0xFEFF); [System.IO.File]::WriteAllText($plug, $src, (New-Object System.Text.UTF8Encoding($false)))
S "plugin installed plugDirCreated=$plugCreated"
$exe = "$env:LOCALAPPDATA\..\Local\Roblox\Versions\version-7aaa6838d36c4448\RobloxStudioBeta.exe"
$logDir = Join-Path $env:LOCALAPPDATA "Roblox\logs"
$t0 = Get-Date
$p = Start-Process -FilePath $exe -ArgumentList @("-task", "EditFile", "-localPlaceFile", "`"$place`"") -PassThru
$myPid = $p.Id
S "launched studio pid=$myPid (R449 run)"
Set-Content (Join-Path $dir "mypid.txt") $myPid
$hwnd = [IntPtr]::Zero
for ($i = 0; $i -lt 240; $i++) {
  Start-Sleep -Milliseconds 500
  $pp = Get-Process -Id $myPid -ErrorAction SilentlyContinue
  if (-not $pp) { S "studio exited early"; break }
  $pp.Refresh()
  if ($pp.MainWindowHandle -ne [IntPtr]::Zero -and $pp.MainWindowTitle -like "*starshard-v39h-temp*") { $hwnd = $pp.MainWindowHandle; break }
}
S "hwnd=$hwnd title=$((Get-Process -Id $myPid -ErrorAction SilentlyContinue).MainWindowTitle)"
if ($hwnd -ne [IntPtr]::Zero) { [W]::ShowWindow($hwnd, 1) | Out-Null; [W]::SetWindowPos($hwnd, [IntPtr]::Zero, 0, 0, 3440, 1440, 0x0004) | Out-Null; Start-Sleep 1; [W]::ShowWindow($hwnd, 3) | Out-Null }
function TreePids() { $all2 = Get-CimInstance Win32_Process; $t = @($myPid); $f = @($myPid); while ($f.Count -gt 0) { $n = @(); foreach ($q in $f) { foreach ($x in ($all2 | Where-Object { $_.ParentProcessId -eq $q } | Select-Object -ExpandProperty ProcessId)) { if ($t -notcontains $x) { $t += $x; $n += $x } } }; $f = $n }; foreach ($q in ($all2 | Where-Object { $_.Name -eq "RobloxStudioBeta.exe" -and $_.CreationDate -gt $t0 })) { if ($t -notcontains $q.ProcessId) { $t += $q.ProcessId } }; return $t }
function Shot($name) {
  $k = 0
  foreach ($sp in (TreePids)) {
    if ($NEVER -contains $sp) { continue }
    $pr = Get-Process -Id $sp -ErrorAction SilentlyContinue
    if (-not $pr -or $pr.MainWindowHandle -eq [IntPtr]::Zero) { continue }
    $h = $pr.MainWindowHandle; $r = New-Object W+RECT; [W]::GetWindowRect($h, [ref]$r) | Out-Null
    $w = $r.R - $r.L; $hh = $r.B - $r.T; if ($w -lt 50 -or $hh -lt 50) { continue }
    $bmp = New-Object System.Drawing.Bitmap $w, $hh; $g = [System.Drawing.Graphics]::FromImage($bmp); $dc = $g.GetHdc()
    $ok = [W]::PrintWindow($h, $dc, 2); $g.ReleaseHdc($dc); $g.Dispose()
    $k++; $f = Join-Path $shots ("{0}_w{1}_pid{2}.png" -f $name, $k, $sp); $bmp.Save($f, [System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
    S "shot $name pid=$sp ok=$ok title=$($pr.MainWindowTitle) -> $f"
  }
}
$pos = @{}; $done = $false; $deadline = (Get-Date).AddMinutes($TimeoutMin)
while (-not $done -and (Get-Date) -lt $deadline) {
  if (-not (Get-Process -Id $myPid -ErrorAction SilentlyContinue)) { S "studio gone"; break }
  $logs = Get-ChildItem $logDir -Filter "*.log" | Where-Object { $_.CreationTime -gt $t0.AddSeconds(-2) }
  foreach ($lg in $logs) {
    if (-not $pos.ContainsKey($lg.FullName)) { $pos[$lg.FullName] = 0; S "tail log $($lg.Name)" }
    try {
      $fs = [System.IO.File]::Open($lg.FullName, 'Open', 'Read', 'ReadWrite')
      $fs.Seek($pos[$lg.FullName], 'Begin') | Out-Null
      $sr = New-Object System.IO.StreamReader($fs); $txt = $sr.ReadToEnd(); $pos[$lg.FullName] = $fs.Position; $sr.Close(); $fs.Close()
    } catch { $txt = "" }
    if ($txt) {
      foreach ($line in ($txt -split "`n")) {
        if ($line -match "LNCH (.*)$") {
          $m = $Matches[1].Trim(); Add-Content $lnch $m
          if ($m -eq "P ALLDONE") { $done = $true }
          if ($m -match "^S SHOT (\S+)") { Start-Sleep -Milliseconds 900; Shot $Matches[1] }
        }
      }
    }
  }
  Start-Sleep -Milliseconds 400
}
S "loop end done=$done"
Start-Sleep 2
# collect every log created since launch (mine + test server/clients)
Get-ChildItem $logDir -Filter "*.log" | Where-Object { $_.CreationTime -gt $t0.AddSeconds(-2) } | ForEach-Object { Copy-Item $_.FullName $logsOut -Force }
# close ONLY my studio and its children, without saving
$all = Get-CimInstance Win32_Process
$all | Where-Object { $_.Name -like "Roblox*" } | ForEach-Object { $c = (($_.CommandLine + '') -replace '\s+', ' '); S ("proc pid={0} ppid={1} name={2} start={3} cmd={4}" -f $_.ProcessId, $_.ParentProcessId, $_.Name, $_.CreationDate, $c.Substring(0, [Math]::Min(220, $c.Length))) }
$tree = @(); $front = @($myPid)
while ($front.Count -gt 0) { $next = @(); foreach ($q in $front) { $c = $all | Where-Object { $_.ParentProcessId -eq $q } | Select-Object -ExpandProperty ProcessId; foreach ($x in $c) { if ($tree -notcontains $x -and $x -ne $myPid) { $tree += $x; $next += $x } } }; $front = $next }
foreach ($k in $tree) { if ($NEVER -notcontains $k) { S "stop descendant $k"; Stop-Process -Id $k -Force -ErrorAction SilentlyContinue } }
if ($NEVER -notcontains $myPid) { Stop-Process -Id $myPid -Force -ErrorAction SilentlyContinue; S "stopped my studio $myPid (no save)" }
# test server/clients that were not children: only new Roblox Studio processes started after my launch whose
# command line names my temp place / test session, never a NEVER pid
$all2 = Get-CimInstance Win32_Process | Where-Object { $_.Name -eq "RobloxStudioBeta.exe" -and $NEVER -notcontains $_.ProcessId -and $_.CreationDate -gt $t0 }
foreach ($q in $all2) { S ("leftover new studio pid={0} ppid={1} cmd={2}" -f $q.ProcessId, $q.ParentProcessId, ($q.CommandLine + '')); if (($q.CommandLine + '') -match "starshard-v39h|-testMode|StartServer|StartClient|-task (Test|Start|Join)") { Stop-Process -Id $q.ProcessId -Force -ErrorAction SilentlyContinue; S "stopped leftover test proc $($q.ProcessId)" } }
Start-Sleep 2
Remove-Item $plug -Force -ErrorAction SilentlyContinue
if ($plugCreated) { Remove-Item $plugDir -Force -Recurse -ErrorAction SilentlyContinue }
S "plugin removed; FINISHED"
