# Итог диагностики bootloop (markw, LOS 18.1)

> Состояние на 26.11.2026. Все перечисленные действия выполнялись; результат отрицательный. Документ для передачи другому агенту.

## Исключённые причины (проверено experimentally)
| Проверка | Результат |
|---|---|
| Побайтовое восстановление boot/system/cust из бэкапа LOS 18.1 | MD5 совпали; bootloop сохраняется |
| Форматирование `/data` в чистый ext4 (многократно, включая до и после battery) | bootloop сохраняется |
| Чистая установка LOS 18.1 из ZIP через TWRP 3.4 (Format Data + вайпы + install, `script succeeded`) | bootloop сохраняется |
| Восстановление persist из бэкапа LOS-эпохи | bootloop сохраняется |
| Очистка `misc` (BCB), пересоздание `cache` | bootloop сохраняется |
| `modem`/`devinfo`/`aboot` побайтно совпадают с бэкапом | изменения не обнаружены |
| Сравнение firmware-разделов с эталонной MIUI 9.5.3.0 | все отличаются, но нет бэкапов «до экспериментов»; доказать дрейф нельзя |
| pstore/ramoops после неудачной загрузки | пусто |
| instrumentation boot.img (логгер в `/cache`) | невозможно: first-stage ramdisk без init.rc/sh/toybox/logcat |

## Оставшиеся непроверенные гипотезы
1. **Firmware/TrustZone chain** (`devcfg`, `tz`/`keymaster`/`cmnlib`/`lksecapp`)Changed во время Android 14-опытов — доказать нельзя, восстановление без EDL опасно (hard-brick).
2. **Патченный aboot** (чужой LK) — работал в начале проекта, но остаётся неподтверждённым; заменять без EDL нельзя.
3. **Keymaster/TZ состояние**, не видимое через доступные интерфейсы.

## Почему дальше тупик
- Нет ADB во время загрузки, нет pstore, нет UART/JTAG.
- Boot.img instrumented невозможен без замены boot-критичных компонентов.
- Прошивка firmware/aboot без EDL = риск hard-brick.

## Безопасные варианты (на выбор пользователя)
1. **Официальный Mi Unlock** (с 4PDA/XDA): restoring MIUI, привязка Mi-аккаунта, ожидание, официальная утилита. Даёт bootloader как у обычных пользователей (TWRP 3.7/OrangeFox/Android 17). Требует аккуратного staged-плана; aboot не подменяется.
2. **Остановиться** и передать устройство/документацию специалисту с EDL/testpoint-оборудованием.
3. **Не рекомендуется:** слепая прошивка firmware/aboot «на авось».

## Файлы документации
- `HANDOFF_CURRENT_PROBLEMS.md`, `HANDOFF_INSTALL_PLANS.md`, `HANDOFF_UNLOCK_RESEARCH.md`, `HANDOFF_MI_UNLOCK.md`
- `FORUM_RESEARCH.md` (4PDA/XDA/GitHub)
- `CURRENT_HASHES.txt`, `FIRMWARE_HASHES_CURRENT.txt`, `FIRMWARE_COMPARISON.txt`
- `BOOTLOOP_TEST_LOG.md`, `PERSIST_RESTORE_TEST.md`, `CLEAN_FLASH_TEST.md`
- `DIAGNOSTIC_RUNBOOK.md`, `BOOT_FAILURE_LOGS.txt`
- Резервные копии: `O:\markw\backups\original_stock\`, `O:\markw\backups\pixelos14_migration\`
