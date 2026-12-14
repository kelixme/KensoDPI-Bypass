@echo off
set "LOCAL_VERSION=4.0.1"
set "ESC="
set "UI_RESET=%ESC%[0m"
set "UI_CYAN=%ESC%[96m"
set "UI_YELLOW=%ESC%[93m"
set "UI_GREEN=%ESC%[92m"
set "UI_RED=%ESC%[91m"
set "UI_DIM=%ESC%[90m"
set "UI_TEXT=%ESC%[38;2;220;220;220m"
set "UI_SEL=%ESC%[38;2;255;200;70m"
set "UI_BG_SEL=%ESC%[48;2;50;50;50m"
set "UI_BLOCK_GREEN=%ESC%[48;2;0;100;0m%ESC%[38;2;100;255;100m"
set "UI_BLOCK_RED=%ESC%[48;2;100;0;0m%ESC%[38;2;255;100;100m"
set "UI_ITEM_BG=%ESC%[48;2;24;24;24m"
set "UI_CLEAR=%ESC%[2K"
set "ARROW=>"
set "UI_SEP=%ESC%[96m──────────────────────────────────────────────────────────────────────%ESC%[0m"
set "UI_DASH=%ESC%[90m----------------------------------------------------------------------%ESC%[0m"

:: External commands
if "%~1"=="status_zapret" (
    call :test_service zapret soft
    call :tcp_enable
    exit /b
)

if "%~1"=="load_game_filter" (
    call :game_switch_status
    exit /b
)

if "%~1"=="load_youtube_ws" (
    call :youtube_ws_status
    exit /b
)

if "%~1"=="load_user_lists" (
    call :load_user_lists
    exit /b
)

if "%1"=="admin" (
    call :check_command chcp
    call :check_command find
    call :check_command findstr
    call :check_command netsh
    
    call :load_user_lists

    echo Started with admin rights
) else (
    call :check_extracted
    call :check_command powershell

    echo Requesting admin rights...
    powershell -NoProfile -Command "Start-Process 'cmd.exe' -ArgumentList '/c \"\"%~f0\" admin\"' -Verb RunAs"
    exit
)


:: MENU ================================
setlocal EnableDelayedExpansion
title ZAPRET SERVICE MANAGER v!LOCAL_VERSION!
set "KEYREAD=%~dp0utils\keyread.exe"
set "USE_KEYREAD=0"
call :ensure_keyread
if not defined menu_sel set "menu_sel=1"

:menu
call :menu_build
if !menu_sel! lss 1 set "menu_sel=1"
if !menu_sel! gtr 14 set "menu_sel=14"
call :menu_draw

:menu_key_loop
call :read_key
if "!key!"=="38" goto menu_up
if "!key!"=="40" goto menu_down
if "!key!"=="13" goto menu_activate
if "!key!"=="32" goto menu_activate
goto menu_key_loop

:menu_up
if !menu_sel! leq 1 goto menu_key_loop
set "old=!menu_sel!"
set /a menu_sel-=1
call :menu_draw_item !old!
call :menu_draw_item !menu_sel!
goto menu_key_loop

:menu_down
if !menu_sel! geq 14 goto menu_key_loop
set "old=!menu_sel!"
set /a menu_sel+=1
call :menu_draw_item !old!
call :menu_draw_item !menu_sel!
goto menu_key_loop

