# Планы установки: crDroid 11 и стоковая MIUI (для передачи агенту)

> **Предупреждение.** Текущий загрузчик является посторонней сборкой (`miflshaboot`), нестабильной и небезопасной. Планы установки описаны для текущего состояния устройства; первоочередная задача — устранение дефекта разблокировки: [HANDOFF_UNLOCK_RESEARCH.md](HANDOFF_UNLOCK_RESEARCH.md).

> Дополнение к `HANDOFF_CURRENT_PROBLEMS.md`. Содержит результаты анализов субагентов, выполненных 21–26.11.2026. Перечисленные действия не применялись — выполнено только планирование.

---

## 1. Диагностика перезагрузки при загрузке TWRP 3.7 из раздела `recovery`

**Вывод: загрузчик не является прямой причиной; изменение загрузчика не требуется.**
- Отображение экрана TWRP в течение approximately 1 с означает, что загрузчик передал управление ядру и ramdisk; это не ошибка верификации образа.
- Образ в разделе `recovery` записан корректно: MD5 первых 36 519 936 байт = `bdbe82be…`.
- Причина — завершение работы TWRP 3.7 на ранней стадии инициализации из‑за несовместимого состояния разделов: `cust` содержал vendor Android 14 (`ro.vendor.build.version.release=14`), `/data` использовал FBE (`ro.crypto.state=encrypted`, `type=file`). TWRP 3.7 выполняет активную инициализацию шифрования и vendor; TWRP 3.4 завершает загрузку успешно.
- Проверка `e2fsck -n` для раздела `system` ранее показывала `clean` (образ PixelOS SAR с исправной файловой системой).
- Разделов `product`, `system_ext`, `metadata`, `vendor` — **нет** (только `cust` как vendor).
- pstore/last_kmsg пусты.

**Безопасные шаги (не применялись):** инвентаризация разделов из TWRP 3.4, чтение recovery.log, проверка `e2fsck -n`, затем приведение `system`/`cust`/`data` в согласованное состояние. Разделы `aboot`/`abootbak` не изменять.

---

## 2. Установка crDroid 11 MICROG — два блокера

Файл: `O:\markw\crDroidAndroid-11.0-20250412-markw-v7.52-MICROG.zip` (MD5 `A20D31B5…`).

### Блокер A — updater-script
Пишет **4 раздела**: `system`, `cust`(vendor), **`product`**, **`system_ext`**, затем `boot.img`. На markw нет `product`/`system_ext` → `block_image_update` упадёт.

### Блокер B — vendor fstab (важнее!)
В `vendor.new.dat.br` crDroid'а лежит `fstab.qcom` с first-stage-mount:
```
/dev/block/.../by-name/system_ext -> /system_ext   (ro, wait,first_stage_mount)
/dev/block/.../by-name/product    -> /product      (ro, wait,first_stage_mount)
```
Даже если убрать строки из updater-script, загруженный vendor будет пытаться смонтировать несуществующие block device → зависание на starters загрузки.

### Ранжированные варианты
| Вариант | Суть | Оценка |
|---|---|---|
| **A+ (рекомендуется агентом)** | mod zip (убрать product/system_ext из updater) + **патч fstab в vendor после прошивки** + **ручная вставка содержимого product/system_ext в /system** | Средняя сложность, риск SELinux, шанс загрузки средне-низкий |
| C | Откат к LOS 18.1 / поиск другого билда без product/system_ext | Самый безопасный |
| B | Полный репак слиянием product/system_ext в /system | Сложно, легко ошибиться |
| D | loop-образы через fstab | Очень рискованно |
| A только | Просто убрать строки | Почти наверняка не загрузится |

### Практический порядок (если ставить этот же zip)
1. На ПК — модифицировать zip: убрать два блока `block_image_update` для product/system_ext (Python `zipfile`), оставить system/cust/boot.
2. Извлечь `product.new.dat.br` и `system_ext.new.dat.br` → brotli → sdat2img → получить содержимое (нужен Linux/WSL + ext4 mount).
3. `fastboot boot twrp-3.4` → Format Data → `twrp install` модифицированного zip → **НЕ ребутить**.
4. В TWRP: смонтировать vendor/system, убрать из `/vendor/etc/fstab.qcom` строки с `by-name/product` и `by-name/system_ext`, влить содержимое в `/system/product` и `/system/system_ext`, проверить симлинки `/product`, `/system_ext`.
5. `adb reboot`, ждать 5–15 мин.
6. При неудаче — откат к LOS 18.1 из бэкапов.

⚠️ Перед прошивкой **не нужно** заранее восстанавливать LOS cust — crDroid всё равно перезапишет vendor. **Нужно** Format Data (снять FBE).

