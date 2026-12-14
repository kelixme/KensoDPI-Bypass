@echo off
setlocal enabledelayedexpansion
@REM mode con cols=100 lines=50

set "LOCAL_VERSION=v1.4"
title Селектор списков

:: Цвета и позиционирование (ANSI)
set "ESC="
set "C_RESET=!ESC![0m"
set "C_GREEN=!ESC![48;2;0;100;0m!ESC![38;2;100;255;100m"
set "C_RED=!ESC![48;2;100;0;0m!ESC![38;2;255;100;100m"
set "C_CUR=!ESC![48;2;50;50;50m!ESC![38;2;255;200;70m"
set "C_ITEM=!ESC![48;2;24;24;24m"
set "ARROW=>"
set "C_CLEAR=!ESC![2K"
set "C_SEP=!ESC![96m──────────────────────────────────────────────────────────────────────!ESC![0m
set "C_NOTE=!ESC![90m----------------------------------------------------------------------!ESC![0m"

:: Пути
set "SELECTED_FILE=utils\selected.txt"
set "PRESETS_DIR=lists\presets"

:: Проверка существования папки пресетов
if not exist "%PRESETS_DIR%" (
    echo [Ошибка] Папка %PRESETS_DIR% не найдена.
    pause
    exit /b 1
)

:: Быстрый ввод клавиш: нативный хелпер (компилируется один раз)
set "KEYREAD=utils\keyread.exe"
set "USE_KEYREAD=0"
if not exist "utils" mkdir "utils" 2>nul
if not exist "%KEYREAD%" call :build_keyread
if exist "%KEYREAD%" set "USE_KEYREAD=1"

:: Загрузка выбранных файлов и построение списка
call :rebuild_list
call :draw_frame

:menu
set "key="
if "!USE_KEYREAD!"=="1" (
    "%KEYREAD%"
    set "key=!errorlevel!"
) else (
    for /f %%k in ('powershell -NoProfile -Command "$k=$host.UI.RawUI.ReadKey('NoEcho,IncludeKeyDown').VirtualKeyCode; [Console]::Write($k)"') do set "key=%%k"
)

:: Стрелка вверх (38)
if "!key!"=="38" goto key_up
:: Стрелка вниз (40)
if "!key!"=="40" goto key_down
:: Стрелка влево (37) - предыдущая страница
if "!key!"=="37" goto key_prev_page
:: Стрелка вправо (39) - следующая страница
if "!key!"=="39" goto key_next_page
:: Пробел (32) и Enter (13) - выбор
if "!key!"=="13" goto key_toggle
if "!key!"=="32" goto key_toggle
:: Горячие клавиши
if "!key!"=="65" goto select_all
if "!key!"=="78" goto clear_all
if "!key!"=="83" goto save_and_merge
if "!key!"=="82" goto refresh_now
if "!key!"=="81" goto exit

goto menu

:key_up
if !current_pos! leq 1 goto menu
if !current_pos! equ !start_item! (
    if !current_page! gtr 1 (
        set /a current_page-=1
        set /a "current_pos=current_page*15"
        if !current_pos! gtr !total_files! set "current_pos=!total_files!"
        call :draw_list
        call :draw_page
        goto menu
    )
)
set "old=!current_pos!"
set /a current_pos-=1
call :draw_item !old!
call :draw_item !current_pos!
goto menu

:key_down
if !current_pos! geq !total_files! goto menu
if !current_pos! geq !end_item! (
    if !current_page! lss !total_pages! (
        set /a current_page+=1
        set /a "current_pos=(current_page-1)*15+1"
        call :draw_list
        call :draw_page
        goto menu
    )
)
set "old=!current_pos!"
set /a current_pos+=1
call :draw_item !old!
call :draw_item !current_pos!
goto menu

:key_prev_page
if !current_page! leq 1 goto menu
set /a current_page-=1
set /a "current_pos=(current_page-1)*15+1"
call :draw_list
call :draw_page
goto menu