:menu_activate
set "act=!m_key_%menu_sel%!"
if "!act!"=="1" goto service_install
if "!act!"=="2" goto service_remove
if "!act!"=="3" goto service_status
if "!act!"=="4" goto open_list_editor
if "!act!"=="5" goto game_switch
if "!act!"=="6" goto ipset_switch
if "!act!"=="7" goto youtube_ws_switch
if "!act!"=="8" goto replace_active_fakes
if "!act!"=="9" goto ipset_update
if "!act!"=="10" goto hosts_update
if "!act!"=="11" goto service_diagnostics
if "!act!"=="12" goto run_tests
if "!act!"=="13" goto tgw_install
if "!act!"=="14" goto tgw_uninstall
goto menu_key_loop
:menu_exit
echo(%ESC%[?25h
exit /b

:open_list_editor
cls
set "EDITOR_FILE=%~dp0service-list-editor.cmd"
if not exist "%EDITOR_FILE%" set "EDITOR_FILE=%~dp0utils\service-list-editor.cmd"
if not exist "%EDITOR_FILE%" (
    call :PrintRed "service-list-editor.cmd not found."
    pause
    goto menu
)
if not exist "%~dp0utils\" mkdir "%~dp0utils" 2>nul
set "ED_SRC=%EDITOR_FILE%"
set "ED_DST=%~dp0utils\service-list-editor-run.cmd"
if exist "%ED_DST%" del /f /q "%ED_DST%" >nul 2>&1
powershell -NoProfile -ExecutionPolicy Bypass -EncodedCommand JABzAHIAYwA9ACQAZQBuAHYAOgBFAEQAXwBTAFIAQwAKACQAZABzAHQAPQAkAGUAbgB2ADoARQBEAF8ARABTAFQACgBpAGYAKAAtAG4AbwB0ACAAJABzAHIAYwAgAC0AbwByACAALQBuAG8AdAAgACgAVABlAHMAdAAtAFAAYQB0AGgAIAAtAEwAaQB0AGUAcgBhAGwAUABhAHQAaAAgACQAcwByAGMAKQApAHsAIABlAHgAaQB0ACAAMQAgAH0ACgAkAGUAbgBjAD0AWwBUAGUAeAB0AC4ARQBuAGMAbwBkAGkAbgBnAF0AOgA6AEcAZQB0AEUAbgBjAG8AZABpAG4AZwAoADgANgA2ACkACgAkAGwAaQBuAGUAcwA9AFsAUwB5AHMAdABlAG0ALgBDAG8AbABsAGUAYwB0AGkAbwBuAHMALgBHAGUAbgBlAHIAaQBjAC4ATABpAHMAdABbAHMAdAByAGkAbgBnAF0AXQAoAFsASQBPAC4ARgBpAGwAZQBdADoAOgBSAGUAYQBkAEEAbABsAEwAaQBuAGUAcwAoACQAcwByAGMALAAkAGUAbgBjACkAKQAKACQAaABhAHMARQBzAGMAPQAkAGYAYQBsAHMAZQAKAGYAbwByAGUAYQBjAGgAKAAkAGwAIABpAG4AIAAkAGwAaQBuAGUAcwApAHsAIABpAGYAKAAkAGwAIAAtAG0AYQB0AGMAaAAgACcAIgAyADcAIgBcAHMAKwBnAG8AdABvAFwAcwArAGUAeABpAHQAJwApAHsAIAAkAGgAYQBzAEUAcwBjAD0AJAB0AHIAdQBlACAAfQAgAH0ACgBpAGYAKAAtAG4AbwB0ACAAJABoAGEAcwBFAHMAYwApAHsACgAgACAAIAAgACQAbwB1AHQAPQBOAGUAdwAtAE8AYgBqAGUAYwB0ACAAJwBTAHkAcwB0AGUAbQAuAEMAbwBsAGwAZQBjAHQAaQBvAG4AcwAuAEcAZQBuAGUAcgBpAGMALgBMAGkAcwB0AFsAcwB0AHIAaQBuAGcAXQAnAAoAIAAgACAAIABmAG8AcgBlAGEAYwBoACgAJABsACAAaQBuACAAJABsAGkAbgBlAHMAKQB7AAoAIAAgACAAIAAgACAAIAAgACQAbwB1AHQALgBBAGQAZAAoACQAbAApAAoAIAAgACAAIAAgACAAIAAgAGkAZgAoACQAbAAgAC0AbQBhAHQAYwBoACAAJwAiADgAMQAiAFwAcwArAGcAbwB0AG8AXABzACsAZQB4AGkAdAAnACkAewAgACQAbwB1AHQALgBBAGQAZAAoACcAaQBmACAAIgAhAGsAZQB5ACEAIgA9AD0AIgAyADcAIgAgAGcAbwB0AG8AIABlAHgAaQB0ACcAKQAgAH0ACgAgACAAIAAgAH0ACgAgACAAIAAgACQAbABpAG4AZQBzAD0AJABvAHUAdAAKAH0ACgBmAG8AcgAoACQAaQA9ADAAOwAkAGkAIAAtAGwAdAAgACQAbABpAG4AZQBzAC4AQwBvAHUAbgB0ADsAJABpACsAKwApAHsACgAgACAAIAAgACQAbABpAG4AZQBzAFsAJABpAF0APQBbAHIAZQBnAGUAeABdADoAOgBSAGUAcABsAGEAYwBlACgAJABsAGkAbgBlAHMAWwAkAGkAXQAsACcAKAA/AGkAKQB0AGkAbQBlAG8AdQB0AFwAcwArAC8AdABcAHMAKwAyAFwAcwAqAD4AbgB1AGwAJwAsACcAcgBlAG0AIAB0AGkAbQBlAG8AdQB0ACcAKQAKACAAIAAgACAAJABsAGkAbgBlAHMAWwAkAGkAXQA9ACQAbABpAG4AZQBzAFsAJABpAF0ALgBSAGUAcABsAGEAYwBlACgAJwBRACEARQBTAEMAIQBbADkAMwBtAF0AIQBFAFMAQwAhAFsAMABtACcALAAnAFEAIAAvACAARQBzAGMAIQBFAFMAQwAhAFsAOQAzAG0AXQAhAEUAUwBDACEAWwAwAG0AJwApAAoAfQAKACQAZQB4AGkAdABJAGQAeAA9AC0AMQAKAGYAbwByACgAJABpAD0AMAA7ACQAaQAgAC0AbAB0ACAAJABsAGkAbgBlAHMALgBDAG8AdQBuAHQAOwAkAGkAKwArACkAewAgAGkAZgAoACQAbABpAG4AZQBzAFsAJABpAF0AIAAtAG0AYQB0AGMAaAAgACcAXgBcAHMAKgA6AGUAeABpAHQAXABzACoAJAAnACkAewAgACQAZQB4AGkAdABJAGQAeAA9ACQAaQA7ACAAYgByAGUAYQBrACAAfQAgAH0ACgBpAGYAKAAkAGUAeABpAHQASQBkAHgAIAAtAGcAZQAgADAAKQB7AAoAIAAgACAAIAAkAGUAbgBkAEkAZAB4AD0AJABsAGkAbgBlAHMALgBDAG8AdQBuAHQACgAgACAAIAAgAGYAbwByACgAJABqAD0AJABlAHgAaQB0AEkAZAB4ACsAMQA7ACQAagAgAC0AbAB0ACAAJABsAGkAbgBlAHMALgBDAG8AdQBuAHQAOwAkAGoAKwArACkAewAgAGkAZgAoACQAbABpAG4AZQBzAFsAJABqAF0AIAAtAG0AYQB0AGMAaAAgACcAXgA6AFsAQQAtAFoAYQAtAHoAMAAtADkAXwBdACcAKQB7ACAAJABlAG4AZABJAGQAeAA9ACQAagA7ACAAYgByAGUAYQBrACAAfQAgAH0ACgAgACAAIAAgACQAbwB1AHQAMgA9AE4AZQB3AC0ATwBiAGoAZQBjAHQAIAAnAFMAeQBzAHQAZQBtAC4AQwBvAGwAbABlAGMAdABpAG8AbgBzAC4ARwBlAG4AZQByAGkAYwAuAEwAaQBzAHQAWwBzAHQAcgBpAG4AZwBdACcACgAgACAAIAAgAGYAbwByACgAJABpAD0AMAA7ACQAaQAgAC0AbAB0ACAAJABlAHgAaQB0AEkAZAB4ADsAJABpACsAKwApAHsAIAAkAG8AdQB0ADIALgBBAGQAZAAoACQAbABpAG4AZQBzAFsAJABpAF0AKQAgAH0ACgAgACAAIAAgACQAbwB1AHQAMgAuAEEAZABkACgAJwA6AGUAeABpAHQAJwApAAoAIAAgACAAIAAkAG8AdQB0ADIALgBBAGQAZAAoACcAZQBjAGgAbwAoACEARQBTAEMAIQBbAD8AMgA1AGgAJwApAAoAIAAgACAAIAAkAG8AdQB0ADIALgBBAGQAZAAoACcAZQB4AGkAdAAgAC8AYgAgADAAJwApAAoAIAAgACAAIABmAG8AcgAoACQAaQA9ACQAZQBuAGQASQBkAHgAOwAkAGkAIAAtAGwAdAAgACQAbABpAG4AZQBzAC4AQwBvAHUAbgB0ADsAJABpACsAKwApAHsAIAAkAG8AdQB0ADIALgBBAGQAZAAoACQAbABpAG4AZQBzAFsAJABpAF0AKQAgAH0ACgAgACAAIAAgACQAbABpAG4AZQBzAD0AJABvAHUAdAAyAAoAfQAKAFsASQBPAC4ARgBpAGwAZQBdADoAOgBXAHIAaQB0AGUAQQBsAGwATABpAG4AZQBzACgAJABkAHMAdAAsACQAbABpAG4AZQBzAC4AVABvAEEAcgByAGEAeQAoACkALAAkAGUAbgBjACkACgBlAHgAaQB0ACAAMAA= >nul 2>nul
if exist "%ED_DST%" set "EDITOR_FILE=%ED_DST%"
chcp 866 > nul
pushd "%~dp0"
call "%EDITOR_FILE%"
cls
popd
chcp 437 > nul
title ZAPRET SERVICE MANAGER v%LOCAL_VERSION%
goto menu

:menu_build
call :ipset_switch_status
call :game_switch_status
call :youtube_ws_status
call :get_strategy_name
chcp 866 > nul

set "m_key_1=1"
set "m_row_1=7"
set "m_key_2=2"
set "m_row_2=8"
set "m_key_3=3"
set "m_row_3=9"
set "m_key_4=4"
set "m_row_4=11"
set "m_key_5=5"
set "m_row_5=12"
set "m_key_6=6"
set "m_row_6=13"
set "m_key_7=7"
set "m_row_7=14"
set "m_key_8=8"
set "m_row_8=15"
set "m_key_9=9"
set "m_row_9=17"
set "m_key_10=10"
set "m_row_10=18"
set "m_key_11=11"
set "m_row_11=20"
set "m_key_12=12"
set "m_row_12=21"
set "m_key_13=13"
set "m_row_13=23"
set "m_key_14=14"
set "m_row_14=24"

sc query "zapret" >nul 2>&1
if errorlevel 1 (
    set "m_name_1=[1] Установить службу"
) else (
    set "m_name_1=[1] Переустановить службу"
)
set "m_name_2=[2] Удалить службы"
set "m_name_3=[3] Проверить статус"
set "m_name_4=[4] Редактор списков"
set "m_name_5=[5] Игровой фильтр"
set "m_name_6=[6] IPSet фильтр"
set "m_name_7=[7] YouTube WS"
set "m_name_8=[8] Заменить активные фейки"
set "m_name_9=[9] Обновить список IPSet"
set "m_name_10=[10] Обновить hosts"
set "m_name_11=[11] Диагностика"
set "m_name_12=[12] Тесты"
set "m_name_13=[13] Установить сервис"
set "m_name_14=[14] Удалить сервис"
for /l %%i in (1,1,14) do call :menu_pad m_name_%%i

set "m_status_1="
if defined CurrentStrategyName set "m_status_1=[!UI_GREEN!!CurrentStrategyName!!UI_RESET!]"
set "m_status_2="
set "m_status_3="
set "m_status_4="
set "m_status_8="
set "m_status_9="
set "m_status_10="
set "m_status_11="
set "m_status_12="
set "m_status_14="

set "gf_text=выкл"
if /i "!GameFilterMode!"=="all" set "gf_text=вкл (TCP и UDP)"
if /i "!GameFilterMode!"=="tcp" set "gf_text=вкл (TCP)"
if /i "!GameFilterMode!"=="udp" set "gf_text=вкл (UDP)"
if /i "!GameFilterMode!"=="disabled" (
    set "badge=!UI_RED!!gf_text!!UI_RESET!"
) else (
    set "badge=!UI_GREEN!!gf_text!!UI_RESET!"
)
set "m_status_5=[!badge!]"

set "ip_text=!IPsetStatus!"
if /i "!IPsetStatus!"=="loaded" (
    set "badge=!UI_GREEN!!ip_text!!UI_RESET!"
) else if /i "!IPsetStatus!"=="any" (
    set "badge=!UI_CYAN!!ip_text!!UI_RESET!"
) else (
    set "badge=!UI_YELLOW!!ip_text!!UI_RESET!"
)
set "m_status_6=[!badge!]"

set "yt_text=!YoutubeWSMode!"
if /i "!YoutubeWSMode!"=="disabled" set "yt_text=выкл"
if /i "!YoutubeWSMode!"=="disabled" (
    set "badge=!UI_RED!!yt_text!!UI_RESET!"
) else (
    set "badge=!UI_GREEN!!yt_text!!UI_RESET!"
)
set "m_status_7=[!badge!]"

call :tgw_status
exit /b 0
:menu_pad
set "mp=!%~1!                                        "
set "%~1=!mp:~0,30!"
exit /b 0

:menu_draw
cls
echo(!UI_SEP!
echo( !UI_CYAN!ZAPRET SERVICE MANAGER !UI_DIM![!UI_RED!v%LOCAL_VERSION%!UI_DIM!]!UI_RESET!
echo(!UI_SEP!
echo( !UI_DIM!Используй !UI_YELLOW!стрелки!UI_DIM! для навигации, !UI_YELLOW!Enter!UI_DIM! для выбора!UI_RESET!
echo(!UI_DASH!
echo(!UI_CYAN!==== !UI_YELLOW!Сервис Zapret !UI_CYAN!===================================================!UI_RESET!
call :menu_draw_item 1
call :menu_draw_item 2
call :menu_draw_item 3
echo(    !UI_DIM!- !UI_RED!Настройки !UI_DIM!------------------------------------------------------!UI_RESET!
call :menu_draw_item 4
call :menu_draw_item 5
call :menu_draw_item 6
call :menu_draw_item 7
call :menu_draw_item 8
echo(    !UI_DIM!- !UI_RED!Обновления !UI_DIM!-----------------------------------------------------!UI_RESET!
call :menu_draw_item 9
call :menu_draw_item 10
echo(    !UI_DIM!- !UI_RED!Инструменты !UI_DIM!----------------------------------------------------!UI_RESET!
call :menu_draw_item 11
call :menu_draw_item 12
echo(!UI_CYAN!==== !UI_YELLOW!Сервис TgWsProxy !UI_CYAN!================================================!UI_RESET!
call :menu_draw_item 13
call :menu_draw_item 14
echo(!UI_DASH!
echo(!UI_SEP!
set "main_bar=  !UI_YELLOW![!UI_CYAN!Enter!UI_YELLOW!]!UI_RESET! выбрать"
echo(!main_bar!
echo(!UI_SEP!
echo(%ESC%[?25l
exit /b 0
:menu_draw_item
set "idx=%~1"
set "mname=!m_name_%idx%!"
set "mstat=!m_status_%idx%!"
set "mrow=!m_row_%idx%!"
if !idx!==!menu_sel! (
    echo(%ESC%[!mrow!;1H!UI_CLEAR!  !UI_SEL!!ARROW! !UI_BG_SEL!!UI_SEL!!mname!!UI_RESET!!mstat!!UI_RESET!
) else (
    echo(%ESC%[!mrow!;1H!UI_CLEAR!    !UI_TEXT!!mname!!UI_RESET!!mstat!!UI_RESET!
)
exit /b 0
:: LOAD USER LISTS =====================
:load_user_lists
set "LISTS_PATH=%~dp0lists\"

if not exist "%LISTS_PATH%ipset-exclude-user.txt" (
    echo 203.0.113.113/32>"%LISTS_PATH%ipset-exclude-user.txt"
)
if not exist "%LISTS_PATH%list-general-user.txt" (
    echo # Never leave this file empty>"%LISTS_PATH%list-general-user.txt"
    echo domain.example.abc>>"%LISTS_PATH%list-general-user.txt"
)
if not exist "%LISTS_PATH%list-exclude-user.txt" (
    echo domain.example.abc>"%LISTS_PATH%list-exclude-user.txt"
)

exit /b


:: TCP ENABLE ==========================
:tcp_enable
chcp 437 > nul
netsh interface tcp show global | findstr /i "timestamps" | findstr /i "enabled" > nul || netsh interface tcp set global timestamps=enabled > nul 2>&1
exit /b


:: STATUS ==============================
:service_status
cls
chcp 437 > nul

sc query "zapret" >nul 2>&1
if !errorlevel!==0 (
    for /f "tokens=2*" %%A in ('reg query "HKLM\System\CurrentControlSet\Services\zapret" /v zapret-discord-youtube 2^>nul') do echo Service strategy installed from "%%B"
)

call :test_service zapret
call :test_service WinDivert

set "BIN_PATH=%~dp0bin\"
if not exist "%BIN_PATH%\*.sys" (
    call :PrintRed "WinDivert64.sys file NOT found."
)
echo:

tasklist /FI "IMAGENAME eq winws2.exe" | find /I "winws2.exe" > nul
if !errorlevel!==0 (
    call :PrintGreen "Bypass (winws2.exe) is RUNNING."
) else (
    call :PrintRed "Bypass (winws2.exe) is NOT running."
)

pause
goto menu

:test_service
set "ServiceName=%~1"
set "ServiceStatus="

for /f "tokens=3 delims=: " %%A in ('sc query "%ServiceName%" ^| findstr /i "STATE"') do set "ServiceStatus=%%A"
set "ServiceStatus=%ServiceStatus: =%"

if "%ServiceStatus%"=="RUNNING" (
    if "%~2"=="soft" (
        echo "%ServiceName%" is ALREADY RUNNING as service, use "service.bat" and choose "Remove Services" first if you want to run standalone bat.
        pause
        exit /b
    ) else (
        echo "%ServiceName%" service is RUNNING.
    )
) else if "%ServiceStatus%"=="STOP_PENDING" (
    call :PrintYellow "!ServiceName! is STOP_PENDING, that may be caused by a conflict with another bypass. Run Diagnostics to try to fix conflicts"
) else if not "%~2"=="soft" (
    echo "%ServiceName%" service is NOT running.
)

exit /b


:: REMOVE ==============================
:service_remove
cls
chcp 65001 > nul

set SRVCNAME=zapret
sc query "!SRVCNAME!" >nul 2>&1
if !errorlevel!==0 (
    net stop %SRVCNAME%
    sc delete %SRVCNAME%
) else (
    echo Service "%SRVCNAME%" is not installed.
)

tasklist | findstr /I /L /C:"winws.exe" /C:"winws2.exe" > nul
if !errorlevel!==0 (
    taskkill /IM winws.exe /IM winws2.exe /F > nul 2>&1
)

sc query "WinDivert" >nul 2>&1
if !errorlevel!==0 (
    net stop "WinDivert"

    sc query "WinDivert" >nul 2>&1
    if !errorlevel!==0 (
        sc delete "WinDivert"
    )
)
net stop "WinDivert14" >nul 2>&1
sc delete "WinDivert14" >nul 2>&1

pause
goto menu


:: INSTALL =============================
:service_install
chcp 437 > nul

:: Main
cd /d "%~dp0"
set "BIN_PATH=%~dp0bin\"
set "LISTS_PATH=%~dp0lists\"

:: Searching for .bat files in current folder, except files that start with "service"
call :get_strategy_name
set "PICK_use_active=1"
set "PICK_count=0"
for /f "delims=" %%F in ('powershell -NoProfile -Command "Get-ChildItem -LiteralPath '.' -Filter '*.bat' | Where-Object { $_.Name -notlike 'service*' } | Sort-Object { [Regex]::Replace($_.Name, '(\d+)', { $args[0].Value.PadLeft(8, '0') }) } | ForEach-Object { $_.Name }"') do (
    set /a PICK_count+=1
    set "PICK_val_!PICK_count!=%%F"
    set "PICK_label_!PICK_count!=!PICK_count!. %%F"
    set "PICK_active_!PICK_count!=0"
    if /i "%%~nF"=="!CurrentStrategyName!" set "PICK_active_!PICK_count!=1"
)

if !PICK_count! equ 0 (
    cls
    call :PrintYellow "No strategy .bat files found in the current folder."
    pause
    goto menu
)

set "PICK_kind=strategy"
call :pick_menu
if !PICK_index! equ 0 goto menu

set "selectedFile=!PICK_value!"
cls

:: Parsing args
call :youtube_ws_status
set "args=--chdir"
set "capture=0"
set QUOTE="

for /f "usebackq tokens=*" %%a in ("!selectedFile!") do (
    set "line=%%a"
    if !capture!==0 if /i "!line:~0,6!"=="start " (
        set "tail=!line:*winws2.exe"=!"
        if not "!tail!"=="!line!" (
            set "line=!tail!"
            set "capture=1"
        )
    )

    if !capture!==1 (
        if "!line:~-1!"=="^" (
            set "line=!line:~0,-1!"
        ) else (
            set "capture=2"
        )
        if "!line:~0,1!"==" " set "line=!line:~1!"
        if "!line:~-1!"==" " set "line=!line:~0,-1!"

        set "line=!line:%%BIN%%=.\!"
        set "line=!line:%%LISTS%%=..\lists\!"
        set "line=!line:%%LUA%%=..\lua\!"
        set "line=!line:%%GameFilter%%=%GameFilter%!"
        set "line=!line:%%GameFilterTCP%%=%GameFilterTCP%!"
        set "line=!line:%%GameFilterUDP%%=%GameFilterUDP%!"
        set "line=!line:%%YoutubeWSOptions%%=%YoutubeWSOptions%!"
        set "line=!line:%%YoutubeWSProfile%%=%YoutubeWSProfile%!"
        set "args=!args! !line!"
    )
)

if not !capture!==2 (
    echo Could not read the winws2 command from "!selectedFile!".
    pause
    goto menu
)
set "ARGS=!args:%QUOTE%=\%QUOTE%!"

:: Creating service with parsed args
call :tcp_enable

echo Final args: !ARGS!
set SRVCNAME=zapret

net stop %SRVCNAME% >nul 2>&1
sc delete %SRVCNAME% >nul 2>&1
sc create %SRVCNAME% binPath= "\"!BIN_PATH!winws2.exe\" !ARGS!" DisplayName= "zapret" start= auto
sc description %SRVCNAME% "Zapret DPI bypass software"
sc start %SRVCNAME%
for %%F in ("!selectedFile!") do (
    set "filename=%%~nF"
)
reg add "HKLM\System\CurrentControlSet\Services\zapret" /v zapret-discord-youtube /t REG_SZ /d "!filename!" /f

goto menu


:: DIAGNOSTICS =========================
:service_diagnostics
chcp 437 > nul
cls

:: Zapret path
call :PrintGreen "Zapret is installed in: '%~dp0'"
echo:

:: Base Filtering Engine
sc query BFE | findstr /I "RUNNING" > nul
if !errorlevel!==0 (
    call :PrintGreen "Base Filtering Engine check passed"
) else (
    call :PrintRed "[X] Base Filtering Engine is not running. This service is required for zapret to work"
)
echo:

:: Proxy check
set "proxyEnabled=0"
set "proxyServer="

for /f "tokens=2*" %%A in ('reg query "HKCU\Software\Microsoft\Windows\CurrentVersion\Internet Settings" /v ProxyEnable 2^>nul ^| findstr /i "ProxyEnable"') do (
    if "%%B"=="0x1" set "proxyEnabled=1"
)

if !proxyEnabled!==1 (
    for /f "tokens=2*" %%A in ('reg query "HKCU\Software\Microsoft\Windows\CurrentVersion\Internet Settings" /v ProxyServer 2^>nul ^| findstr /i "ProxyServer"') do (
        set "proxyServer=%%B"
    )
    
    call :PrintYellow "[?] System proxy is enabled: !proxyServer!"
    call :PrintYellow "Make sure it's valid or disable it if you don't use a proxy"
) else (
    call :PrintGreen "Proxy check passed"
)
echo:

:: TCP timestamps check
netsh interface tcp show global | findstr /i "timestamps" | findstr /i "enabled" > nul
if !errorlevel!==0 (
    call :PrintGreen "TCP timestamps check passed"
) else (
    call :PrintYellow "[?] TCP timestamps are disabled. Enabling timestamps..."
    netsh interface tcp set global timestamps=enabled > nul 2>&1
    if !errorlevel!==0 (
        call :PrintGreen "TCP timestamps successfully enabled"
    ) else (
        call :PrintRed "[X] Failed to enable TCP timestamps"
    )
)
echo:

:: AdguardSvc.exe
tasklist /FI "IMAGENAME eq AdguardSvc.exe" | find /I "AdguardSvc.exe" > nul
if !errorlevel!==0 (
    call :PrintRed "[X] Adguard process found. Adguard may cause problems with Discord"
    call :PrintRed "https://github.com/Flowseal/zapret-discord-youtube/issues/417"
) else (
    call :PrintGreen "Adguard check passed"
)
echo:

:: Killer
sc query | findstr /I "Killer" > nul
if !errorlevel!==0 (
    call :PrintRed "[X] Killer services found. Killer conflicts with zapret"
    call :PrintRed "https://github.com/Flowseal/zapret-discord-youtube/issues/2512#issuecomment-2821119513"
) else (
    call :PrintGreen "Killer check passed"
)
echo:

:: Intel Connectivity Network Service
sc query | findstr /I "Intel" | findstr /I "Connectivity" | findstr /I "Network" > nul
if !errorlevel!==0 (
    call :PrintRed "[X] Intel Connectivity Network Service found. It conflicts with zapret"
    call :PrintRed "https://github.com/ValdikSS/GoodbyeDPI/issues/541#issuecomment-2661670982"
) else (
    call :PrintGreen "Intel Connectivity check passed"
)
echo:

:: Check Point
set "checkpointFound=0"
sc query | findstr /I "TracSrvWrapper" > nul
if !errorlevel!==0 (
    set "checkpointFound=1"
)

sc query | findstr /I "EPWD" > nul
if !errorlevel!==0 (
    set "checkpointFound=1"
)

if !checkpointFound!==1 (
    call :PrintRed "[X] Check Point services found. Check Point conflicts with zapret"
    call :PrintRed "Try to uninstall Check Point"
) else (
    call :PrintGreen "Check Point check passed"
)
echo:

:: SmartByte
sc query | findstr /I "SmartByte" > nul
if !errorlevel!==0 (
    call :PrintRed "[X] SmartByte services found. SmartByte conflicts with zapret"
    call :PrintRed "Try to uninstall or disable SmartByte through services.msc"
) else (
    call :PrintGreen "SmartByte check passed"
)
echo:

:: Cyrillic path
powershell -NoProfile -Command "if ('%~dp0' -match '[\u0430-\u044F\u0410-\u042F\u0451\u0401]') { exit 0 } else { exit 1 }"
if !errorlevel!==0 (
    call :PrintYellow "[?] The path where Zapret is installed contains Cyrillic characters"
    call :PrintYellow "If bypass doesn't work, try to move Zapret to another directory, for example in C:\zapret"
) else (
    call :PrintGreen "Cyrillic path check passed"
)
echo:

:: OneDrive
if defined OneDrive (
    echo %~dp0\ | findstr /I /C:"%OneDrive%\\" > nul
    if !errorlevel!==0 (
        call :PrintRed "[X] Zapret is installed in a OneDrive folder"
        call :PrintRed "If bypass doesn't work, try to move Zapret to another directory, for example in C:\zapret"
    ) else (
        call :PrintGreen "OneDrive check passed"
    )
) else (
    call :PrintGreen "OneDrive check passed"
)
echo:

:: WinDivert64.sys file
set "BIN_PATH=%~dp0bin\"
if not exist "%BIN_PATH%\*.sys" (
    call :PrintRed "WinDivert64.sys file NOT found."
    echo:
)

:: VPN
set "VPN_SERVICES="
sc query | findstr /I "VPN HappService" > nul
if !errorlevel!==0 (
    for /f "tokens=2 delims=:" %%A in ('sc query ^| findstr /I "VPN HappService"') do (
        if not defined VPN_SERVICES (
            set "VPN_SERVICES=!VPN_SERVICES!%%A"
        ) else (
            set "VPN_SERVICES=!VPN_SERVICES!,%%A"
        )
    )
    call :PrintYellow "[?] VPN services found:!VPN_SERVICES!. Some VPNs can conflict with zapret"
    call :PrintYellow "Make sure that all VPNs are disabled"
) else (
    call :PrintGreen "VPN check passed"
)
echo:

:: DNS
set "dohfound=0"
for /f "delims=" %%a in ('powershell -NoProfile -Command "Get-ChildItem -Recurse -Path 'HKLM:System\CurrentControlSet\Services\Dnscache\InterfaceSpecificParameters\' | Get-ItemProperty | Where-Object { $_.DohFlags -gt 0 } | Measure-Object | Select-Object -ExpandProperty Count"') do (
    if %%a gtr 0 (
        set "dohfound=1"
    )
)
if !dohfound!==0 (
    call :PrintYellow "[?] Make sure you have configured secure DNS in a browser with some non-default DNS service provider,"
    call :PrintYellow "If you use Windows 11 you can configure encrypted DNS in the Settings to hide this warning"
) else (
    call :PrintGreen "Secure DNS check passed"
)
echo:

:: Hosts file check
set "hostsFile=%SystemRoot%\System32\drivers\etc\hosts"
if exist "%hostsFile%" (
    set "yt_found=0"
    >nul 2>&1 findstr /I "youtube.com" "%hostsFile%" && set "yt_found=1"
    >nul 2>&1 findstr /I "youtu.be" "%hostsFile%" && set "yt_found=1"
    if !yt_found!==1 (
        call :PrintYellow "[?] Your hosts file contains entries for youtube.com or youtu.be. This may cause problems with YouTube access"
    )
)

:: WinDivert conflict
tasklist /FI "IMAGENAME eq winws2.exe" | find /I "winws2.exe" > nul
set "winws_running=!errorlevel!"

sc query "WinDivert" | findstr /I "RUNNING STOP_PENDING" > nul
set "windivert_running=!errorlevel!"

if !winws_running! neq 0 if !windivert_running!==0 (
    call :PrintYellow "[?] winws2.exe is not running but WinDivert service is active. Attempting to delete WinDivert..."
    
    net stop "WinDivert" >nul 2>&1
    sc delete "WinDivert" >nul 2>&1
    sc query "WinDivert" >nul 2>&1
    if !errorlevel!==0 (
        call :PrintRed "[X] Failed to delete WinDivert. Checking for conflicting services..."
        
        set "conflicting_services=GoodbyeDPI"
        set "found_conflict=0"
        
        for %%s in (!conflicting_services!) do (
            sc query "%%s" >nul 2>&1
            if !errorlevel!==0 (
                call :PrintYellow "[?] Found conflicting service: %%s. Stopping and removing..."
                net stop "%%s" >nul 2>&1
                sc delete "%%s" >nul 2>&1
                if !errorlevel!==0 (
                    call :PrintGreen "Successfully removed service: %%s"
                ) else (
                    call :PrintRed "[X] Failed to remove service: %%s"
                )
                set "found_conflict=1"
            )
        )
        
        if !found_conflict!==0 (
            call :PrintRed "[X] No conflicting services found. Check manually if any other bypass is using WinDivert."
        ) else (
            call :PrintYellow "[?] Attempting to delete WinDivert again..."

            net stop "WinDivert" >nul 2>&1
            sc delete "WinDivert" >nul 2>&1
            sc query "WinDivert" >nul 2>&1
            if !errorlevel! neq 0 (
                call :PrintGreen "WinDivert successfully deleted after removing conflicting services"
            ) else (
                call :PrintRed "[X] WinDivert still cannot be deleted. Check manually if any other bypass is using WinDivert."
            )
        )
    ) else (
        call :PrintGreen "WinDivert successfully removed"
    )
    
    echo:
)

:: Conflicting bypasses
set "conflicting_services=GoodbyeDPI discordfix_zapret winws1 winws2"
set "found_any_conflict=0"
set "found_conflicts="

for %%s in (!conflicting_services!) do (
    sc query "%%s" >nul 2>&1
    if !errorlevel!==0 (
        if "!found_conflicts!"=="" (
            set "found_conflicts=%%s"
        ) else (
            set "found_conflicts=!found_conflicts! %%s"
        )
        set "found_any_conflict=1"
    )
)

if !found_any_conflict!==1 (
    call :PrintRed "[X] Conflicting bypass services found: !found_conflicts!"
    
    set "CHOICE="
    set /p "CHOICE=Do you want to remove these conflicting services? (Y/N) (default: N) "
    if "!CHOICE!"=="" set "CHOICE=N"
    if "!CHOICE!"=="y" set "CHOICE=Y"
    
    if /i "!CHOICE!"=="Y" (
        for %%s in (!found_conflicts!) do (
            call :PrintYellow "Stopping and removing service: %%s"
            net stop "%%s" >nul 2>&1
            sc delete "%%s" >nul 2>&1
            if !errorlevel!==0 (
                call :PrintGreen "Successfully removed service: %%s"
            ) else (
                call :PrintRed "[X] Failed to remove service: %%s"
            )
        )

        net stop "WinDivert" >nul 2>&1
        sc delete "WinDivert" >nul 2>&1
        net stop "WinDivert14" >nul 2>&1
        sc delete "WinDivert14" >nul 2>&1
    )
    
    echo:
)

:: Discord cache clearing
set "CHOICE="
set /p "CHOICE=Do you want to clear the Discord cache (Stable, PTB, Canary, Development)? (Y/N) (default: Y) "
if "!CHOICE!"=="" set "CHOICE=Y"
if "!CHOICE!"=="y" set "CHOICE=Y"

if /i "!CHOICE!"=="Y" (
    set "discordFound=0"
    if exist "%APPDATA%\discord\" (
        set "discordFound=1"
        call :clear_discord_cache "Discord.exe" "Discord" "%APPDATA%\discord"
    )
    if exist "%APPDATA%\discordptb\" (
        set "discordFound=1"
        call :clear_discord_cache "DiscordPTB.exe" "Discord PTB" "%APPDATA%\discordptb"
    )
    if exist "%APPDATA%\discordcanary\" (
        set "discordFound=1"
        call :clear_discord_cache "DiscordCanary.exe" "Discord Canary" "%APPDATA%\discordcanary"
    )
    if exist "%APPDATA%\discorddevelopment\" (
        set "discordFound=1"
        call :clear_discord_cache "DiscordDevelopment.exe" "Discord Development" "%APPDATA%\discorddevelopment"
    )
    if !discordFound! equ 0 call :PrintRed "Discord installations were not found"
    set "discordFound="
)
echo:

pause
goto menu


:: GAME SWITCH ========================
:game_switch_status
chcp 437 > nul

set "gameFlagFile=%~dp0utils\game_filter.enabled"
set "GameFilterMode=disabled"
set "GameFilterTCPRange=1024-65535"
set "GameFilterUDPRange=1024-65535"
set "GameFilterStatus=disabled"
set "GameFilter=12"
set "GameFilterTCP=12"
set "GameFilterUDP=12"

if not exist "%gameFlagFile%" exit /b

set "GameFilterTCPCandidate="
set "GameFilterUDPCandidate="
for /f "usebackq tokens=1,* delims==" %%A in ("%gameFlagFile%") do (
    if /i "%%A"=="mode" set "GameFilterMode=%%B"
    if /i "%%A"=="all" set "GameFilterMode=all"
    if /i "%%A"=="udp" (
        if "%%B"=="" (set "GameFilterMode=udp") else set "GameFilterUDPCandidate=%%B"
    )
    if /i "%%A"=="tcp" (
        if "%%B"=="" (set "GameFilterMode=tcp") else set "GameFilterTCPCandidate=%%B"
    )
)

call :validate_game_filter_range "%GameFilterTCPCandidate%"
if defined ValidatedGameFilterRange set "GameFilterTCPRange=%ValidatedGameFilterRange%"
call :validate_game_filter_range "%GameFilterUDPCandidate%"
if defined ValidatedGameFilterRange set "GameFilterUDPRange=%ValidatedGameFilterRange%"

if /i "%GameFilterMode%"=="all" (
    set "GameFilterStatus=enabled (TCP and UDP)"
    set "GameFilter=%GameFilterTCPRange%"
    set "GameFilterTCP=%GameFilterTCPRange%"
    set "GameFilterUDP=%GameFilterUDPRange%"
) else if /i "%GameFilterMode%"=="tcp" (
    set "GameFilterStatus=enabled (TCP)"
    set "GameFilter=%GameFilterTCPRange%"
    set "GameFilterTCP=%GameFilterTCPRange%"
    set "GameFilterUDP=12"
) else if /i "%GameFilterMode%"=="udp" (
    set "GameFilterStatus=enabled (UDP)"
    set "GameFilter=%GameFilterUDPRange%"
    set "GameFilterTCP=12"
    set "GameFilterUDP=%GameFilterUDPRange%"
) else (
    set "GameFilterMode=disabled"
)
exit /b


:game_switch
call :game_switch_status
chcp 866 > nul

set "SM_title=ZAPRET SERVICE MANAGER - Игровой фильтр"
set "SM_sel=1"
set "SM_count=8"

set "SM_key_1=1"
set "SM_name_1=[1] Выключить"
set "SM_status_1="
if /i "!GameFilterMode!"=="disabled" set "SM_status_1=   !UI_GREEN!* активен!UI_RESET!"

set "SM_key_2=2"
set "SM_name_2=[2] TCP и UDP"
set "SM_status_2="
if /i "!GameFilterMode!"=="all" set "SM_status_2=   !UI_GREEN!* активен!UI_RESET!"

set "SM_key_3=3"
set "SM_name_3=[3] TCP"
set "SM_status_3="
if /i "!GameFilterMode!"=="tcp" set "SM_status_3=   !UI_GREEN!* активен!UI_RESET!"

set "SM_key_4=4"
set "SM_name_4=[4] UDP"
set "SM_status_4="
if /i "!GameFilterMode!"=="udp" set "SM_status_4=   !UI_GREEN!* активен!UI_RESET!"

set "SM_key_5=5"
set "SM_name_5=[5] Изменить диапазон TCP"
set "SM_status_5=   !UI_YELLOW![!GameFilterTCPRange!]!UI_RESET!"

set "SM_key_6=6"
set "SM_name_6=[6] Изменить диапазон UDP"
set "SM_status_6=   !UI_YELLOW![!GameFilterUDPRange!]!UI_RESET!"

set "SM_key_7=7"
set "SM_name_7=[7] Изменить диапазоны TCP и UDP"
set "SM_status_7="

set "SM_key_8=8"
set "SM_name_8=[0] Назад"
set "SM_status_8="

call :simple_menu
if "!SM_choice!"=="8" goto menu
if "!SM_choice!"=="__BACK__" goto menu

if "!SM_choice!"=="1" set "GameFilterMode=disabled"
if "!SM_choice!"=="2" set "GameFilterMode=all"
if "!SM_choice!"=="3" set "GameFilterMode=tcp"
if "!SM_choice!"=="4" set "GameFilterMode=udp"
set "RangeInputFailed=0"
if "!SM_choice!"=="5" call :change_game_filter_range tcp
if "!SM_choice!"=="6" call :change_game_filter_range udp
if "!SM_choice!"=="7" call :change_game_filter_range all
if "!RangeInputFailed!"=="1" goto game_switch

cls
echo.
call :save_game_filter_settings
call :PrintYellow "Перезапустите zapret, чтобы применить изменения"
pause
goto game_switch


:change_game_filter_range
set "RangeInputFailed=0"
set "GameFilterRangeInput="
chcp 866 > nul
cls
echo(!UI_SEP!
echo(  !UI_CYAN!Игровой фильтр - смена диапазона портов!UI_RESET!
echo(!UI_SEP!
echo(  Изменение портов для %~1
echo(  Пример: 1024-1934,1936-65535, по умолчанию: 1024-65535
echo(
echo(  !UI_DIM![Esc / Q] назад!UI_RESET!
set "rangeInput="
call :range_input_redraw

:range_input_loop
call :read_key
if not defined key goto range_input_loop
if "!key!"=="13" goto range_input_done
if "!key!"=="27" goto range_input_cancel
if "!key!"=="81" goto range_input_cancel
if "!key!"=="8" goto range_input_backspace
if !key! geq 48 if !key! leq 57 goto range_input_digit
if !key! geq 96 if !key! leq 105 goto range_input_numpad
if "!key!"=="188" goto range_input_comma
if "!key!"=="189" goto range_input_minus
if "!key!"=="110" goto range_input_comma
goto range_input_loop

:range_input_digit
set /a rdigit=key-48
set "rangeInput=!rangeInput!!rdigit!"
goto range_input_show

:range_input_numpad
set /a rdigit=key-96
set "rangeInput=!rangeInput!!rdigit!"
goto range_input_show

:range_input_comma
set "rangeInput=!rangeInput!,"
goto range_input_show

:range_input_minus
set "rangeInput=!rangeInput!-"
goto range_input_show

:range_input_backspace
if defined rangeInput set "rangeInput=!rangeInput:~0,-1!"
goto range_input_show

:range_input_show
call :range_input_redraw
goto range_input_loop

:range_input_cancel
set "RangeInputFailed=1"
exit /b

:range_input_done
set "GameFilterRangeInput=!rangeInput!"
call :validate_game_filter_range "%GameFilterRangeInput%"
if not defined ValidatedGameFilterRange (
    call :PrintRed "Неверный ввод. Введите корректные порты/диапазоны."
    pause
    set "RangeInputFailed=1"
    exit /b
)

if /i "%~1"=="tcp" set "GameFilterTCPRange=%ValidatedGameFilterRange%"
if /i "%~1"=="udp" set "GameFilterUDPRange=%ValidatedGameFilterRange%"
if /i "%~1"=="all" (
    set "GameFilterTCPRange=%ValidatedGameFilterRange%"
    set "GameFilterUDPRange=%ValidatedGameFilterRange%"
)
exit /b

:range_input_redraw
echo(%ESC%[8;1H!UI_CLEAR!  Введите порты/диапазоны: !rangeInput!
exit /b 0

:validate_game_filter_range
set "ValidatedGameFilterRange="
setlocal EnableDelayedExpansion
set "GameFilterRangeToValidate=%~1"
set "GameFilterRangeToValidate=!GameFilterRangeToValidate: =!"
if not defined GameFilterRangeToValidate exit /b
for %%A in ("!GameFilterRangeToValidate:,=" "!") do (
    call :gf_validate_item "%%~A"
    if not defined GameFilterRangeItemValid exit /b
)
endlocal & set "ValidatedGameFilterRange=%GameFilterRangeToValidate%"
exit /b


:gf_validate_item
set "GameFilterRangeItemValid="
setlocal EnableDelayedExpansion
set "GameFilterRangeItem=%~1"

echo(!GameFilterRangeItem!| findstr /r /x /c:"[1-9][0-9]*" /c:"[1-9][0-9]*-[1-9][0-9]*" > nul || exit /b
for /f "tokens=1,2 delims=-" %%A in ("!GameFilterRangeItem!") do (
    set "GameFilterRangeStart=%%A"
    set "GameFilterRangeEnd=%%B"
)
if not defined GameFilterRangeEnd set "GameFilterRangeEnd=!GameFilterRangeStart!"

if not "!GameFilterRangeStart:~5,1!"=="" exit /b
if not "!GameFilterRangeEnd:~5,1!"=="" exit /b
set /a GameFilterRangeStartNumber=GameFilterRangeStart, GameFilterRangeEndNumber=GameFilterRangeEnd
if !GameFilterRangeStartNumber! gtr 65535 exit /b
if !GameFilterRangeEndNumber! gtr 65535 exit /b
if !GameFilterRangeStartNumber! gtr !GameFilterRangeEndNumber! exit /b

endlocal & set "GameFilterRangeItemValid=1"
exit /b


:save_game_filter_settings
>"%gameFlagFile%" (
    echo mode=%GameFilterMode%
    echo tcp=%GameFilterTCPRange%
    echo udp=%GameFilterUDPRange%
)
exit /b


:: YOUTUBE WS ===========================
:youtube_ws_status
set "YoutubeWSFile=%~dp0utils\youtube_ws.enabled"
set "YoutubeWSRequestedMode="
set "YoutubeWSMode="
set "YoutubeWSModeCount=0"
set "YoutubeWSOptions="
set "YoutubeWSProfile="

for /f "tokens=2 delims==" %%A in ('findstr /i /r /x /c:"mode=[a-z][a-z0-9-]*" "%YoutubeWSFile%" 2^>nul') do set "YoutubeWSRequestedMode=%%A"
if not exist "%YoutubeWSFile%" set "YoutubeWSRequestedMode=ws-disorder"

:: Mode name, ClientHello actions, optional global argument.
call :youtube_ws_mode disabled
call :youtube_ws_mode ws-fake "--lua-desync=fake:blob=gz:tcp_seq=-10000:tcp_ack=-66000:ip_id=zero:repeats=5 --lua-desync=multidisorder:pos=1,midsld:ip_id=zero" "--blob=gz:0x00000000"
call :youtube_ws_mode ws-disorder "--lua-desync=multidisorder:pos=1,midsld-1:ip_id=zero"
call :youtube_ws_mode ws-disorder2 "--lua-desync=multidisorder:pos=1,sld+2,midsld+2,endhost-3:ip_id=zero"

if not exist "%YoutubeWSFile%" call :save_youtube_ws_settings
if /i "%YoutubeWSMode%"=="disabled" exit /b 0

:: Both launch paths resolve these Lua files from bin.
set "YoutubeWSOptions=--wf-tcp-empty=1 --ipcache-hostname=1 --lua-init=@"..\lua\wssize-compensate.lua" --lua-init=@"..\lua\wssize-retry.lua""
if defined YoutubeWSExtra set "YoutubeWSOptions=%YoutubeWSOptions% %YoutubeWSExtra%"
set "YoutubeWSProfile=--name=GooglevideoWS --filter-tcp=443 --hostlist-domains=googlevideo.com --payload=all --in-range=-s1 --lua-desync=wssize_first_retry --lua-desync=wssize_compensate --in-range=x --lua-desync=wssize:wsize=1:scale=1 --payload=tls_client_hello %YoutubeWSActions% --new"
exit /b 0


:youtube_ws_mode
set /a YoutubeWSModeCount+=1
set "YoutubeWSMode%YoutubeWSModeCount%=%~1"
if /i not "%YoutubeWSRequestedMode%"=="%~1" (
    if defined YoutubeWSMode exit /b 0
    if /i not "%~1"=="disabled" exit /b 0
)
set "YoutubeWSMode=%~1"
set "YoutubeWSActions=%~2"
set "YoutubeWSExtra=%~3"
exit /b 0


:youtube_ws_switch
call :youtube_ws_status
chcp 866 > nul

set "yt_cur=!YoutubeWSMode!"
if /i "!yt_cur!"=="disabled" set "yt_cur=выключено"
set "SM_title=ZAPRET SERVICE MANAGER - YouTube WS"
set "SM_sel=1"
set "SM_count=!YoutubeWSModeCount!"
for /l %%N in (1,1,!YoutubeWSModeCount!) do (
    set "SM_key_%%N=!YoutubeWSMode%%N!"
    set "yt_name=!YoutubeWSMode%%N!"
    if /i "!yt_name!"=="disabled" set "yt_name=выключено"
    set "SM_name_%%N=[%%N] !yt_name!"
    set "SM_status_%%N="
    if /i "!YoutubeWSMode%%N!"=="!YoutubeWSMode!" set "SM_status_%%N=   !UI_GREEN!* текущий!UI_RESET!"
)
set /a "yt_back=SM_count+1"
set "SM_count=!yt_back!"
set "SM_key_!yt_back!=__BACK__"
set "SM_name_!yt_back!=[0] Назад"
set "SM_status_!yt_back!="

call :simple_menu
if "!SM_choice!"=="__BACK__" goto menu

set "YoutubeWSMode=!SM_choice!"
cls
call :save_youtube_ws_settings
if errorlevel 1 (
    call :PrintRed "Не удалось сохранить настройку YouTube WS"
) else (
    call :PrintGreen "Перезапустите стратегию или переустановите службу, чтобы применить изменение"
)
pause
goto menu

:save_youtube_ws_settings
> "%YoutubeWSFile%" (echo mode=%YoutubeWSMode%) || exit /b 1
exit /b 0


:: TGWSPROXY ===========================
:tgw_status
set "TGW_PATH=%~dp0utils\TgWsProxy.exe"
set "TGW_installed=0"
reg query "HKLM\Software\Microsoft\Windows\CurrentVersion\Run" /v "TgWsProxy" >nul 2>&1
if not errorlevel 1 set "TGW_installed=1"
set "TGW_running=0"
tasklist /FI "IMAGENAME eq TgWsProxy.exe" 2>nul | find /I "TgWsProxy.exe" >nul
if not errorlevel 1 set "TGW_running=1"
if not exist "!TGW_PATH!" (
    set "tgw_text=Файл не найден"
    set "tgw_color=!UI_RED!"
)
if exist "!TGW_PATH!" (
    set "tgw_text=Не установлен"
    set "tgw_color=!UI_RED!"
    if "!TGW_installed!"=="1" (
        set "tgw_text=Установлен (не запущен)"
        set "tgw_color=!UI_YELLOW!"
    )
    if "!TGW_installed!"=="1" if "!TGW_running!"=="1" (
        set "tgw_text=Установлен (запущен)"
        set "tgw_color=!UI_GREEN!"
    )
    if "!TGW_installed!"=="0" if "!TGW_running!"=="1" (
        set "tgw_text=Не установлен (запущен)"
        set "tgw_color=!UI_YELLOW!"
    )
)
set "m_status_13=[!tgw_color!!tgw_text!!UI_RESET!]"
exit /b 0

:tgw_install
set "TGW_PATH=%~dp0utils\TgWsProxy.exe"
if exist "!TGW_PATH!" (
    reg add "HKLM\Software\Microsoft\Windows\CurrentVersion\Run" /v "TgWsProxy" /d "\"!TGW_PATH!\"" /f >nul 2>&1
    start "" "!TGW_PATH!"
)
goto tgw_refresh

:tgw_uninstall
reg delete "HKLM\Software\Microsoft\Windows\CurrentVersion\Run" /v "TgWsProxy" /f >nul 2>&1
taskkill /IM TgWsProxy.exe /F >nul 2>&1
goto tgw_refresh

:tgw_refresh
chcp 866 > nul
call :tgw_status
call :menu_draw_item 13
goto menu_key_loop

:: REPLACE ACTIVE FAKES =================
:replace_active_fakes
chcp 866 > nul
cls

set "BIN_PATH=%~dp0bin\"
set "fake_count=0"
set "fake_type="
set "fake_number="
set "discord_hash="
set "game_hash="
set "current_discord_fake=(not found)"
set "current_game_fake=(not found)"

if not exist "%BIN_PATH%" (
    call :PrintRed "Ошибка: папка bin не найдена."
    pause
    goto menu
)

pushd "%BIN_PATH%"
for /f "tokens=1,2,3 delims=|" %%A in ('powershell -NoProfile -Command "foreach ($item in @(@{Name='ACTIVE_DISCORD_UDP.bin'; Label='ACTIVE_DISCORD'},@{Name='ACTIVE_GAME_UDP.bin'; Label='ACTIVE_GAME'})) { if (Test-Path -LiteralPath $item.Name) { Write-Output ($item.Label + [char]124 + $item.Label + [char]124 + (Get-FileHash -LiteralPath $item.Name -Algorithm SHA256).Hash) } }; $files = @(Get-ChildItem -LiteralPath . -File -Filter '*.bin'); foreach ($file in $files) { if ($file.BaseName -notlike 'ACTIVE_*') { Write-Output ('FAKE' + [char]124 + $file.BaseName + [char]124 + (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash) } }"') do (
    if "%%A"=="ACTIVE_DISCORD" (
        set "discord_hash=%%C"
    ) else if "%%A"=="ACTIVE_GAME" (
        set "game_hash=%%C"
    ) else if "%%A"=="FAKE" (
        set /a fake_count+=1
        set "fake_file!fake_count!=%BIN_PATH%%%B.bin"
        set "fake_name!fake_count!=%%B"
        set "fake_hash!fake_count!=%%C"
    )
)
popd

if !fake_count! EQU 0 (
    call :PrintYellow "Файлы .bin в папке bin не найдены."
    pause
    goto menu
)

for /l %%N in (1,1,!fake_count!) do (
    if defined discord_hash if /i "!fake_hash%%N!"=="!discord_hash!" set "current_discord_fake=!fake_name%%N!"
    if defined game_hash if /i "!fake_hash%%N!"=="!game_hash!" set "current_game_fake=!fake_name%%N!"
)

:replace_active_fakes_prompt
chcp 866 > nul
set "SM_title=ZAPRET SERVICE MANAGER - Замена фейков"
set "SM_sel=1"
set "SM_count=3"

set "SM_key_1=1"
set "SM_name_1=[1] Discord UDP"
set "SM_status_1=    !UI_DIM!(текущий: !current_discord_fake!)!UI_RESET!"

set "SM_key_2=2"
set "SM_name_2=[2] GameFilter UDP"
set "SM_status_2=    !UI_DIM!(текущий: !current_game_fake!)!UI_RESET!"

set "SM_key_3=__BACK__"
set "SM_name_3=[0] Назад"
set "SM_status_3="

call :simple_menu
if "!SM_choice!"=="__BACK__" goto menu
set "fake_type=!SM_choice!"

set "PICK_use_active=1"
set "PICK_kind=fakes"
set "PICK_count=!fake_count!"
for /l %%N in (1,1,!fake_count!) do (
    set "PICK_label_%%N=!fake_name%%N!"
    set "PICK_val_%%N=!fake_file%%N!"
    set "PICK_active_%%N=0"
    if "!fake_type!"=="1" if /i "!fake_name%%N!"=="!current_discord_fake!" set "PICK_active_%%N=1"
    if "!fake_type!"=="2" if /i "!fake_name%%N!"=="!current_game_fake!" set "PICK_active_%%N=1"
)

call :pick_menu
chcp 866 > nul
if !PICK_index! equ 0 goto replace_active_fakes_prompt

set "source_file=!PICK_value!"
set "fake_number=!PICK_index!"
set "active_file="
if "!fake_type!"=="1" set "active_file=%BIN_PATH%ACTIVE_DISCORD_UDP.bin"
if "!fake_type!"=="2" set "active_file=%BIN_PATH%ACTIVE_GAME_UDP.bin"

cls
del /f /q "!active_file!" >nul 2>&1
copy /y "!source_file!" "!active_file!" >nul
if errorlevel 1 (
    call :PrintRed "Не удалось заменить активный файл фейка."
    pause
    goto replace_active_fakes_prompt
)

call :PrintGreen "Активный файл фейка успешно заменён."
for /l %%N in (1,1,!fake_count!) do if "%%N"=="!fake_number!" (
    if "!fake_type!"=="1" set "current_discord_fake=!fake_name%%N!"
    if "!fake_type!"=="2" set "current_game_fake=!fake_name%%N!"
)
pause
goto replace_active_fakes_prompt

:: IPSET SWITCH =======================
:ipset_switch_status
chcp 437 > nul

set "listFile=%~dp0lists\ipset-all.txt"
for /f %%i in ('type "%listFile%" 2^>nul ^| find /c /v ""') do set "lineCount=%%i"

if !lineCount!==0 (
    set "IPsetStatus=any"
) else (
    findstr /C:"203.0.113.113/32" "%listFile%" >nul
    if !errorlevel!==0 (
        set "IPsetStatus=none"
    ) else (
        set "IPsetStatus=loaded"
    )
)
exit /b


:ipset_switch
set "listFile=%~dp0lists\ipset-all.txt"
set "backupFile=%listFile%.backup"
set "IPsetSwitched=1"

if "!IPsetStatus!"=="loaded" (
    if not exist "%backupFile%" (
        ren "%listFile%" "ipset-all.txt.backup"
    ) else (
        del /f /q "%backupFile%"
        ren "%listFile%" "ipset-all.txt.backup"
    )
    >"%listFile%" (
        echo 203.0.113.113/32
    )
) else if "!IPsetStatus!"=="none" (
    >"%listFile%" (
        rem Creating empty file
    )
) else if "!IPsetStatus!"=="any" (
    if exist "%backupFile%" (
        del /f /q "%listFile%"
        ren "%backupFile%" "ipset-all.txt"
    ) else (
        set "IPsetSwitched=0"
    )
)

if "!IPsetSwitched!"=="1" call :ipset_switch_status
chcp 866 > nul
set "ip_text=!IPsetStatus!"
set "badge=!UI_YELLOW!!ip_text!!UI_RESET!"
if /i "!IPsetStatus!"=="loaded" set "badge=!UI_GREEN!!ip_text!!UI_RESET!"
if /i "!IPsetStatus!"=="any" set "badge=!UI_CYAN!!ip_text!!UI_RESET!"
set "m_status_6=[!badge!]"
call :menu_draw_item 6
goto menu_key_loop

:: IPSET UPDATE =======================
:ipset_update
chcp 437 > nul
cls

set "listFile=%~dp0lists\ipset-all.txt"
set "url=https://raw.githubusercontent.com/Flowseal/zapret-discord-youtube/refs/heads/main/.service/ipset-service.txt"

call :ipset_switch_status
if /i not "!IPsetStatus!"=="loaded" (
    call :PrintYellow "[WARNING] A successful update will reset the IPSet filter from '!IPsetStatus!' to 'loaded'."
)

echo Updating ipset-all...

if exist "%SystemRoot%\System32\curl.exe" (
    curl --version | find "libcurl/7"
    if !errorlevel!==0 (
        curl --ssl-no-revoke -L -f -o "%listFile%" "%url%"
    ) else (
        curl --ssl-revoke-best-effort -L -f -o "%listFile%" "%url%"
    )
) else (
    powershell -NoProfile -Command ^
        "$url = '%url%';" ^
        "$out = '%listFile%';" ^
        "$dir = Split-Path -Parent $out;" ^
        "if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir | Out-Null };" ^
        "$res = Invoke-WebRequest -Uri $url -TimeoutSec 10 -UseBasicParsing;" ^
        "if ($res.StatusCode -eq 200) { $res.Content | Out-File -FilePath $out -Encoding UTF8 } else { exit 1 }"
)

echo Finished

pause
goto menu


:: HOSTS UPDATE =======================
:hosts_update
chcp 437 > nul
cls

set "hostsFile=%SystemRoot%\System32\drivers\etc\hosts"
set "hostsUrl=https://raw.githubusercontent.com/Flowseal/zapret-discord-youtube/refs/heads/main/.service/hosts"
set "tempFile=%TEMP%\zapret_hosts.txt"
set "needsUpdate=0"

set "cacheBuster=%RANDOM%%RANDOM%%RANDOM%"
set "requestUrl=%hostsUrl%?t=%cacheBuster%"

echo Checking hosts file...

if exist "%SystemRoot%\System32\curl.exe" (
    curl -L -s -f -o "%tempFile%" "%requestUrl%"
) else (
    powershell -NoProfile -Command ^
        "$url = '%requestUrl%';" ^
        "$out = '%tempFile%';" ^
        "$res = Invoke-WebRequest -Uri $url -TimeoutSec 10 -UseBasicParsing;" ^
        "if ($res.StatusCode -eq 200) { $res.Content | Out-File -FilePath $out -Encoding UTF8 } else { exit 1 }"
)
if not exist "%tempFile%" (
    call :PrintRed "Failed to download hosts file from repository"
    call :PrintYellow "Copy hosts file manually from %hostsUrl%"
    pause
    goto menu
)

set "firstLine="
set "lastLine="
for /f "usebackq delims=" %%a in ("%tempFile%") do (
    if not defined firstLine (
        set "firstLine=%%a"
    )
    set "lastLine=%%a"
)

findstr /C:"!firstLine!" "%hostsFile%" >nul 2>&1
if !errorlevel! neq 0 (
    echo First line from repository not found in hosts file
    set "needsUpdate=1"
)

findstr /C:"!lastLine!" "%hostsFile%" >nul 2>&1
if !errorlevel! neq 0 (
    echo Last line from repository not found in hosts file
    set "needsUpdate=1"
)

if "%needsUpdate%"=="1" (
    echo:
    call :PrintYellow "Hosts file needs to be updated"
    call :PrintYellow "Please manually copy the content from the downloaded file to your hosts file"
    
    start notepad "%tempFile%"
    explorer /select,"%hostsFile%"
) else (
    call :PrintGreen "Hosts file is up to date"
    if exist "%tempFile%" del /f /q "%tempFile%"
)

echo:
pause
goto menu


:: RUN TESTS =============================
:run_tests
chcp 437 >nul
cls

:: Require PowerShell 3.0+
powershell -NoProfile -Command "if ($PSVersionTable -and $PSVersionTable.PSVersion -and $PSVersionTable.PSVersion.Major -ge 3) { exit 0 } else { exit 1 }" >nul 2>&1
if %errorLevel% neq 0 (
    echo PowerShell 3.0 or newer is required.
    echo Please upgrade PowerShell and rerun this script.
    echo.
    pause
    goto menu
)

echo Starting configuration tests in PowerShell window...
echo.
start "" powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0utils\test zapret.ps1"
pause
goto menu


:: Get strategy name
:get_strategy_name
set "CurrentStrategy="
set "CurrentStrategyName="
for /f "tokens=2*" %%A in ('reg query "HKLM\System\CurrentControlSet\Services\zapret" /v zapret-discord-youtube 2^>nul') do (
    set "CurrentStrategyName=%%B"
    set "CurrentStrategy=Strategy: %%B"
)
exit /b


:: Utility functions

:ensure_keyread
set "KEYREAD=%~dp0utils\keyread.exe"
set "USE_KEYREAD=0"
if exist "%KEYREAD%" set "USE_KEYREAD=1"
if "%USE_KEYREAD%"=="1" exit /b 0
if not exist "%~dp0utils\" mkdir "%~dp0utils" 2>nul
powershell -NoProfile -ExecutionPolicy Bypass -Command "$s='using System; class K { static void Main(){ Environment.Exit((int)Console.ReadKey(true).Key); } }'; Add-Type -TypeDefinition $s -OutputAssembly '%~dp0utils\keyread.exe' -OutputType ConsoleApplication" >nul 2>nul
if exist "%KEYREAD%" set "USE_KEYREAD=1"
exit /b 0

:read_key
set "key="
if not "!USE_KEYREAD!"=="1" goto read_key_ps
"%KEYREAD%"
set "key=!errorlevel!"
exit /b 0
:read_key_ps
for /f %%k in ('powershell -NoProfile -Command "$k=$host.UI.RawUI.ReadKey('NoEcho,IncludeKeyDown').VirtualKeyCode; [Console]::Write($k)"') do set "key=%%k"
exit /b 0

:simple_menu
if not defined SM_count set "SM_count=0"
if !SM_sel! lss 1 set "SM_sel=1"
if !SM_sel! gtr !SM_count! set "SM_sel=1"
cls
echo(!UI_SEP!
echo( !UI_CYAN!!SM_title! !UI_DIM![!UI_RED!v%LOCAL_VERSION%!UI_DIM!]!UI_RESET!
echo(!UI_SEP!
echo( !UI_DIM!Используй !UI_YELLOW!стрелки!UI_DIM! для навигации, !UI_YELLOW!Enter!UI_DIM! для выбора!UI_RESET!
echo(!UI_DASH!
for /l %%i in (1,1,!SM_count!) do call :sm_draw_item %%i
echo(!UI_DASH!
echo(!UI_SEP!
set "sm_bar=  !UI_YELLOW![!UI_CYAN!Enter!UI_YELLOW!]!UI_RESET! выбрать   !UI_YELLOW![!UI_CYAN!Q / Esc!UI_YELLOW!]!UI_RESET! назад"
echo(!sm_bar!
echo(!UI_SEP!
echo(%ESC%[?25l
:sm_key_loop
call :read_key
if "!key!"=="38" goto sm_up
if "!key!"=="40" goto sm_down
if "!key!"=="13" goto sm_ok
if "!key!"=="32" goto sm_ok
if "!key!"=="81" goto sm_back
if "!key!"=="27" goto sm_back
goto sm_key_loop

:sm_up
if !SM_sel! leq 1 goto sm_key_loop
set "old=!SM_sel!"
set /a SM_sel-=1
call :sm_draw_item !old!
call :sm_draw_item !SM_sel!
goto sm_key_loop

:sm_down
if !SM_sel! geq !SM_count! goto sm_key_loop
set "old=!SM_sel!"
set /a SM_sel+=1
call :sm_draw_item !old!
call :sm_draw_item !SM_sel!
goto sm_key_loop

:sm_ok
set "SM_choice=!SM_key_%SM_sel%!"
echo(%ESC%[?25h
exit /b 0

:sm_back
set "SM_choice=__BACK__"
echo(%ESC%[?25h
exit /b 0

:sm_draw_item
set "idx=%~1"
set /a "srow=5+idx"
set "sname=!SM_name_%idx%!"
set "sstatus=!SM_status_%idx%!"
if !idx!==!SM_sel! (
    echo(%ESC%[!srow!;1H!UI_CLEAR!  !UI_SEL!!ARROW! !UI_BG_SEL!!UI_SEL!!sname!!UI_RESET!!sstatus!!UI_RESET!
) else (
    echo(%ESC%[!srow!;1H!UI_CLEAR!    !UI_TEXT!!sname!!UI_RESET!!sstatus!!UI_RESET!
)
exit /b 0
:pick_menu
chcp 866 > nul
set /a "PICK_per=15"
set /a "PICK_pages=(PICK_count+PICK_per-1)/PICK_per"
if !PICK_pages! lss 1 set "PICK_pages=1"
set "PICK_page_no=1"
set "PICK_pos=1"
call :pick_frame

:pick_key_loop
call :read_key
if "!key!"=="38" goto pick_up
if "!key!"=="40" goto pick_down
if "!key!"=="37" goto pick_prev
if "!key!"=="39" goto pick_next
if "!key!"=="13" goto pick_ok
if "!key!"=="32" goto pick_ok
if "!key!"=="81" goto pick_back
if "!key!"=="27" goto pick_back
goto pick_key_loop

:pick_up
if !PICK_pos! leq 1 goto pick_key_loop
if !PICK_pos! equ !PICK_start! (
    if !PICK_page_no! gtr 1 (
        set /a PICK_page_no-=1
        set /a "PICK_pos=PICK_page_no*PICK_per"
        call :pick_draw
        call :pick_page
        goto pick_key_loop
    )
)
set "old=!PICK_pos!"
set /a PICK_pos-=1
call :pick_draw_item !old!
call :pick_draw_item !PICK_pos!
goto pick_key_loop

:pick_down
if !PICK_pos! geq !PICK_count! goto pick_key_loop
if !PICK_pos! geq !PICK_end! (
    if !PICK_page_no! lss !PICK_pages! (
        set /a PICK_page_no+=1
        set /a "PICK_pos=(PICK_page_no-1)*PICK_per+1"
        call :pick_draw
        call :pick_page
        goto pick_key_loop
    )
)
set "old=!PICK_pos!"
set /a PICK_pos+=1
call :pick_draw_item !old!
call :pick_draw_item !PICK_pos!
goto pick_key_loop

:pick_prev
if !PICK_page_no! leq 1 goto pick_key_loop
set /a PICK_page_no-=1
set /a "PICK_pos=(PICK_page_no-1)*PICK_per+1"
call :pick_draw
call :pick_page
goto pick_key_loop

:pick_next
if !PICK_page_no! geq !PICK_pages! goto pick_key_loop
set /a PICK_page_no+=1
set /a "PICK_pos=(PICK_page_no-1)*PICK_per+1"
call :pick_draw
call :pick_page
goto pick_key_loop

:pick_ok
set "PICK_index=!PICK_pos!"
set "PICK_value=!PICK_val_%PICK_pos%!"
chcp 437 > nul
echo(%ESC%[?25h
exit /b 0

:pick_back
set "PICK_index=0"
set "PICK_value="
chcp 437 > nul
echo(%ESC%[?25h
exit /b 0

:pick_frame
cls
echo(!UI_SEP!
set "ptitle= !UI_CYAN!!PICK_title!!UI_RESET!"
if "!PICK_kind!"=="strategy" set "ptitle= !UI_CYAN!ZAPRET SERVICE MANAGER - Выбор стратегии !UI_DIM![!UI_RED!v%LOCAL_VERSION%!UI_DIM!]!UI_RESET!"
if "!PICK_kind!"=="fakes" set "ptitle= !UI_CYAN!Замена активных фейков: Discord UDP!UI_RESET!"
if "!PICK_kind!"=="fakes" if "!fake_type!"=="2" set "ptitle= !UI_CYAN!Замена активных фейков: GameFilter UDP!UI_RESET!"
echo(!ptitle!
echo(!UI_SEP!
echo( !UI_DIM!Используй !UI_YELLOW!стрелки!UI_DIM! для навигации, !UI_YELLOW!Enter!UI_DIM! для выбора!UI_RESET!
echo(!UI_DASH!
call :pick_draw
echo(!UI_DASH!
call :pick_page
echo(!UI_SEP!
set "picks_bar=  !UI_YELLOW![!UI_CYAN!Enter!UI_YELLOW!]!UI_RESET! выбрать   !UI_YELLOW![!UI_CYAN!Q / Esc!UI_YELLOW!]!UI_RESET! назад"
echo(!picks_bar!
echo(!UI_SEP!
echo(%ESC%[?25l
exit /b 0

:pick_draw
set /a "PICK_start=(PICK_page_no-1)*PICK_per+1"
set /a "PICK_end=PICK_page_no*PICK_per"
if !PICK_end! gtr !PICK_count! set "PICK_end=!PICK_count!"
if !PICK_count! equ 0 set "PICK_end=0"
for /l %%i in (!PICK_start!,1,!PICK_end!) do call :pick_draw_item %%i
set /a "pn=PICK_end-PICK_start+1"
if !pn! lss 0 set "pn=0"
set /a "pclear=6+pn"
for /l %%r in (!pclear!,1,20) do echo(%ESC%[%%r;1H!UI_CLEAR!
exit /b 0

:pick_draw_item
set "idx=%~1"
if !idx! lss !PICK_start! exit /b 0
if !idx! gtr !PICK_end! exit /b 0
set /a "prow=6+idx-PICK_start"
set "plabel=!PICK_label_%idx%!"
set "pblock=!UI_BLOCK_GREEN!"
if "!PICK_use_active!"=="1" (
    set "pblock=!UI_BLOCK_RED!"
    if "!PICK_active_%idx%!"=="1" set "pblock=!UI_BLOCK_GREEN!"
)
if !idx!==!PICK_pos! (
    echo(%ESC%[!prow!;1H!UI_CLEAR!  !UI_SEL!!ARROW! !pblock! !UI_BG_SEL!!UI_SEL! !plabel! !UI_RESET!
) else (
    echo(%ESC%[!prow!;1H!UI_CLEAR!    !pblock! !UI_ITEM_BG! !plabel! !UI_RESET!
)
exit /b 0

:pick_page
set "pgline= !UI_DIM!Страница: !UI_RESET!!UI_YELLOW![!UI_RESET!!UI_CYAN!!PICK_page_no!!UI_RESET!!UI_YELLOW!/!UI_RESET!!UI_CYAN!!PICK_pages!!UI_RESET!!UI_YELLOW!]!UI_RESET!      !UI_YELLOW![!UI_CYAN!<!UI_YELLOW!]!UI_RESET! !UI_DIM!пред.!UI_RESET! !UI_YELLOW![!UI_CYAN!>!UI_YELLOW!]!UI_RESET! !UI_DIM!след.!UI_RESET!"
echo(%ESC%[22;1H!UI_CLEAR!!pgline!
exit /b 0

:clear_discord_cache
setlocal EnableDelayedExpansion
set "discordProcess=%~1"
set "discordName=%~2"
set "discordCacheDir=%~3"

tasklist /FI "IMAGENAME eq !discordProcess!" 2>nul | findstr /I /C:"!discordProcess!" >nul
if !errorlevel! equ 0 (
    echo !discordName! is running, closing...
    taskkill /IM "!discordProcess!" /F >nul 2>&1
    if !errorlevel! equ 0 (
        call :PrintGreen "!discordName! was successfully closed"
    ) else (
        call :PrintRed "Unable to close !discordName!"
    )
)

if exist "!discordCacheDir!\" (
    for %%d in ("Cache" "Code Cache" "GPUCache") do (
        set "dirPath=!discordCacheDir!\%%~d"
        if exist "!dirPath!\" (
            rd /s /q "!dirPath!" >nul 2>&1
            if exist "!dirPath!\" (
                call :PrintRed "Failed to delete !dirPath!"
            ) else (
                call :PrintGreen "Successfully deleted !dirPath!"
            )
        ) else (
            call :PrintRed "!dirPath! does not exist"
        )
    )
)

endlocal
exit /b

:PrintGreen
setlocal EnableDelayedExpansion
set "msg=%~1"
echo(!UI_GREEN!!msg!!UI_RESET!
endlocal
exit /b 0

:PrintRed
setlocal EnableDelayedExpansion
set "msg=%~1"
echo(!UI_RED!!msg!!UI_RESET!
endlocal
exit /b 0

:PrintYellow
setlocal EnableDelayedExpansion
set "msg=%~1"
echo(!UI_YELLOW!!msg!!UI_RESET!
endlocal
exit /b 0

:check_command
where %1 >nul 2>&1
if %errorLevel% neq 0 (
    echo [ERROR] %1 not found in PATH
    echo Fix your PATH variable with instructions here https://github.com/Flowseal/zapret-discord-youtube/issues/7490
    pause
    exit /b 1
)
exit /b 0

:check_extracted
set "extracted=1"

if not exist "%~dp0bin\" set "extracted=0"

if "%extracted%"=="0" (
    echo Zapret must be extracted from archive first or bin folder not found for some reason
    pause
    exit
)
exit /b 0
