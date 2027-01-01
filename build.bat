@echo off
rem ---------------------------------------------------------------------------
rem MSPM0L1306 CoreMark - command line build with IAR EWARM
rem
rem   build.bat              build Debug (official condition, all code in flash)
rem   build.bat FS           build FS    (flash + --function_sections, control)
rem   build.bat SRAM         build SRAM  (hottest functions copied to SRAM)
rem   build.bat clean [CFG]  clean the given configuration (default Debug)
rem
rem The .bin and .hex images are padded with 0xFF to an 8-byte aligned length
rem (required by MSPM0 flash programming).
rem ---------------------------------------------------------------------------
setlocal

set "IAR_ROOT=E:\IAR"
set "IARBUILD=%IAR_ROOT%\common\bin\iarbuild.exe"
set "IELFTOOL=%IAR_ROOT%\arm\bin\ielftool.exe"

set "PROJ_DIR=%~dp0"
set "PROJ=%PROJ_DIR%MSPM0L1306_CoreMark.ewp"
set "OUT_BASE=MSPM0L1306_CoreMark"
set "MODE=build"
set "CFG=Debug"
if /i "%~1"=="clean" (
    set "MODE=clean"
    if not "%~2"=="" set "CFG=%~2"
) else (
    if not "%~1"=="" set "CFG=%~1"
)
set "OUT_DIR=%PROJ_DIR%%CFG%\Exe"
set "LIST_DIR=%PROJ_DIR%%CFG%\List"

if not exist "%IARBUILD%" (
    echo Could not find iarbuild.exe at %IARBUILD%
    echo Update IAR_ROOT in this script.
    exit /b 1
)

if /i "%MODE%"=="clean" (
    "%IARBUILD%" "%PROJ%" -clean %CFG%
    exit /b %errorlevel%
)

echo Building configuration: %CFG%
rem Remove previous outputs so nothing stale survives an incremental/no-link build
if exist "%OUT_DIR%\%OUT_BASE%.out" del /q "%OUT_DIR%\%OUT_BASE%.out"
if exist "%OUT_DIR%\%OUT_BASE%.axf" del /q "%OUT_DIR%\%OUT_BASE%.axf"
if exist "%OUT_DIR%\%OUT_BASE%.hex" del /q "%OUT_DIR%\%OUT_BASE%.hex"
if exist "%OUT_DIR%\%OUT_BASE%.bin" del /q "%OUT_DIR%\%OUT_BASE%.bin"

"%IARBUILD%" "%PROJ%" -build %CFG%
if errorlevel 1 (
    echo.
    echo Build failed.
    exit /b 1
)

rem The linker output name is configurable (Linker > Output filename), so
rem accept either .out or .axf as the ELF produced by the build.
set "ELF="
if exist "%OUT_DIR%\%OUT_BASE%.axf" set "ELF=%OUT_DIR%\%OUT_BASE%.axf"
if not defined ELF if exist "%OUT_DIR%\%OUT_BASE%.out" set "ELF=%OUT_DIR%\%OUT_BASE%.out"
if not defined ELF (
    echo.
    echo Could not find a linker output ^(.out or .axf^) in %OUT_DIR%
    exit /b 1
)

rem .axf is the ARM/Keil naming for an ELF executable; keep both names in sync.
if /i "%ELF%"=="%OUT_DIR%\%OUT_BASE%.axf" (
    copy /Y "%OUT_DIR%\%OUT_BASE%.axf" "%OUT_DIR%\%OUT_BASE%.out" >nul
) else (
    copy /Y "%OUT_DIR%\%OUT_BASE%.out" "%OUT_DIR%\%OUT_BASE%.axf" >nul
)
if errorlevel 1 (
    echo.
    echo Could not mirror the .out/.axf file.
    exit /b 1
)

rem Raw binary of the flash image (starts at address 0x00000000)
"%IELFTOOL%" --bin "%ELF%" "%OUT_DIR%\%OUT_BASE%.bin"
if errorlevel 1 (
    echo.
    echo Could not create the raw binary file.
    exit /b 1
)

rem Pad the binary to an 8-byte aligned length and get the matching HEX fill end
set "FILL_END="
for /f "usebackq delims=" %%A in (`powershell -NoProfile -ExecutionPolicy Bypass -Command "$p='%OUT_DIR%\%OUT_BASE%.bin'; $b=[IO.File]::ReadAllBytes($p); $r=$b.Length %% 8; if ($r -ne 0) { $n=$b.Length + (8 - $r); $a=New-Object byte[] $n; [Array]::Copy($b,$a,$b.Length); for ($i=$b.Length; $i -lt $n; $i++) { $a[$i]=0xFF }; [IO.File]::WriteAllBytes($p,$a); Write-Host ('Padded bin: ' + $b.Length + ' -> ' + $n + ' bytes') }; $len=[IO.File]::ReadAllBytes($p).Length; Write-Output ('0x{0:X}' -f ($len-1))"`) do set "FILL_END=%%A"
if not defined FILL_END (
    echo.
    echo Could not pad the raw binary file.
    exit /b 1
)

rem Intel HEX padded with the same range so its length is 8-byte aligned too
"%IELFTOOL%" --ihex "--fill=0xFF;0x0-%FILL_END%" "%ELF%" "%OUT_DIR%\%OUT_BASE%.hex"
if errorlevel 1 (
    echo.
    echo Could not create the Intel HEX file.
    exit /b 1
)

echo.
echo Output:
echo   %OUT_DIR%\%OUT_BASE%.out
echo   %OUT_DIR%\%OUT_BASE%.axf
echo   %OUT_DIR%\%OUT_BASE%.hex
echo   %OUT_DIR%\%OUT_BASE%.bin
echo   %LIST_DIR%\%OUT_BASE%.map
exit /b 0
