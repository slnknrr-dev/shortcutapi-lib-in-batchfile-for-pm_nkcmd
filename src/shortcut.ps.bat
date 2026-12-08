@rem shortcut: .lnk and .url shortcuts. nkcmd package, PowerShell build, ABI 1..1
@rem nkcmd-features: create read
@if not defined NKCMD_VER (@echo shortcut - part of nkcmd. Install it with: nkcmd pm add shortcut, then: nkcmd shortcut --help>&2&@"%WinDir%\System32\cmd.exe" /D /C exit /b -1&@goto :eof)
@set /a ".shortcut.bad=((NKCMD_VER-1)|(1-NKCMD_VER))>>31"
@if not "%.shortcut.bad%" == "0" (@set ".shortcut.bad="&@echo shortcut: needs nkcmd ABI 1, this nkcmd has ABI %NKCMD_VER%>&2&@"%WinDir%\System32\cmd.exe" /D /C exit /b -5&@goto :eof)
@set ".shortcut.bad="&@set "NK_SELF=%~f0"&@set NK_ARGS=%*
@"%WinDir%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -NonInteractive -ExecutionPolicy Bypass -Command "$t=[IO.File]::ReadAllText($env:NK_SELF);iex $t.Substring($t.IndexOf('#PS'+'-BEGIN'))"
@rem the main script is a .cmd, so "set" clears the errorlevel even in this .bat: give it back in the same line
@set "NK_SELF="&@set "NK_ARGS="&@"%WinDir%\System32\cmd.exe" /D /C exit /b %ERRORLEVEL%
@goto :eof
#PS-BEGIN
$ErrorActionPreference = 'Stop'
$PKG = 'shortcut'
# PowerShell 2.0 compatible. Exit codes with "exit N" (also from functions); [Environment]::Exit costs seconds.
function Say([string]$s) { [Console]::Out.WriteLine($s) }
function Warn([string]$s) { [Console]::Error.WriteLine("${PKG}: $s") }
function Fail([string]$s) { Warn $s; exit -1 }
function IsHelp([string]$x) { $x -eq '--help' -or $x -eq '-h' -or $x -eq '/?' -or $x -eq '-?' }
$argv = @(); foreach ($m in [regex]::Matches([string]$env:NK_ARGS, '"([^"]*)"|(\S+)')) { if ($m.Groups[1].Success) { $argv += $m.Groups[1].Value } else { $argv += $m.Groups[2].Value } }
$CMD = ''; if ($argv.Count) { $CMD = $argv[0] }
$a = @($argv | Select-Object -Skip 1)
# native code is compiled once into %LOCALAPPDATA%\nkcmd.cli\native, named by a hash of its source
function Use-Native([string]$code, [string]$type) {
  if ($type -as [type]) { return }
  $dir = Join-Path $env:LOCALAPPDATA 'nkcmd.cli\native'
  $sha = [BitConverter]::ToString([Security.Cryptography.SHA1]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($code))).Replace('-', '').Substring(0, 16)
  $dll = Join-Path $dir "$PKG-$sha.dll"
  if (-not (Test-Path $dll)) {
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory $dir | Out-Null }
    $tmp = "$dll.$PID.tmp"
    Add-Type -TypeDefinition $code -OutputAssembly $tmp -OutputType Library
    try { Move-Item $tmp $dll -Force } catch { $dll = $tmp }
  }
  if (-not ($type -as [type])) { Add-Type -Path $dll }
}
$fso = New-Object -ComObject Scripting.FileSystemObject
$wsh = New-Object -ComObject WScript.Shell
function Help {
  Say 'shortcut - .lnk and .url shortcuts'
  Say '  shortcut <out.lnk> <target> [args] [workdir] [icon[,index]]   OK|FAIL CREATE <out>; errorlevel = failures'
  Say '  shortcut <out.url> <url>                                       an Internet shortcut'
  Say '  shortcut read <file.lnk|file.url>    TARGET|ARGS|WORKDIR|ICON|WINDOW|HOTKEY|DESC|URL <value>; errorlevel = lines'
  Say '  options for .lnk: --desc <text>  --window normal|max|min  --hotkey <keys, e.g. CTRL+ALT+N>'
}
$WIN = @{ 'normal' = 1; 'max' = 3; 'min' = 7 }; $WINNAME = @{ 1 = 'normal'; 3 = 'max'; 7 = 'min' }
$opt = @{}; $rest = @()
for ($i = 0; $i -lt $a.Count; $i++) {
  $x = $a[$i]
  if (IsHelp $x) { Help; exit 0 }
  if ($x -eq '--desc' -or $x -eq '--window' -or $x -eq '--hotkey') { if ($i + 1 -ge $a.Count) { Fail "$x needs a value" }; $i++; $opt[$x.Substring(2)] = $a[$i]; continue }
  if ($x.StartsWith('--')) { Fail "unknown option $x" }
  $rest += $x
}
if (-not $rest.Count) { Fail 'no shortcut (see: nkcmd shortcut --help)' }
if ($rest[0].ToLower() -eq 'read') {
  if ($rest.Count -lt 2) { Fail 'read needs a file' }
  $p = $fso.GetAbsolutePathName($rest[1]); $n = 0
  if (-not $fso.FileExists($p)) { Fail "no such file: $p" }
  $s = $wsh.CreateShortcut($p)
  function Out($k, $v) { if ($v -ne $null -and "$v" -ne '') { Say "$k $v"; $script:n++ } }
  if ($p -match '\.url$') { Out 'URL' $s.TargetPath }
  else {
    Out 'TARGET' $s.TargetPath; Out 'ARGS' $s.Arguments; Out 'WORKDIR' $s.WorkingDirectory
    $icon = $s.IconLocation; if ($icon -eq ',0') { $icon = '' }; Out 'ICON' $icon
    $w = $WINNAME[[int]$s.WindowStyle]; if (-not $w) { $w = $s.WindowStyle }; Out 'WINDOW' $w
    Out 'HOTKEY' $s.Hotkey; Out 'DESC' $s.Description
  }
  exit $n
}
$p = $fso.GetAbsolutePathName($rest[0])
if ($p -notmatch '\.(lnk|url)$') { Fail 'the shortcut file must end with .lnk or .url' }
if ($rest.Count -lt 2) { Fail 'no target' }
if ($opt.ContainsKey('window') -and -not $WIN.ContainsKey($opt['window'])) { Fail '--window is normal, max or min' }
try {
  $s = $wsh.CreateShortcut($p)
  if ($p -match '\.url$') { $s.TargetPath = $rest[1] }
  else {
    if ($fso.FileExists($rest[1]) -or $fso.FolderExists($rest[1])) { $s.TargetPath = $fso.GetAbsolutePathName($rest[1]) } else { $s.TargetPath = $rest[1] }
    if ($rest.Count -gt 2) { $s.Arguments = $rest[2] }
    if ($rest.Count -gt 3) { $s.WorkingDirectory = $rest[3] }
    if ($rest.Count -gt 4) { $s.IconLocation = $rest[4] }
    if ($opt.ContainsKey('desc')) { $s.Description = $opt['desc'] }
    if ($opt.ContainsKey('window')) { $s.WindowStyle = $WIN[$opt['window']] }
    if ($opt.ContainsKey('hotkey')) { $s.Hotkey = $opt['hotkey'] }
  }
  $s.Save(); Say "OK CREATE $p"; exit 0
} catch { Say "FAIL CREATE $p"; exit 1 }
