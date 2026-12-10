@rem shortcut tests through nkcmd. Usage: tests\test-shortcut.cmd   (errorlevel = number of failed checks)
@rem Works on a temporary copy of nkcmd.cmd with its own LOCALAPPDATA.
@setlocal
@set "NK=%NKCMD%"
@if not defined NK set "NK=%~dp0..\..\..\nkcmd-cli-in-batchfile-for-sysadmin\main\nkcmd.cmd"
@set "T=%TEMP%\shortcut-test-%RANDOM%%RANDOM%"
@mkdir "%T%\lad"
@set "LOCALAPPDATA=%T%\lad"
@copy /y "%NK%" "%T%\nkcmd.cmd" >NUL
@set "N=%T%\nkcmd.cmd"
@set /a "FAILS=0, CHECKS=0"
@call "%~dp0..\build.cmd" >NUL
@call :rc 0 "build"
@call "%N%" pm add "%~dp0..\dist\shortcut.nkpkg" >NUL
@call :rc 0 "pm add"
@rem every check runs once per build: NKCMD_HOST puts that build first, and a command it lacks (-9) still reaches the other
@for %%H in (js ps) do @call :suite %%H
@set "NKCMD_HOST="
@echo # %CHECKS% checks, %FAILS% failed
@rmdir /s /q "%T%" 2>NUL
@endlocal&@exit /b %FAILS%

:suite
@set "NKCMD_HOST=%~1"
@echo # build: %~1
@call "%N%" pm ls >"%T%\o.txt"
@call :has "+%~1 " "the %~1 build is installed"
@call "%N%" shortcut --help >"%T%\o.txt"
@call :rc 0 "--help"
@call :first "shortcut - .lnk and .url shortcuts" "--help: first line"
@call "%N%" shortcut --no-such-option >NUL 2>NUL
@call :rc -1 "unknown option: -1"

@call "%N%" shortcut "%T%\my notes.lnk" "%WinDir%\System32\notepad.exe" "a b.txt" "%T%" --window max --desc "test link" >"%T%\o.txt"
@call :rc 0 "create .lnk: 0 failures"
@call :first "OK CREATE %T%\my notes.lnk" "create .lnk: line"
@call "%N%" shortcut read "%T%\my notes.lnk" >"%T%\o.txt"
@call :rc 5 "read: TARGET ARGS WORKDIR WINDOW DESC"
@call :has "ARGS a b.txt" "read: ARGS"
@call :has "WORKDIR %T%" "read: WORKDIR"
@call :has "WINDOW max" "read: WINDOW"
@call :has "DESC test link" "read: DESC"
@"%WinDir%\System32\findstr.exe" /i /l /c:"\notepad.exe" "%T%\o.txt" >NUL && (@call :ok "read: TARGET") || (@call :fail "read: TARGET")
@call "%N%" shortcut "%T%\site.url" https://example.com/ >NUL
@call "%N%" shortcut read "%T%\site.url" >"%T%\o.txt"
@call :first "URL https://example.com/" "Internet shortcut"
@call "%N%" shortcut "%T%\x.txt" notepad.exe >NUL 2>NUL
@call :rc -1 "a shortcut file needs .lnk or .url: -1"
@call "%N%" shortcut "%T%\x.lnk" notepad.exe --window huge >NUL 2>NUL
@call :rc -1 "a bad --window: -1"

@goto :eof

:rc
@set "GOT=%ERRORLEVEL%"
@if "%GOT%" == "%~1" (@call :ok "%~2") else (@call :fail "%~2 (errorlevel %GOT%)")
@goto :eof

:first
@set "GOT="
@set /p GOT=<"%T%\o.txt"
@if "%GOT%" == "%~1" (@call :ok "%~2") else (@call :fail "%~2 (got: %GOT%)")
@goto :eof

:lines
@for /f %%C in ('@type "%T%\o.txt" ^| "%WinDir%\System32\find.exe" /c /v ""') do @set "GOT=%%C"
@if "%GOT%" == "%~1" (@call :ok "%~2") else (@call :fail "%~2 (lines: %GOT%)")
@goto :eof

:has
@"%WinDir%\System32\findstr.exe" /l /c:"%~1" "%T%\o.txt" >NUL && (@call :ok "%~2") || (@call :fail "%~2")
@goto :eof

:ok
@set /a "CHECKS+=1"
@echo ok %CHECKS% - [%NKCMD_HOST%] %~1
@goto :eof

:fail
@set /a "CHECKS+=1, FAILS+=1"
@echo not ok %CHECKS% - [%NKCMD_HOST%] %~1
@goto :eof