:key_next_page
if !current_page! geq !total_pages! goto menu
set /a current_page+=1
set /a "current_pos=(current_page-1)*15+1"
call :draw_list
call :draw_page
goto menu

:key_toggle
if !total_files! equ 0 goto menu
if !file_selected_%current_pos%!==1 (
    set "file_selected_%current_pos%=0"
) else (
    set "file_selected_%current_pos%=1"
)
call :draw_item !current_pos!
goto menu

:select_all
for /l %%i in (1,1,%total_files%) do set "file_selected_%%i=1"
call :draw_list
goto menu

:clear_all
for /l %%i in (1,1,%total_files%) do set "file_selected_%%i=0"
call :draw_list
goto menu

:refresh_now
call :rebuild_list
call :draw_frame
goto menu

:draw_frame
set "LINES=%C_SEP%"
cls
echo(!LINES!
echo( !ESC![96mKensoDPI - Селектор списков !ESC![90m[!ESC![91m%LOCAL_VERSION%!ESC![90m]!ESC![0m
echo(!LINES!
echo( !ESC![90mИспользуй !ESC![93mстрелки!ESC![90m для навигации, !ESC![93mEnter!ESC![90m для выбора!ESC![0m
echo(!C_NOTE!
call :draw_list
echo(!C_NOTE!
call :draw_page
echo(!LINES!
echo(  !ESC![93m[!ESC![96mA!ESC![93m]!ESC![0m выбрать все   !ESC![93m[!ESC![96mN!ESC![93m]!ESC![0m снять все   !ESC![93m[!ESC![96mS!ESC![93m]!ESC![0m сохранить   !ESC![93m[!ESC![96mR!ESC![93m]!ESC![0m обновить   !ESC![93m[!ESC![96mQ!ESC![93m]!ESC![0m выход
echo(!LINES!
echo(!ESC![?25l
exit /b 0

:draw_list
set /a "start_item=(current_page-1)*15+1"
set /a "end_item=current_page*15"
if !end_item! gtr !total_files! set "end_item=!total_files!"
if !total_files! equ 0 set "end_item=0"
for /l %%i in (!start_item!,1,!end_item!) do call :draw_item %%i
set /a "n=end_item-start_item+1"
if !n! lss 0 set "n=0"
set /a "clear_from=6+n"
for /l %%r in (!clear_from!,1,20) do echo(!ESC![%%r;1H!C_CLEAR!
exit /b 0

:draw_item
set "idx=%~1"
if !idx! lss !start_item! exit /b 0
if !idx! gtr !end_item! exit /b 0
set /a "row=6+idx-start_item"
if "!file_selected_%idx%!"=="1" (set "st=!C_GREEN!") else (set "st=!C_RED!")
if !idx!==!current_pos! (
    echo(!ESC![!row!;1H!C_CLEAR!  !ARROW! !st! !C_CUR! !file_name_%idx%! !C_RESET!
) else (
    echo(!ESC![!row!;1H!C_CLEAR!    !st! !C_ITEM! !file_name_%idx%! !C_RESET!
)
exit /b 0

:draw_page
set "line= !ESC![90mСтраница: !ESC![0m!ESC![93m[!ESC![96m!current_page!!ESC![93m/!ESC![96m!total_pages!!ESC![93m]!ESC![0m      !ESC![93m[!ESC![96m<!ESC![93m]!ESC![0m !ESC![90mпред.!ESC![0m !ESC![93m[!ESC![96m>!ESC![93m]!ESC![0m !ESC![90mслед.!ESC![0m"
echo(!ESC![22;1H!C_CLEAR!!line!
exit /b 0

:rebuild_list
set "selected_list="
if exist "%SELECTED_FILE%" (
    for /f "usebackq delims=" %%i in ("%SELECTED_FILE%") do (
        set "found=0"
        for %%a in (!selected_list!) do if "%%a"=="%%i" set "found=1"
        if !found!==0 (
            if defined selected_list (set "selected_list=!selected_list! %%i") else set "selected_list=%%i"
        )
    )
)
set "file_count=0"
for %%f in ("%PRESETS_DIR%\*.txt") do (
    set /a file_count+=1
    set "file_name_!file_count!=%%~nxf"
    set "file_selected_!file_count!=0"
    if defined selected_list (
        for %%s in (!selected_list!) do if "%%s"=="%%~nxf" set "file_selected_!file_count!=1"
    )
)
set "total_files=!file_count!"
set /a "total_pages=(total_files+15-1)/15"
if !total_pages! lss 1 set "total_pages=1"
set "current_page=1"
set "current_pos=1"
exit /b 0

:save_and_merge
cls
echo(!LINES!
echo( !ESC![94mСохранение и объединение списков!ESC![0m
echo(!LINES!
echo.
echo(   !ESC![93m[*] Сохранение выбранных списков...!ESC![0m
> "%SELECTED_FILE%" (
    for /l %%i in (1,1,%total_files%) do (
        if !file_selected_%%i!==1 echo !file_name_%%i!
    )
)
echo(   !ESC![92m[+] Список выбранных сохранён!ESC![0m

echo(   !ESC![93m[*] Объединение списков...!ESC![0m
set "OUTPUT_FILE=lists\list-general.txt"
set "MERGE_DIR=lists"
if not exist "%MERGE_DIR%" mkdir "%MERGE_DIR%" 2>nul
set "TEMP_FILE=%MERGE_DIR%\list-general.tmp"
if exist "%TEMP_FILE%" del "%TEMP_FILE%" 2>nul

set "merged_count=0"
for /l %%i in (1,1,%total_files%) do (
    if !file_selected_%%i!==1 (
        set "preset_file=%PRESETS_DIR%\!file_name_%%i!"
        if exist "!preset_file!" (
            set /a merged_count+=1
            echo(     [+] !file_name_%%i!
            type "!preset_file!" >> "%TEMP_FILE%" 2>nul
            (echo.)>>"%TEMP_FILE%"
        )
    )
)

if !merged_count!==0 (
    echo(   !ESC![93m[i] Не выбран ни один файл. Будет создан пустой список.!ESC![0m
    type nul > "%OUTPUT_FILE%" 2>nul
    echo(   !ESC![92m[+] Создан пустой файл: %OUTPUT_FILE%!ESC![0m
    set "line_count=0"
) else (
    if exist "%TEMP_FILE%" (
        type "%TEMP_FILE%" | findstr /r /v "^$" | sort /unique > "%OUTPUT_FILE%" 2>nul
        if errorlevel 1 type "%TEMP_FILE%" > "%OUTPUT_FILE%" 2>nul
        del "%TEMP_FILE%" 2>nul
        for /f %%i in ('type "%OUTPUT_FILE%" 2^>nul ^| find /c /v ""') do set "line_count=%%i"
    ) else (
        echo(   !ESC![91m[i] Ошибка: не удалось создать временный файл.!ESC![0m
        set "line_count=0"
    )
)

echo.
echo(   !ESC![92m[+] Список успешно собран.!ESC![0m
echo(   !ESC![93m[*] Объединено файлов: !merged_count!!ESC![0m
echo(   !ESC![93m[*] Всего строк в итоговом файле: !line_count!!ESC![0m

echo.
echo( !ESC![93mНажми любую клавишу для возврата в меню...!ESC![0m
pause >nul
call :draw_frame
goto menu

:build_keyread
if exist "%KEYREAD%" exit /b 0
powershell -NoProfile -ExecutionPolicy Bypass -Command "$s='using System; class K { static void Main(){ Environment.Exit((int)Console.ReadKey(true).Key); } }'; Add-Type -TypeDefinition $s -OutputAssembly '%KEYREAD%' -OutputType ConsoleApplication" >nul 2>nul
exit /b 0

:exit
echo(!ESC![?25h
cls
echo(!LINES!
echo( !ESC![94mВыход из редактора...!ESC![0m
echo(!LINES!
timeout /t 2 >nul
exit /b 0