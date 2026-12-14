# #17571 lines-per-notch e2e, Windows controller: start the client at 3 lines per notch, then, with the session up
# and before its first scroll, keep 3 (l3) or set 6 (to6) or 1 (to1), and turn the wheel ten notches down.
# The host (elsewhere) logs every wheel button it gets; this side logs when each case ran.
param([string]$Secret, [string]$Root, [string]$Out, [string]$Label)
$ErrorActionPreference = 'Stop'
New-Item -ItemType Directory -Force $Out | Out-Null
$lines = [IO.File]::ReadAllLines($Secret)
$hostIp, $hostPort = $lines[0].Split(':'); $hostPw = $lines[1]
Add-Content "$env:SystemRoot\System32\drivers\etc\hosts" "`n$hostIp pagescroll-host.test"
$hostAddr = "pagescroll-host.test:$hostPort"

Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public static class W {
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
  [DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, UIntPtr extra);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, int d, UIntPtr e);
  [DllImport("user32.dll")] public static extern bool SystemParametersInfo(uint a, uint p, IntPtr v, uint w);
  [DllImport("user32.dll")] public static extern bool SystemParametersInfo(uint a, uint p, ref uint v, uint w);
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc f, IntPtr l);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, System.Text.StringBuilder s, int n);
  [StructLayout(LayoutKind.Sequential)] public struct POINT { public int X, Y; }
  [DllImport("user32.dll")] public static extern IntPtr WindowFromPoint(POINT p);
  [DllImport("user32.dll")] public static extern IntPtr GetAncestor(IntPtr h, uint f);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  public static string Fg() { var sb = new System.Text.StringBuilder(512); GetWindowText(GetForegroundWindow(), sb, 512); return sb.ToString(); }
  public static string Under(int x, int y) {
    var p = new POINT(); p.X = x; p.Y = y;
    var sb = new System.Text.StringBuilder(512); GetWindowText(GetAncestor(WindowFromPoint(p), 2), sb, 512);
    return sb.ToString();
  }
  public static IntPtr Find(string part) {
    IntPtr found = IntPtr.Zero;
    EnumWindows((h, l) => {
      if (!IsWindowVisible(h)) return true;
      var sb = new System.Text.StringBuilder(512); GetWindowText(h, sb, 512);
      if (sb.ToString().Contains(part)) { found = h; return false; }
      return true;
    }, IntPtr.Zero);
    return found;
  }
}
"@

function Log($m) { $t = (Get-Date).ToUniversalTime().ToString('HH:mm:ss.fff'); $l = "$t $m"; Write-Host $l; Add-Content "$Out\timeline.txt" $l }
function Shot($name) {
  $b = [Windows.Forms.Screen]::PrimaryScreen.Bounds
  $bmp = New-Object Drawing.Bitmap $b.Width, $b.Height
  $g = [Drawing.Graphics]::FromImage($bmp); $g.CopyFromScreen($b.Location, [Drawing.Point]::Empty, $b.Size)
  $bmp.Save("$Out\$name.png"); $g.Dispose(); $bmp.Dispose()
}
function WriteLf($path, $text) { [IO.File]::WriteAllText($path, $text.Replace("`r`n", "`n")) }
function Lines() { [uint32]$v = 0; [W]::SystemParametersInfo(0x68, 0, [ref]$v, 0) | Out-Null; $v }
function Machine($exe) {
  $b = [IO.File]::ReadAllBytes($exe); $pe = [BitConverter]::ToInt32($b, 0x3C)
  switch ([BitConverter]::ToUInt16($b, $pe + 4)) { 0x8664 { 'x64' } 0xAA64 { 'arm64' } default { 'other' } }
}

$cfg = "$env:APPDATA\RustDesk\config"
New-Item -ItemType Directory -Force $cfg | Out-Null
WriteLf "$cfg\RustDesk2.toml" "[options]`ncustom-rendezvous-server = '127.0.0.1:1'`nenable-lan-discovery = 'N'`n"
WriteLf "$cfg\RustDesk_local.toml" "[options]`nenable-check-update = 'N'`n"
$scale = [Windows.Forms.Screen]::PrimaryScreen.Bounds
Log "$Label, processor $env:PROCESSOR_ARCHITECTURE, screen $($scale.Width)x$($scale.Height), lines per notch $(Lines)"

