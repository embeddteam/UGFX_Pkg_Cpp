# Подготовка GuiFramework к подключению через CPM.cmake

План выделения `GuiFramework` в переиспользуемый CMake-модуль, который MIR и другие проекты подключают через `CPMAddPackage`. Составлен 1 декабря 2026 года. Документ описывает целевое устройство и порядок работ; код в нём пока не менялся.

## Цель

- Подключать uGFX, `UGFX_GuiApp` и драйвер дисплея одной командой `CPMAddPackage`, без правок исходников модуля под конкретную плату.
- Настраивать uGFX и GUI через CMake-опции с разумными значениями по умолчанию, сохраняющими текущее поведение МИР 10.
- Подменять драйвер дисплея, не меняя ядро модуля, и допускать драйвер вне репозитория модуля.
- Собирать модуль как из отдельного репозитория, так и из подкаталога `GuiFramework` текущего репозитория (через `SOURCE_SUBDIR`).

## Текущее состояние

| Проблема | Где | Следствие для модуля |
| --- | --- | --- |
| Конфигурация uGFX зашита в исходник | `GuiFramework/UGFX/Config/gfxconf.h` | Нельзя включить или отключить функцию без правки файла |
| Размеры экрана заданы в CMake ядра | `GuiFramework/UGFX/CMakeLists.txt` (`GDISP_SCREEN_WIDTH`, `GDISP_SCREEN_HEIGHT`) | Нельзя использовать другую панель |
| Цикл ссылок | `UGFX` линкует `Epaper_Ugfx_If`, `Epaper_Ugfx_If` линкует `UGFX` | Мешает переходу на `STATIC`-таргеты |
| Драйвер знает про прошивку | `Epaper_Ugfx_If/Src/gdisp_lld_SSD1306.c` включает `epaper.h`, `heap_ext_sram.h`, `data.h`, `section.h` | Модуль нельзя собрать вне MIR |
| Нет точки выбора драйвера | `Epaper_Ugfx_If` | Драйвер и шина слиты в один каталог |
| Вложенные `project()` | Каждый подкаталог `GuiFramework` | Конфликты с родительским проектом |
| Глобы без `CONFIGURE_DEPENDS` | Все три `CMakeLists.txt` | Новые файлы не попадают в сборку без переконфигурирования |
| Подавление предупреждений по путям | Корневой `CMakeLists.txt` MIR, `GuiFramework/*.c` | После выноса в отдельный репозиторий перестанет работать |

## Целевая структура

```text
ugfx-gui/
  CMakeLists.txt
  cmake/
    ugfx-gui-options.cmake
    gfxconf.h.in
    ugfx-gui-config.cmake.in
  ugfx/                 # uGFX 2.9, gfx_mk_extended.c, gfxconf.h.in
  gui-app/              # UGFX_GuiApp
  display/
    common/Inc/ugfx_gui_display_port.h
    ssd1306/
      CMakeLists.txt
      Inc/gdisp_lld_config.h
      Src/gdisp_lld_SSD1306.c
  ports/
    gdisp-cpp/          # необязательный мост GDISP_Interface → порт
```

Таргеты:

| Таргет | Тип | Состав |
| --- | --- | --- |
| `ugfx_gui_ugfx` | `STATIC` | uGFX, сгенерированный `gfxconf.h`, шрифты |
| `ugfx_gui_app` | `STATIC` | `UGFX_GuiApp`, `PUBLIC ugfx_gui::ugfx` |
| `ugfx_gui_display_ssd1306` | `STATIC` | LLD, свой `gdisp_lld_config.h`, размеры экрана |
| `ugfx_gui::ugfx`, `ugfx_gui::app` | `ALIAS` | Публичные имена |
| `ugfx_gui::display` | `ALIAS` | Выбранный драйвер; отсутствует при `UGFX_GUI_DISPLAY_DRIVER=none` |

Правила для кода модуля:

