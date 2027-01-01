@echo off
rem ---------------------------------------------------------------------------
rem Regenerate ti_msp_dl_config.c / ti_msp_dl_config.h from coremark.syscfg
rem with the IAR compiler selected.
rem ---------------------------------------------------------------------------
setlocal

set "SYSCFG_CLI=E:\TI\sysconfig_1.28.0\sysconfig_cli.bat"
set "SDK_DIR=E:\TI\mspm0_sdk_2_12_00_08__all\mspm0_sdk_2_12_00_08"
set "PROJ_DIR=%~dp0"

if not exist "%SYSCFG_CLI%" (
    echo Could not find SysConfig: %SYSCFG_CLI%
    exit /b 1
)
if not exist "%SDK_DIR%\.metadata\product.json" (
    echo Could not find MSPM0 SDK product.json under %SDK_DIR%
    exit /b 1
)

call "%SYSCFG_CLI%" -o "%PROJ_DIR%." -s "%SDK_DIR%\.metadata\product.json" --compiler iar "%PROJ_DIR%coremark.syscfg"
if errorlevel 1 exit /b 1

rem The CLI also drops an IAR project-connection file in the output directory;
rem this project lists its sources explicitly, so remove it again.
if exist "%PROJ_DIR%SysConfig_Generated_Files.ipcf" del "%PROJ_DIR%SysConfig_Generated_Files.ipcf"
if exist "%PROJ_DIR%syscfg" rmdir /s /q "%PROJ_DIR%syscfg"

echo SysConfig files regenerated in %PROJ_DIR%
exit /b 0
