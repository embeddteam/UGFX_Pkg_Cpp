# mir-gui

Внешний CMake-модуль с uGFX 2.9 и базовыми классами `UGFX_GuiApp`.
Драйвер дисплея, порт платы и заголовки ОС в модуль не входят: их предоставляет
проект-потребитель и линкует к своему таргету.

## Состав

```text
CMakeLists.txt            корень модуля, единственный project()
cmake/
  mir-gui-options.cmake   опции и их проверка
  gfxconf.h.in            шаблон gfxconf.h
UGFX/                     uGFX 2.9 + Extended/gfx_mk_extended.c
UGFX_GuiApp/              базовые классы GUI
```

## Публичные таргеты

| Таргет | Назначение |
| --- | --- |
| `mir_gui::ugfx` | uGFX, сгенерированный `gfxconf.h`, шрифты |
| `mir_gui::app` | Базовые классы C++ при включённом `MIR_GUI_BUILD_APP` и поддержке виджетов |
| `mir_gui::os` | интерфейс для заголовков ОС/платы |
| `mir_gui::gdisp_config` | интерфейс для `gdisp_lld_config.h` внешнего драйвера |

`mir_gui::os` и `mir_gui::gdisp_config` пустые. Их заполняет проект-потребитель
до сборки модуля.

## Подключение

```cmake
CPMAddPackage(
    NAME mir-gui
    SOURCE_DIR "${CMAKE_SOURCE_DIR}/GuiFramework"
    OPTIONS
        "MIR_GUI_OS freertos")

# 1. Заголовки ОС и платы, нужные uGFX для компиляции.
target_link_libraries(mir_gui_os INTERFACE freertos_kernel)

# 2. Каталог с gdisp_lld_config.h внешнего драйвера.
#    uGFX включает этот файл из gdisp.h, поэтому путь нужен на этапе
#    компиляции самого mir_gui::ugfx.
target_include_directories(mir_gui_gdisp_config INTERFACE
    "${CMAKE_SOURCE_DIR}/drivers/my_display/Inc")

# 3. Внешний драйвер дисплея: LLD + собственный порт платы.
add_library(my_display OBJECT
    drivers/my_display/Src/gdisp_lld_my_display.c
    drivers/my_display/Src/my_display_port.c)
target_link_libraries(my_display PUBLIC mir_gui::ugfx)

# 4. Прошивка получает GUI и драйвер.
target_link_libraries(my_firmware PRIVATE
    mir_gui::app
    my_display)
```

Прошивка линкует `my_display` напрямую. Объектные файлы драйвера попадают
в исполняемый файл при любом порядке статических библиотек. Для приложения
на чистом C укажите в `OPTIONS` также `"MIR_GUI_BUILD_APP OFF"` и линкуйте
`my_display`: он уже передаёт зависимость от `mir_gui::ugfx`.

Если внешний драйвер уже описан отдельным INTERFACE-таргетом с include-путями,
его можно подключить к `mir_gui_gdisp_config`:

```cmake
target_link_libraries(mir_gui_gdisp_config INTERFACE my_display_config)
```

Не линкуйте к `mir_gui_gdisp_config` сам библиотечный таргет драйвера, если он
публично зависит от `mir_gui::ugfx`: получится цикл. Для конфигурации нужны
только include-пути.

`mir_gui_gdisp_config` и `mir_gui_os` — реальные имена таргетов. ALIAS-имена
`mir_gui::gdisp_config` и `mir_gui::os` нельзя изменять через
`target_include_directories`/`target_link_libraries`.

## gfxconf.h

По умолчанию CMake генерирует `gfxconf.h` в каталоге сборки. Чтобы использовать
конфигурацию прошивки, передайте в CPM `"MIR_GUI_CONFIG_DIR ${CMAKE_CURRENT_SOURCE_DIR}/config"`.
Таргет `mir_gui::ugfx` передаёт полный путь к выбранному файлу ядру, драйверу
и приложению. В их исходниках подключайте `gfx.h`.

При собственном `gfxconf.h` параметры графики и ОС задаются в этом файле.
Если в нём отключены виджеты, передайте также `"MIR_GUI_BUILD_APP OFF"`.

