@echo off

set VITIS_BIN=D:\Vitis\2023.2\bin
set PROJ_DIR=%~dp0..
set BOOT_BIN=%PROJ_DIR%\output\BOOT.bin
set FSBL_ELF=%PROJ_DIR%\output\fsbl.elf

echo ======================================================================
echo   BURNING NEURAL SPIKE BOOT.BIN TO ZCU104 INTERNAL QSPI FLASH (32MB)
echo ======================================================================
echo Image : %BOOT_BIN%
echo FSBL  : %FSBL_ELF%
echo.

if not exist "%BOOT_BIN%" (
    echo [ERROR] %BOOT_BIN% not found! Please run build first.
    pause
    exit /b 1
)

if not exist "%FSBL_ELF%" (
    echo [ERROR] %FSBL_ELF% not found! Please run build first.
    pause
    exit /b 1
)

call "%VITIS_BIN%\program_flash.bat" -f "%BOOT_BIN%" -fsbl "%FSBL_ELF%" -flash_type qspi-x4-single -blank_check -verify -url tcp:localhost:3121

if %ERRORLEVEL% equ 0 (
    echo.
    echo ======================================================================
    echo   FLASH PROGRAMMING COMPLETED SUCCESSFULLY!
    echo   Switch SW6 to QSPI32 Mode:
    echo     SW6[1] = OFF (1)
    echo     SW6[2] = ON  (0)
    echo     SW6[3] = OFF (1)
    echo     SW6[4] = OFF (1)
    echo   Power cycle the board. Monitor 1 will display the live dashboard!
    echo ======================================================================
) else (
    echo.
    echo [ERROR] Flash programming failed.
    echo Please ensure the ZCU104 is connected, powered ON, and SW6 is set to JTAG (all ON).
)

pause
