# Flow 창 조작·캡처 도구 (2026-12-07, 멀티 모니터 영상 멈춤 재현용). 사용법: .claude/skills/flow-window/SKILL.md
# info | move X Y | click 창안X 창안Y | shot -out 파일.png   (물리 픽셀, 실행 중인 flow.exe 대상)
param([string]$cmd, [int]$a=0, [int]$b=0, [string]$out="")
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class W {
 [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
 [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr a, int x, int y, int cx, int cy, uint f);
 [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
 [DllImport("user32.dll")] public static extern void mouse_event(uint f, int x, int y, uint d, IntPtr e);
 [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
 [DllImport("user32.dll")] public static extern uint GetDpiForWindow(IntPtr h);
 [DllImport("user32.dll")] public static extern bool IsHungAppWindow(IntPtr h);
 public struct RECT { public int L, T, R, B; }
}
"@
[W]::SetProcessDPIAware() | Out-Null
$p = Get-Process flow -ErrorAction Stop | ? { $_.MainWindowHandle -ne 0 } | select -First 1
$h = $p.MainWindowHandle
$r = New-Object W+RECT; [W]::GetWindowRect($h, [ref]$r) | Out-Null
switch ($cmd) {
 "info" { "rect $($r.L),$($r.T) $($r.R-$r.L)x$($r.B-$r.T) dpi=$([W]::GetDpiForWindow($h)) hung=$([W]::IsHungAppWindow($h))" }
 "move" { [W]::SetWindowPos($h, [IntPtr]::Zero, $a, $b, 0, 0, 0x0001 -bor 0x0004) | Out-Null; "moved" }
 "click" { [W]::SetForegroundWindow($h) | Out-Null; [W]::SetCursorPos($r.L + $a, $r.T + $b) | Out-Null; [W]::mouse_event(2,0,0,0,[IntPtr]::Zero); [W]::mouse_event(4,0,0,0,[IntPtr]::Zero); "clicked" }
 "shot" { [W]::SetForegroundWindow($h) | Out-Null; Start-Sleep -Milliseconds 200; $w=$r.R-$r.L; $hh=$r.B-$r.T; $bmp = New-Object Drawing.Bitmap $w,$hh; $g=[Drawing.Graphics]::FromImage($bmp); $g.CopyFromScreen($r.L,$r.T,0,0,$bmp.Size); $bmp.Save($out); "saved $w x $hh" }
}