## Опции

| Опция | По умолчанию |
| --- | --- |
| `MIR_GUI_OS` | `freertos` |
| `MIR_GUI_HEAP_SIZE` | `10240` |
| `MIR_GUI_ENABLE_TEXT` | `ON` |
| `MIR_GUI_ENABLE_UTF8` | `OFF` |
| `MIR_GUI_ENABLE_IMAGES` | `OFF` |
| `MIR_GUI_IMAGE_FORMATS` | `BMP`, применяется при включённых изображениях |
| `MIR_GUI_ENABLE_WIDGETS` | `ON` |
| `MIR_GUI_BUILD_APP` | `ON`, при генерации конфига без виджетов собирается только ядро |
| `MIR_GUI_ENABLE_MULTITHREAD` | `OFF` без виджетов, с виджетами многопоточность включается автоматически |
| `MIR_GUI_ENABLE_USER_FONTS` | `ON` |
| `MIR_GUI_PIXELFORMAT` | пусто — берётся `GDISP_LLD_PIXELFORMAT` драйвера |
| `MIR_GUI_FONTS` | `fixed_5x8;fixed_7x14` |
| `MIR_GUI_CONFIG_DIR` | пусто |
| `MIR_GUI_BUILD_TESTS` | `OFF` |

`MIR_GUI_PIXELFORMAT` можно задать как `MONO`, `RGB565` или `RGB888`, если нужно
переопределить формат драйвера.

Виджеты требуют `MIR_GUI_ENABLE_TEXT=ON`. Для минимальной сборки GDISP
передайте `"MIR_GUI_ENABLE_WIDGETS OFF"` и `"MIR_GUI_ENABLE_TEXT OFF"`.
Для изображений включите `"MIR_GUI_ENABLE_IMAGES ON"`. Доступны декодеры
`BMP`, `GIF`, `JPG`, `PNG` и `NATIVE`. Несколько форматов в CPM задаются
одной строкой, например `"MIR_GUI_IMAGE_FORMATS BMP,PNG"`. Изображение
из массива байтов можно открыть через `gdispImageOpenMemory()`.

## Проверка

Из корня модуля выполните команды, подставив путь к своему `CPM.cmake`.

```sh
cmake -S . -B build-check -DMIR_GUI_BUILD_TESTS=ON -DCPM_FILE=/path/to/CPM.cmake
ctest --test-dir build-check -C Debug --output-on-failure
```

CTest собирает три отдельных приложения с тестовым драйвером и запускает их
на хосте. Проверяются виджеты и вывод BMP из памяти, ядро на C без виджетов
и пользовательский `gfxconf.h`. Если опустить `CPM_FILE`, те же проекты
проверят подключение через `add_subdirectory`. С CMake 3.16 запустите
`ctest -C Debug --output-on-failure` из каталога `build-check`.

## Релизы

При открытии или обновлении pull request и при push в `master` GitHub Actions
собирает ZIP с исходниками, проверяет SHA-256 и запускает все три профиля
CTest из распакованного архива.

Чтобы опубликовать релиз, укажите новую версию в корневом файле `VERSION`
в формате `x.y.z`, отправьте изменения на GitHub и запустите
**Actions → Release → Run workflow** для нужной ветки. Для предварительного
выпуска включите `prerelease`. После успешных тестов workflow создаст GitHub
Release с тегом `v<версия>` и приложит `UGFX_v<версия>.zip` и
`UGFX_v<версия>.zip.sha256`.

Чтобы подключить опубликованный пакет через CPM.cmake, замените `SOURCE_DIR`
в примере выше на `URL` и `URL_HASH`. Для версии `0.1.0` это выглядит так
(подставьте первые 64 шестнадцатеричных символа из файла `.zip.sha256`):

```cmake
CPMAddPackage(
    NAME mir-gui
    URL "https://github.com/embeddteam/UGFX_Pkg_Cpp/releases/download/v0.1.0/UGFX_v0.1.0.zip"
    URL_HASH "SHA256=<хеш из UGFX_v0.1.0.zip.sha256>"
    OPTIONS "MIR_GUI_OS freertos")
```
