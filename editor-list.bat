@echo off
setlocal enabledelayedexpansion
@REM mode con cols=100 lines=50


set "LOCAL_VERSION=v1.3"
title Редактор списков

:: Пути
set "SELECTED_FILE=ZAPRET\utils\selected.txt"
set "PRESETS_DIR=ZAPRET\lists\presets"

:: Проверка существования папок
if not exist "%PRESETS_DIR%" (
    echo [ОШИБКА] Папка %PRESETS_DIR% не найдена!
    pause
    exit /b 1
)

:: Загрузка выбранных файлов
:load_selected
set "selected_list="
if exist "%SELECTED_FILE%" (
    for /f "usebackq delims=" %%i in ("%SELECTED_FILE%") do (
        set "found=0"
        for %%a in (!selected_list!) do (
            if "%%a"=="%%i" set "found=1"
        )
        if !found!==0 (
            if not "!selected_list!"=="" set "selected_list=!selected_list! %%i"
            if "!selected_list!"=="" set "selected_list=%%i"
        )
    )
)

:: Получение списка всех доступных файлов
:refresh_list
set "file_list="
set "file_count=0"
for %%f in ("%PRESETS_DIR%\*.txt") do (
    set /a file_count+=1
    set "file_!file_count!=%%~nxf"
    set "file_name_!file_count!=%%~nxf"
    set "file_selected_!file_count!=0"
    
    :: Проверка выбран ли файл
    if defined selected_list (
        for %%s in (!selected_list!) do (
            if "%%s"=="%%~nxf" set "file_selected_!file_count!=1"
        )
    )
)
set "total_files=!file_count!"
set "current_pos=1"
set "current_page=1"
set "items_per_page=15"

:: Вычисление общего количества страниц
set /a "total_pages=(total_files+items_per_page-1)/items_per_page"
if !total_pages! lss 1 set "total_pages=1"

