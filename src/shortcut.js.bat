@if (@X)==(@Y) @end /* shortcut: .lnk and .url shortcuts. nkcmd package, JScript build, ABI 1..1
@rem nkcmd-features: create read
@if not defined NKCMD_VER (@echo shortcut - part of nkcmd. Install it with: nkcmd pm add shortcut>&2&@echo.>&2&@"%WinDir%\System32\cscript.exe" //nologo //E:JScript "%~f0" shortcut --help 1>&2&@"%WinDir%\System32\cmd.exe" /D /C exit /b -1&@goto :eof)
@set /a ".shortcut.bad=((NKCMD_VER-1)|(1-NKCMD_VER))>>31"
@if not "%.shortcut.bad%" == "0" (@set ".shortcut.bad="&@echo shortcut: needs nkcmd ABI 1, this nkcmd has ABI %NKCMD_VER%>&2&@"%WinDir%\System32\cmd.exe" /D /C exit /b -5&@goto :eof)
@set ".shortcut.bad="
@if exist "%~dpn0.js" (@"%WinDir%\System32\cscript.exe" //nologo //E:JScript "%~dpn0.js" %*) else (@"%WinDir%\System32\cscript.exe" //nologo //E:JScript "%~f0" %*)
@goto :eof
*/
var A = WScript.Arguments, a = [], fso = new ActiveXObject("Scripting.FileSystemObject"), sh = new ActiveXObject("WScript.Shell");
for (var i = 1; i < A.length; i++) a.push(A(i));
function say(s) { try { WScript.StdOut.WriteLine(s); } catch (e) { s = String(s); for (var j = 0; j < s.length; j++) { try { WScript.StdOut.Write(s.charAt(j)); } catch (x) { WScript.StdOut.Write("?"); } } WScript.StdOut.WriteLine(""); } }
function fail(s) { WScript.StdErr.WriteLine("shortcut: " + s); WScript.Quit(-1); }
function help() {
  say("shortcut - .lnk and .url shortcuts");
  say("  shortcut <out.lnk> <target> [args] [workdir] [icon[,index]]   OK|FAIL CREATE <out>; errorlevel = failures");
  say("  shortcut <out.url> <url>                                       an Internet shortcut");
  say("  shortcut read <file.lnk|file.url>    TARGET|ARGS|WORKDIR|ICON|WINDOW|HOTKEY|DESC|URL <value>; errorlevel = lines");
  say("  options for .lnk: --desc <text>  --window normal|max|min  --hotkey <keys, e.g. CTRL+ALT+N>");
}
var rest = [], opt = {}, WIN = { normal: 1, max: 3, min: 7 }, WINNAME = { 1: "normal", 3: "max", 7: "min" };
for (var i = 0; i < a.length; i++) {
  if (a[i] == "--help" || a[i] == "-h" || a[i] == "/?" || a[i] == "-?") { help(); WScript.Quit(0); }
  if (a[i] == "--desc" || a[i] == "--window" || a[i] == "--hotkey") { if (i + 1 >= a.length) fail(a[i] + " needs a value"); opt[a[i].substr(2)] = a[++i]; }
  else if (a[i].substr(0, 2) == "--") fail("unknown option " + a[i]);
  else rest.push(a[i]);
}
if (!rest.length) fail("no shortcut (see: nkcmd shortcut --help)");
if (rest[0].toLowerCase() == "read") {
  if (!rest[1]) fail("read needs a file");
  var p = fso.GetAbsolutePathName(rest[1]), n = 0;
  if (!fso.FileExists(p)) fail("no such file: " + p);
  var s = sh.CreateShortcut(p);
  function out(k, v) { if (v !== "" && v != null) { say(k + " " + v); n++; } }
  if (/\.url$/i.test(p)) out("URL", s.TargetPath);
  else {
    out("TARGET", s.TargetPath); out("ARGS", s.Arguments); out("WORKDIR", s.WorkingDirectory);
    out("ICON", s.IconLocation == ",0" ? "" : s.IconLocation); out("WINDOW", WINNAME[s.WindowStyle] || s.WindowStyle); out("HOTKEY", s.Hotkey); out("DESC", s.Description);
  }
  WScript.Quit(n);
}
var p = fso.GetAbsolutePathName(rest[0]);
if (!/\.(lnk|url)$/i.test(p)) fail("the shortcut file must end with .lnk or .url");
if (!rest[1]) fail("no target");
if (opt.window && !WIN[opt.window]) fail("--window is normal, max or min");
try {
  var s = sh.CreateShortcut(p);
  if (/\.url$/i.test(p)) s.TargetPath = rest[1];
  else {
    s.TargetPath = fso.FileExists(rest[1]) || fso.FolderExists(rest[1]) ? fso.GetAbsolutePathName(rest[1]) : rest[1];
    if (rest[2] != null) s.Arguments = rest[2];
    if (rest[3] != null) s.WorkingDirectory = rest[3];
    if (rest[4] != null) s.IconLocation = rest[4];
    if (opt.desc != null) s.Description = opt.desc;
    if (opt.window) s.WindowStyle = WIN[opt.window];
    if (opt.hotkey) s.Hotkey = opt.hotkey;
  }
  s.Save();
  say("OK CREATE " + p);
  WScript.Quit(0);
} catch (e) { say("FAIL CREATE " + p); WScript.Quit(1); }