- Один `project()` на корень модуля; целевые каталоги без `project()`.
- Никаких обращений к `CMAKE_SOURCE_DIR` и `CMAKE_BINARY_DIR` родителя, только `PROJECT_SOURCE_DIR` и `CMAKE_CURRENT_*`.
- Явные списки исходников или `GLOB_RECURSE ... CONFIGURE_DEPENDS`.
- Предупреждения настраиваются `target_compile_options` внутри модуля, без привязки к путям родителя.

## Конфигурация библиотеки

Настройки передаются опциями и превращаются в сгенерированный `gfxconf.h`. Задавать их через `target_compile_definitions` нельзя: `gfxconf.h` жёстко определяет макросы, и `-D` даёт конфликт или молча проигрывает.

| Опция | По умолчанию | Назначение |
| --- | --- | --- |
| `UGFX_GUI_OS` | `freertos` | ОС uGFX: `freertos`, `raw32`, `win32`, `linux` |
| `UGFX_GUI_HEAP_SIZE` | `10240` | `GFX_OS_HEAP_SIZE` |
| `UGFX_GUI_ENABLE_TEXT` | `ON` | `GDISP_NEED_TEXT`, шрифты |
| `UGFX_GUI_ENABLE_UTF8` | `ON` | `GDISP_NEED_UTF8` |
| `UGFX_GUI_ENABLE_IMAGES` | `ON` | `GDISP_NEED_IMAGE` |
| `UGFX_GUI_ENABLE_WIDGETS` | `ON` | `GWIN_NEED_*` текущего набора |
| `UGFX_GUI_ENABLE_MULTITHREAD` | `ON` | `GDISP_NEED_MULTITHREAD` |
| `UGFX_GUI_PIXELFORMAT` | `MONO` | `GDISP_PIXELFORMAT` |
| `UGFX_GUI_FONTS` | `fixed_5x8;fixed_7x14;fixed_10x20` | Встроенные шрифты |
| `UGFX_GUI_ENABLE_USER_FONTS` | `ON` | `GDISP_INCLUDE_USER_FONTS` |
| `UGFX_GUI_DISPLAY_DRIVER` | `ssd1306` | Каталог драйвера, `none` или своё имя |
| `UGFX_GUI_DISPLAY_WIDTH` | `296` | Ширина панели, уходит в драйвер |
| `UGFX_GUI_DISPLAY_HEIGHT` | `128` | Высота панели, уходит в драйвер |
| `UGFX_GUI_DISPLAY_PORT_TARGET` | пусто | Таргет с реализацией порта |
| `UGFX_GUI_CONFIG_DIR` | пусто | Свой `gfxconf.h` вместо шаблона |
| `UGFX_GUI_BUILD_TESTS` | `OFF` | Тесты и вспомогательные таргеты модуля |

Требования к реализации опций:

- Все опции объявляются через `set(... CACHE ...)` с значениями по умолчанию; `FORCE` не использовать, чтобы `CPMAddPackage(... OPTIONS ...)` и родительский проект могли их задать.
- `cmake/ugfx-gui-options.cmake` проверяет значения (`UGFX_GUI_OS`, существование каталога драйвера, ширину и высоту) и падает с `FATAL_ERROR` на конфигурировании.
- `configure_file(cmake/gfxconf.h.in ... @ONLY)` пишет `gfxconf.h` в каталог сборки; этот каталог добавляется в include-пути `BEFORE`, чтобы перекрыть `ugfx/Config`.
- Значения флагов подставляются строками `TRUE`/`FALSE` в стиле uGFX, а не `0`/`1`.
- `UGFX_GUI_CONFIG_DIR` полностью заменяет шаблон для нестандартных сборок.

## Драйверы дисплея

Разделить три сущности, которые сейчас находятся в `Epaper_Ugfx_If`:

1. **LLD uGFX** — `gdisp_lld_*.c` и его собственный `gdisp_lld_config.h` с `GDISP_HARDWARE_*` и `GDISP_LLD_PIXELFORMAT`.
2. **Порт платы** — инициализация, reset, CS, команда, данные, обновление экрана, выделение буфера кадра, сообщение об ошибке.
3. **Выбор драйвера** — CMake-опция в прошивке, а не код.

Контракт порта — один C-заголовок:

```c
typedef struct {
    int  (*init)(void);
    void (*reset)(bool state);
    void (*select)(bool on);
    void (*send_cmd)(uint8_t cmd);
    void (*send_data)(const uint8_t *data, uint16_t len);
    void (*flush)(const uint8_t *buf, uint16_t pages, uint16_t page_size);
    void *(*alloc_framebuffer)(size_t size);
    void (*report_error)(int code);
} UgfxGuiDisplayPort_t;

extern const UgfxGuiDisplayPort_t UgfxGuiDisplayPort;
```

Требования:

- LLD вызывает только `UgfxGuiDisplayPort`; `epd_*`, `pvMallocExternalSDRAM`, `SET_STATUS`, FreeRTOS-примитивы остаются в адаптере MIR.
- Размеры панели приходят из опций `UGFX_GUI_DISPLAY_WIDTH/HEIGHT`; `EPD_W`, `EPD_H`, `EPD_W_BUFF_SIZE` из LLD убираются.
- Каждый драйвер — отдельный каталог и отдельный таргет, линкующий `PUBLIC ugfx_gui::ugfx` и `PRIVATE` порт.
- `UGFX_GUI_DISPLAY_DRIVER=none` создаёт пустой `INTERFACE`-таргет; родитель линкует свой драйвер и порт сам.
- Одновременная работа нескольких драйверов (`GDISP_DRIVER_LIST` в `gfxconf.h`) в план не входит; режим «один драйвер на прошивку» покрывает текущие задачи.

## Подключение через CPM

Первый этап — без дробления репозитория:

```cmake
CPMAddPackage(
    NAME ugfx-gui
    SOURCE_DIR "${CMAKE_SOURCE_DIR}/GuiFramework"
    OPTIONS
        "UGFX_GUI_DISPLAY_DRIVER ssd1306"
        "UGFX_GUI_DISPLAY_PORT_TARGET ugfx_gui_port_mir10"
        "UGFX_GUI_OS freertos")

target_link_libraries(Mir10_H7 PUBLIC app_mir10 ugfx_gui::app)
```

Целевой этап — отдельный репозиторий:

```cmake
CPMAddPackage(
    NAME ugfx-gui
    GITHUB_REPOSITORY embeddteam/UGFX_Pkg_Cpp
    GIT_TAG v1.0.0
    OPTIONS ...)
```

При разбиении на репозитории ссылку на тег не заменять плавающей ветвью. `CPMFindPackage` и `find_package(ugfx-gui CONFIG)` добавляются только если понадобится установленная версия пакета; сейчас достаточно `CPMAddPackage`.

## Этапы работ

### Этап 1. Опции и генерируемый gfxconf

- [ ] Перенести текущие значения `gfxconf.h` в `cmake/gfxconf.h.in` и опции с теми же значениями по умолчанию.
- [ ] Добавить `cmake/ugfx-gui-options.cmake` с проверкой значений.
- [ ] Генерировать `gfxconf.h` в каталог сборки и подключать его `BEFORE` встроенного `UGFX/Config`.
- [ ] Убрать `cmake_minimum_required` и `project()` из подкаталогов, оставить один `project()`.

Критерий готовности: `Mir10_H7` собирается, состав `gfxconf.h` совпадает с текущим, экран и шрифты не меняются.

### Этап 2. Разделение таргетов

- [ ] Разорвать цикл `UGFX ↔ Epaper_Ugfx_If`.
- [ ] Ввести `ugfx_gui_ugfx`, `ugfx_gui_app`, `ugfx_gui_display_*` со `STATIC`-типами и `ALIAS`-именами `ugfx_gui::*`.
- [ ] Перенести размеры экрана из `UGFX/CMakeLists.txt` в таргет драйвера.
- [ ] Перейти на явные списки исходников или `CONFIGURE_DEPENDS`.
- [ ] Задать политику предупреждений внутри модуля.

Критерий готовности: `Mir_F4` и `Mir_H7` не изменились, `Mir10_H7` и `Mir10_Visual_H7` собираются через `ugfx_gui::app`.