# A windows-11-arm image can start on Windows' first-run privacy page, which covers the client and takes the wheel.
function Windows() { (Get-Process | Where-Object MainWindowTitle | ForEach-Object { "$($_.Name)=$($_.MainWindowTitle)" }) -join '; ' }
function CloseOobe() { Stop-Process -Name WWAHost, UserOOBEBroker -Force -ErrorAction SilentlyContinue }
Log "windows before: $(Windows)"
CloseOobe; Start-Sleep -Seconds 3
Log "windows after: $(Windows)"
Shot 'desktop-start'
# Wheel to the window under the pointer (SPI_SETMOUSEWHEELROUTING 2), as on the x64 image.
[uint32]$route = 0; [W]::SystemParametersInfo(0x201C, 0, [ref]$route, 0) | Out-Null
[W]::SystemParametersInfo(0x201D, 0, [IntPtr]2, 2) | Out-Null
[uint32]$route2 = 0; [W]::SystemParametersInfo(0x201C, 0, [ref]$route2, 0) | Out-Null
Log "wheel routing $route -> $route2"

$variants = @('base', 'fix')
foreach ($variant in $variants) {
  $exe = "$Root\$variant\rustdesk.exe"
  $id = if (Test-Path "$Root\$variant\data\app.so") { 'app.so ' + (Get-FileHash "$Root\$variant\data\app.so" -Algorithm MD5).Hash.Substring(0, 12) } else { 'exe ' + (Get-FileHash $exe -Algorithm SHA256).Hash.Substring(0, 12) }
  foreach ($mode in 'l3', 'to6', 'to1') {
    [W]::SystemParametersInfo(0x69, 3, [IntPtr]::Zero, 2) | Out-Null
    Log "== variant $variant $mode`: $(Machine $exe) $id, lines per notch $(Lines)"
    CloseOobe
    $p = Start-Process $exe -ArgumentList '--connect', $hostAddr, '--password', $hostPw -PassThru -RedirectStandardOutput "$Out\main-$variant-$mode.out"
    $h = [IntPtr]::Zero
    for ($i = 0; $i -lt 90 -and $h -eq [IntPtr]::Zero; $i++) { Start-Sleep -Seconds 1; $h = [W]::Find('pagescroll-host') }
    Start-Sleep -Seconds 15
    [W]::ShowWindow($h, 9) | Out-Null
    # A windows-11-arm image can also start with the Start menu open over everything.
    [W]::keybd_event(0x1B, 0, 0, [UIntPtr]::Zero); [W]::keybd_event(0x1B, 0, 2, [UIntPtr]::Zero); Start-Sleep -Seconds 1
    [W]::keybd_event(0x12, 0, 0, [UIntPtr]::Zero); [W]::keybd_event(0x12, 0, 2, [UIntPtr]::Zero)
    [W]::SetForegroundWindow($h) | Out-Null
    $r = New-Object W+RECT; [W]::GetWindowRect($h, [ref]$r) | Out-Null
    [W]::SetCursorPos([int](($r.Left + $r.Right) / 2), [int](($r.Top + $r.Bottom) / 2) + 40) | Out-Null
    Start-Sleep -Seconds 2
    Shot "session-$variant-$mode"
    $cx = [int](($r.Left + $r.Right) / 2); $cy = [int](($r.Top + $r.Bottom) / 2) + 40
    Log "under the cursor: $([W]::Under($cx, $cy)); foreground: $([W]::Fg())"
    $now = @{ l3 = 3; to6 = 6; to1 = 1 }[$mode]
    [W]::SystemParametersInfo(0x69, [uint32]$now, [IntPtr]::Zero, 2) | Out-Null
    Log "lines per notch now $(Lines)"
    Start-Sleep -Seconds 2
    Log "== case $variant-$mode ten:-1 start"
    for ($i = 0; $i -lt 10; $i++) { [W]::mouse_event(0x0800, 0, 0, -120, [UIntPtr]::Zero); Start-Sleep -Milliseconds 300 }
    Start-Sleep -Seconds 4
    Log "== case $variant-$mode ten:-1 end"
    Start-Sleep -Seconds 2
    Get-Process rustdesk* -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep -Seconds 6
  }
}
[W]::SystemParametersInfo(0x69, 3, [IntPtr]::Zero, 2) | Out-Null
Log "== done"
