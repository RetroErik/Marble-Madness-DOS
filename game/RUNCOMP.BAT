@echo off
rem Retro Erik using Codex
setlocal
if "%~1"=="" goto usage
if not exist "%~1" goto usage
pushd "%~dp0"
"%~1" --noprimaryconf --nolocalconf --conf "%~dp0COMPOS.CNF" -c "mount c ." -c "c:" -c "marble /c"
popd
exit /b
:usage
echo Run with the full path to DOSBox Staging:
echo RUNCOMP "C:\path\to\dosbox-staging\dosbox.exe"
echo Download: https://www.dosbox-staging.org/
exit /b 2