### Этап 3. Порт дисплея

- [ ] Добавить `ugfx_gui_display_port.h` и перевести LLD на него.
- [ ] Вынести из LLD `epaper.h`, `heap_ext_sram.h`, `data.h`, `section.h` и обращения к `SET_STATUS`.
- [ ] Реализовать `ugfx_gui_port_mir10` в MIR поверх `epd_*`, `pvMallocExternalSDRAM` и `SET_STATUS`.
- [ ] Разнести `GDISP_Api`/`GDISP_Interface` в необязательный каталог `ports/` или удалить, если порт их заменяет.
- [ ] Проверить размеры `GDISP_SCREEN_*` против `EPD_W`/`EPD_H` и отсутствие магических констант в LLD.

Критерий готовности: LLD собирается без include-путей прошивки; МИР 10 рисует и обновляет экран как до изменений, частичное обновление и переход в deep sleep работают.

### Этап 4. CPM внутри MIR

- [ ] Заменить `add_subdirectory(GuiFramework)` на `CPMAddPackage` с `SOURCE_DIR`.
- [ ] Заменить `UGFX` и `UGFX_GuiApp` в `target_link_libraries` на `ugfx_gui::app`.
- [ ] Убрать подавление предупреждений по путям `GuiFramework/*` из корневого `CMakeLists.txt`.

Критерий готовности: все таргеты МИР 10 собираются без упоминаний внутренних таргетов модуля.

### Этап 5. Отдельный репозиторий

- [ ] Перенести каталог в репозиторий `ugfx-gui`, поставить тег `v1.0.0`.
- [ ] Заменить `SOURCE_DIR` на `GITHUB_REPOSITORY` и `GIT_TAG`.
- [ ] При необходимости добавить `install(EXPORT)` и `ugfx-gui-config.cmake`.
- [ ] Описать в README модуля опции, порт дисплея и порядок подключения.

Критерий готовности: чистая сборка МИР 10 из свежего клона без локальных путей к `GuiFramework`.

## Проверка

| Этап | Сборка | Аппаратные тесты |
| --- | --- | --- |
| 1–2 | `Mir_F4`, `Mir_H7`, `Mir10_H7`, `Mir10_Visual_H7` | Не требуются, если меняется только упаковка |
| 3 | `Mir10_H7` | `Mir10_Test_Gui_H7`, для мнемосхем — `Mnemo` |
| 4–5 | `pack_firmware` | `Mir10_Test_Gui_H7` и короткий осмотр экрана на терминале |

Сборка — в каталоге агента по `MIR_AGENT_BUILD_DIR` с пресетом `agent-RelWithDebInfo`. После этапов 3–5 аппаратный прогон обязателен: модуль меняет драйвер дисплея.

## Риски и открытые вопросы

- **Порядок include-путей.** `gfxconf.h` ищется по include-путям; каталог сборки обязан идти первым, иначе молча возьмётся встроенный конфиг. Проверять по `-H` или препроцессингу в отладочной сборке.
- **Размер кадра.** Сейчас буфер выделяется через `pvMallocExternalSDRAM` из SDRAM; при замене панели размер должен оставаться согласованным с `EPD_W_BUFF_SIZE * EPD_H`. Порт обязан возвращать понятную ошибку при нехватке памяти.
- **FreeRTOS-примитивы в LLD.** Семафор частичного обновления остаётся в LLD; при переносе на другую ОС это нужно закрыть портом или опцией `UGFX_GUI_OS`.
- **Двойное владение GUI-кодом.** `Application/Gui` остаётся в MIR; модуль даёт только ядро и базовые классы. Если понадобится общий UI-слой, это отдельный шаг.
- **Версия uGFX.** Встроенная 2.9 с локальными правками (`gfx_mk_extended.c`); обновление до upstream не входит в план.
- **Несколько дисплеев одновременно.** Режим `GDISP_DRIVER_LIST` откладывается; включать только при появлении реальной задачи.
- **Совместимость прошивок.** Перенос не должен менять формат данных и протоколы МИР 10; проверяется обычной сборкой и тестами МИР 10.