:menu
cls
echo [96m══════════════════════════════════════════════════════════════════════[0m
echo  [96mKensoDPI - Редактор списков [90m[[91m%LOCAL_VERSION%[90m][0m
echo [96m══════════════════════════════════════════════════════════════════════[0m
echo  [90mИспользуйте [93mстрелочки[90m для навигации, [93mEnter[90m для выбора[0m
echo [90m----------------------------------------------------------------------[0m
:: Вычисление границ текущей страницы
set /a "start_item=(current_page-1)*items_per_page+1"
set /a "end_item=current_page*items_per_page"
if !end_item! gtr !total_files! set "end_item=!total_files!"

:: Отображение файлов на текущей странице
for /l %%i in (!start_item!,1,!end_item!) do (
    set "selected_status= "
    if !file_selected_%%i!==1 set "selected_status=[48;2;50;50;50m[48;2;0;100;0m[38;2;100;255;100m "
    if !file_selected_%%i!==0 set "selected_status=[48;2;50;50;50m[48;2;100;0;0m[38;2;255;100;100m "

    if %%i==!current_pos! (
        echo  ^> !selected_status![48;2;50;50;50m[38;2;255;200;70m !file_name_%%i! [0m
    ) else (
        echo    !selected_status![48;2;24;24;24m !file_name_%%i! [0m
    )
)

:: Заполнение пустых строк для выравнивания (если на странице меньше 15 элементов)
set /a "empty_lines=items_per_page-(end_item-start_item+1)"
for /l %%i in (1,1,!empty_lines!) do echo.

echo [90m----------------------------------------------------------------------[0m
echo  [90mСтраница: [93m[[96m!current_page![0m/[96m!total_pages![93m][0m      [93m[[96m^<[93m][0m Пред. [93m[[96m^>[93m][0m След.
echo [96m══════════════════════════════════════════════════════════════════════[0m
echo  [93m[[96mA [0mВыбрать все[93m] [93m[[96mN [0mСнять все[93m] [93m[[96mS [0mСохранить[93m] [93m[[96mR [0mОбновить[93m] [93m[[96mQ [0mВыход[93m]
echo [96m══════════════════════════════════════════════════════════════════════[0m

:: Обработка клавиш
set "key="
for /f "delims=" %%a in ('powershell -Command "$key = $host.UI.RawUI.ReadKey('NoEcho,IncludeKeyDown').VirtualKeyCode; Write-Host $key"') do set "key=%%a"

:: Стрелка вверх (38)
if "%key%"=="38" (
    set /a current_pos-=1
    if !current_pos! lss !start_item! (
        if !current_page! gtr 1 (
            set /a current_page-=1
            set /a "current_pos=(current_page-1)*items_per_page+items_per_page"
            if !current_pos! gtr !total_files! set "current_pos=!total_files!"
        ) else (
            set "current_pos=1"
        )
    )
    if !current_pos! lss 1 set "current_pos=1"
    goto menu
)

:: Стрелка вниз (40)
if "%key%"=="40" (
    set /a current_pos+=1
    if !current_pos! gtr !end_item! (
        if !current_page! lss !total_pages! (
            set /a current_page+=1
            set /a "current_pos=(current_page-1)*items_per_page+1"
        ) else (
            set "current_pos=!total_files!"
        )
    )
    if !current_pos! gtr !total_files! set "current_pos=!total_files!"
    goto menu
)

:: Стрелка влево (37) - предыдущая страница
if "%key%"=="37" (
    if !current_page! gtr 1 (
        set /a current_page-=1
        set /a "current_pos=(current_page-1)*items_per_page+1"
    )
    goto menu
)

:: Стрелка вправо (39) - следующая страница
if "%key%"=="39" (
    if !current_page! lss !total_pages! (
        set /a current_page+=1
        set /a "current_pos=(current_page-1)*items_per_page+1"
    )
    goto menu
)

:: Пробел (32)
if "%key%"=="13" (
    if !file_selected_%current_pos%!==1 (
        set "file_selected_%current_pos%=0"
    ) else (
        set "file_selected_%current_pos%=1"
    )
    goto menu
)
:: Пробел (32)
if "%key%"=="32" (
    if !file_selected_%current_pos%!==1 (
        set "file_selected_%current_pos%=0"
    ) else (
        set "file_selected_%current_pos%=1"
    )
    goto menu
)

:: Enter (13) для сохранения
@REM if "%key%"=="13" goto save_and_merge

:: Другие клавиши для функций
if "%key%"=="65" goto select_all
if "%key%"=="97" goto select_all
if "%key%"=="78" goto clear_all
if "%key%"=="110" goto clear_all
if "%key%"=="83" goto save_and_merge
if "%key%"=="115" goto save_and_merge
if "%key%"=="82" goto refresh_list
if "%key%"=="114" goto refresh_list
if "%key%"=="81" goto exit
if "%key%"=="113" goto exit

goto menu

:select_all
for /l %%i in (1,1,%total_files%) do set "file_selected_%%i=1"
goto menu

:clear_all
for /l %%i in (1,1,%total_files%) do set "file_selected_%%i=0"
goto menu

:save_and_merge
cls
echo [96m══════════════════════════════════════════════════════════════════════[0m
echo  [94mСохранение и объединение списков[0m
echo [96m══════════════════════════════════════════════════════════════════════[0m
echo.

:: Создание папки если её нет
if not exist "ZAPRET\utils" mkdir "ZAPRET\utils" 2>nul

:: Сохранение выбранных файлов в selected.txt
echo   [93m[*] Сохранение выбранных списков...[0m
> "%SELECTED_FILE%" (
    for /l %%i in (1,1,%total_files%) do (
        if !file_selected_%%i!==1 echo !file_name_%%i!
    )
)
echo   [92m[+] Выбранные списки сохранены[0m

:: Объединение файлов
echo   [93m[*] Объединение списков...[0m

set "OUTPUT_FILE=ZAPRET\lists\list-general.txt"
set "TEMP_FILE=%TEMP%\merged_lists_temp.txt"

if exist "%TEMP_FILE%" del "%TEMP_FILE%" 2>nul

:: Создание папки для выходного файла
for %%i in ("%OUTPUT_FILE%") do (
    if not exist "%%~dpi" mkdir "%%~dpi" 2>nul
)

:: Объединение выбранных файлов
set "merged_count=0"
for /l %%i in (1,1,%total_files%) do (
    if !file_selected_%%i!==1 (
        set "preset_file=%PRESETS_DIR%\!file_name_%%i!"
        if exist "!preset_file!" (
            set /a merged_count+=1
            echo     [+] !file_name_%%i!
            type "!preset_file!" >> "%TEMP_FILE%" 2>nul
            echo. >> "%TEMP_FILE%"
        )
    )
)

:: Проверка: если нет выбранных файлов, создаем пустой выходной файл
if !merged_count!==0 (
    echo   [93m[!] Не выбран ни один файл. Будет создан пустой список.[0m
    type nul > "%OUTPUT_FILE%" 2>nul
    echo   [92m[+] Создан пустой файл: %OUTPUT_FILE%[0m
    set "line_count=0"
) else (
    :: Удаление дубликатов и запись
    if exist "%TEMP_FILE%" (
        powershell -Command "Get-Content '%TEMP_FILE%' | Where-Object {$_ -ne ''} | Sort-Object | Get-Unique" > "%OUTPUT_FILE%" 2>nul
        
        if errorlevel 1 (
            type "%TEMP_FILE%" > "%OUTPUT_FILE%" 2>nul
        )
        
        del "%TEMP_FILE%" 2>nul
        
        :: Подсчет строк
        for /f %%i in ('type "%OUTPUT_FILE%" 2^>nul ^| find /c /v ""') do set "line_count=%%i"
    ) else (
        echo   [91m[!] Ошибка: Не удалось создать временный файл![0m
    )
)

echo.
echo   [92m[+] Список успешно собран![0m
echo   [93m[*] Объединено файлов: %merged_count%[0m
echo   [93m[*] Всего строк в итоговом файле: %line_count%[0m

echo.
echo [96m══════════════════════════════════════════════════════════════════════[0m
echo  [93mНажмите любую клавишу для возврата в меню...[0m
pause >nul
goto menu

:exit
cls
echo [96m══════════════════════════════════════════════════════════════════════[0m
echo  [96mВыход из редактора...[0m
echo [96m══════════════════════════════════════════════════════════════════════[0m
timeout /t 2 >nul
exit /b 0