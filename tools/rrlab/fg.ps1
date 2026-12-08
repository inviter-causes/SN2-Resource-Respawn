# Bring the Subnautica 2 window to the front (other apps such as TourBox Console or Razer
# keep taking focus, and computer-use refuses to click while they are in front).
# Run: powershell -File tools/rrlab/fg.ps1   (prints which app was in front before)
Add-Type @'
using System; using System.Runtime.InteropServices;
public class FG {
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint p);
  [DllImport("user32.dll")] public static extern bool AttachThreadInput(uint a, uint b, bool f);
  [DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
  [DllImport("user32.dll")] public static extern void keybd_event(byte k, byte s, uint f, UIntPtr e);
}
'@
$g = Get-Process Subnautica2-Win64-Shipping | Select-Object -First 1
$h = $g.MainWindowHandle
$fg = [FG]::GetForegroundWindow(); $p = 0
$t = [FG]::GetWindowThreadProcessId($fg, [ref]$p)
$me = [FG]::GetCurrentThreadId()
[FG]::keybd_event(0x12, 0, 0, [UIntPtr]::Zero); [FG]::keybd_event(0x12, 0, 2, [UIntPtr]::Zero)
[void][FG]::AttachThreadInput($me, $t, $true)
[void][FG]::SetForegroundWindow($h)
[void][FG]::AttachThreadInput($me, $t, $false)
$fg = [FG]::GetForegroundWindow(); [void][FG]::GetWindowThreadProcessId($fg, [ref]$p)
"was " + $(try { (Get-Process -Id $p).ProcessName } catch { "?" })