---

## 3. Стоковая MIUI 9.5.3.0 (скачивается)

Файл: `F:\markw_global_images_V9.5.3.0.MBEMIFA_20180406.0000.00_6.0_global_bd90722df5.tgz` (на момент отчёта ещё не скачан).

### Что извлечь (must keep)
`system.img`, `boot.img`, `recovery.img`, `cust.img`, `cache.img`, `images/rawprogram0.xml`, `images/patch0.xml`, `flash_all*.bat/sh` (справка, **не запускать**).

### Что только как референс, НЕ шить
`emmc_appsboot.mbn` (сток aboot), `persist.img`, `NON-HLOS.bin` (модем), прочие `.mbn/.bin`, `gpt_*.bin`, `userdata.img`.

### Оценка пользы
- Стоковый `cust.img` (Android 6) — **не** Treble vendor, **не починит** TWRP 3.7 и **не поможет** crDroid 11 (тот перезапишет cust).
- Сток `system+boot` — годится как безопасная известная база (coherent stock restore), но не решает проблему product/system_ext.
- ARB: MIUI 9.5.3.0 старый; **не шить** bootloader/TrustZone — только system/boot/recovery/cust/cache.

### Статус: СКАЧАНО И ИЗВЛЕЧЕНО (26.11.2026)
- Файл: `O:\markw\markw_global_images_V9.5.3.0.MBEMIFA_20180406.0000.00_6.0_global_bd90722df5.tgz`
- Размер 1 567 030 536 байт, **MD5 `BD90722DF5CA344EDC4C06B2CB4E521B`** (совпадает с `bd90722df5` в имени ✅), SHA256 `6AC799558F24F8DE05F2F1EEE6985F1151CAB6E10D8A364BBB390E91898D9546`.
- Извлечено в `O:\markw\stock_firmware\V9.5.3.0.MBEMIFA\markw_global_images_..._global\` скриптом `O:\markw\scripts\extract_stock.py`.

| Образ | Размер, байт | Тип | MD5 | Комментарий |
|---|---:|---|---|---|
| `system.img` | 2478629424 | **sparse** | `B983550AD42F333020944C92684AC2F2` | сток Android 6; нужен `simg2img` для raw |
| `cust.img` | 357629416 | **sparse** | `E67A9A837B2C07F8E2252ADF2C1CCEC3` | кастом-раздел MIUI (НЕ Treble vendor) |
| `boot.img` | 21867850 | raw (ANDROID!) | `F6A4BE74DA5366F19A9DADB0C4C879DC` | сток boot |
| `recovery.img` | 23197006 | raw (ANDROID!) | `DC60D39ACDFD41E88C4A0DCCC7F61EB1` | сток MIUI recovery, не TWRP |
| `cache.img` | 6398160 | sparse | `C9026AA21284A5C6575573BAD6C67531` | |
| `persist.img` | 4829380 | sparse | `33E986A3A06D117793F8F934A3AAA4FA` | **только референс, НЕ шить** |
| `splash.img` | 12442624 | raw (SPLASH) | — | логотип |
| `emmc_appsboot.mbn` | 599692 | ELF | — | **сток aboot — НЕ шить** |
| `NON-HLOS.bin` | 88080384 | raw | — | модем, референс |

Также извлечены `rawprogram0.xml`, `patch0.xml`, `flash_all*.bat/sh`, `misc.txt` — справка, **не запускать**.

### Команды (для справки)
```powershell
Get-FileHash 'O:\markw\markw_global_images_..._bd90722df5.tgz' -Algorithm MD5
tar -tf 'O:\markw\markw_global_images_..._bd90722df5.tgz'
python O:\markw\scripts\extract_stock.py
```

---

## 4. Сводная рекомендация для следующего агента

1. Разделы `aboot`/`abootbak` не изменять ни при каких обстоятельствах (EDL недоступен).
2. Рабочий вход в recovery — только `fastboot boot twrp-3.4.0-1-markw.img`; TWRP 3.7 из раздела ребутится из‑за Android 14 vendor.
3. Текущий `system` — PixelOS 14 SAR (e2fsck clean), `cust` — Android 14 vendor, `boot` — LOS 18.1, `userdata` — чистый FBE, `recovery` — TWRP 3.7 (ребутится).
4. Если цель — **crDroid 11**: идти по A+ (мод zip + патч fstab + вставка product/system_ext), либо найти другой билд. Откат к LOS 18.1 всегда под рукой (бэкапы целы).
5. Если цель — **безопасная база**: дождаться сток MIUI, извлечь system/boot/cust, либо просто восстановить LOS 18.1 из `O:\markw\backups\pixelos14_migration\markw_backup_pixelos14\`.
