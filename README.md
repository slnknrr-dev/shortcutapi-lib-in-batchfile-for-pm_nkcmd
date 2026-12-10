# shortcut: .lnk and .url shortcuts for nkcmd

| field | value |
|---|---|
| kind | package |
| name | shortcut |
| version | 0.1.0 |
| category | desktop |
| builds | js ps |
| abi | 1 |

Creates shortcuts (`.lnk`) and Internet shortcuts (`.url`) and reads them back field by field. A package for [nkcmd](https://github.com/slnknrr-dev/nkcmd-cli-in-batchfile-for-sysadmin), the command set for Windows in one batch file: it does nothing on its own, run it through `nkcmd`. Builds: JScript, PowerShell. nkcmd runs the faster build first and passes a command it lacks to the other one; `--help` comes from the build with more features (`nkcmd pm ls` shows them). `NKCMD_HOST=js` or `NKCMD_HOST=ps` puts that build first.

## Install

```bat
nkcmd pm add shortcut
```

From a local file instead of the index: `nkcmd pm add shortcut.nkpkg` (built by `build.cmd` or downloaded from the releases).

## Use

```
nkcmd shortcut <out.lnk> <target> [args] [workdir] [icon[,index]]   OK|FAIL CREATE <out>; errorlevel = failures
nkcmd shortcut <out.url> <url>                                       an Internet shortcut
nkcmd shortcut read <file.lnk|file.url>    TARGET|ARGS|WORKDIR|ICON|WINDOW|HOTKEY|DESC|URL <value>; errorlevel = lines

options for .lnk: --desc <text>  --window normal|max|min  --hotkey <keys, e.g. CTRL+ALT+N>
```

```bat
call nkcmd shortcut "%USERPROFILE%\Desktop\Notes.lnk" "%WinDir%\System32\notepad.exe" "" "%USERPROFILE%" --window max
for /f "tokens=1*" %%a in ('nkcmd shortcut read "%USERPROFILE%\Desktop\Notes.lnk"') do if "%%a" == "TARGET" echo %%b
```

`read` prints only the fields that are set. The value is the rest of the line after the field name.

From another batch file, call it with `call nkcmd shortcut ...`. `for /f` reads the output but loses the errorlevel; read the errorlevel from a direct `call`. An errorlevel below zero is an error of nkcmd or of the call: -1 bad arguments, -5 not supported by this Windows.

## Build and test

```bat
build.cmd                 :: dist\shortcut.nkpkg from every src\shortcut.<host>.bat; version from the table above
tests\test-shortcut.cmd      :: errorlevel = failed checks
```

Both use `nkcmd.cmd` from the `NKCMD` variable or from the nkcmd repository next to this one.

## Release

`.github/workflows/release.yml` tests and builds on every push to `main`. When the version in the table above has no release yet, it creates `v<version>` with `shortcut.nkpkg` and `SHA256SUMS` and tells the nkcmd index (optional secret `NKCMD_DISPATCH_TOKEN`; without it the index finds the release within 15 minutes). The repository carries the topic `nkcmd-package`.

## License

MIT, see [LICENSE](LICENSE).
