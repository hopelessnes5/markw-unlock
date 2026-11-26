# HANDOFF — текущие проблемы и полная история (для передачи другому агенту)

> 🚨 **ВНИМАНИЕ:** описанный здесь метод разблокировки (патч `miflshaboot`) **нестабилен и небезопасен** — это подмена загрузчика чужим билдом, а не официальный разлок. См. [HANDOFF_UNLOCK_RESEARCH.md](HANDOFF_UNLOCK_RESEARCH.md).

> Документ подготовлен 21.11.2026. Назначение: передать **точное состояние устройства**, все выполненные действия и результаты анализов агенту, который будет исправлять ситуацию.
> ⚠️ **НЕ выполнять никаких действий с aboot без полного понимания рисков — EDL недоступен.**

---

## 1. Устройство и исходное (рабочее) состояние

| Параметр | Значение |
|---|---|
| Устройство | Xiaomi Redmi 4 Prime / Pro / Premium, `markw` (wt88553), MSM8953 / Snapdragon 625 |
| RAM / Storage | 3 ГБ / 32 ГБ eMMC, MicroSD 15 ГБ (смонтирована как `/sdcard1`) |
| Разметка | **A-only, legacy, НЕ dynamic partitions**. Нет разделов `super`, `vbmeta`, `dtbo`, `vendor_boot`, `product`, `system_ext` |
| Разделы (by-name) | `aboot`(p19), `abootbak`(p20), `boot`(p21), `recovery`(p22), `devinfo`(p23), `system`(p24), `cache`(p25), `persist`(p26), `cust`(p48 = vendor), `userdata`(p49) и др. |
| Ядро | `4.9.337-Prototype-v7-Re-based` |
| Загрузчик | **Патченный** `emmc_appsboot.mbn` (метод разблокировки CVE-2019-2215), записан в `aboot` И `abootbak` |
| Исходная рабочая система | **LineageOS 18.1 Revived** `18.1-20260901-UNOFFICIAL-markw`, Android 11, root Magisk 26.1, TWRP 3.7.0_12-1 в `recovery` |
| ADB | Беспроводной, serial меняется после каждой перезагрузки. USB serial = `45cedca17d63`. Примеры портов: 41989, 39121, 38593, 41365, 41819, 37379, 39885 |

### Исходные контрольные суммы (эталон)

| Файл | Размер | MD5 | SHA256 |
|---|---:|---|---|
| `lineage-rev-18.1-20260901-UNOFFICIAL-markw.zip` | 854946797 | `6D0B3B3F0DFC09CFE3A883B3CA947E27` | `359819415B14B3785036ED1E64281FAFB275DCB0B6384EEE92440B2BB3CF4C86` |
| `twrp_3.7.0_12-1-markw_by_SonicBSV_18_11_2023.img` | 36519936 | `BDBE82BE15D2A0057B5CA77F3BEE242B` | `D28E68061EF87E2CDC66070D8CD175712F3E0FABA341DF965775BFC917372A00` |
| `twrp-3.4.0-1-markw.img` | 36118528 | `A410F492425FC521422EC93AF03DD2FA` | `0FD837A1FF2A34A23AB746A182AB3401A093388402D7AE78D52DD9619330CDEE` |
| `Magisk-v26.1.apk` | 11411692 | `6794A570B8EBFBAA5F596EDA3639EF56` | `AE1A02B1AB608A51D5BC9B323E0588D06D30D9987AC8DA01F4710D76F705DCCB` |

Подробная история первой прошивки/разблокировки: **[docs/FIRST_FLASH_ACTIONS.md](docs/FIRST_FLASH_ACTIONS.md)**.

---

## 2. КАК ЗАЛОМАЛИ (хронология этой сессии)

1. Ставили **MindTheGapps-11.0.0-arm64** для Google Messages → это само по себе было нормально, но…
2. Попытались перейти на **PixelOS 14** (`PixelOS_markw-14.0-20240117-0629.zip`).
3. Перед прошивкой **сделали полные бэкапы критичных разделов** (см. §4) — это хорошо, они целы.
4. **ОШИБКА №1:** перед прошивкой затёр `system` и `cache` через `dd if=/dev/zero` — вместо форматирования через TWRP. Это создало нестандартную базу для `block_image_update`.
5. Установили PixelOS через `twrp install` (TWRP 3.4) → `script succeeded`, но **bootloop на анимации Google**.
6. Пробовали `fastboot flash boot pixelos14_boot.img` → без результата.
7. Собрали raw `system_raw.img`/`cust_raw.img` из brotli-пейлоуза (sdat2img) и прошили через fastboot → **всё равно bootloop**.
8. Пробовали прошить OrangeFox и TWRP 3.7.1 через `fastboot boot` → не грузятся (уходит в Android bootloop/fastboot), работает только `fastboot boot twrp-3.4.0-1-markw.img`.
9. **ОШИБКА №2 (критичная):** начали откат к LOS 18.1 и **прервали его посредине** по просьбе пользователя. Успело записаться:
   - ✅ `boot` → **LOS 18.1 boot.img** (OKAY)
   - ⚠️ `system` → **только 1-я часть из 5** (`Sending sparse 'system' 1/5 (517260 KB) OKAY`), остальные 4 части НЕ записаны → **раздел system сейчас в неполном/сломанном состоянии**
   - `cust` и `recovery` — НЕ тронуты в этом откате (`cust` = PixelOS, `recovery` = TWRP 3.7)

---

## 3. ТЕКУЩЕЕ СОСТОЯНИЕ УСТРОЙСТВА (на момент передачи)

| Раздел | Что там сейчас | Статус |
|---|---|---|
| `aboot` / `abootbak` | Патченный `emmc_appsboot.mbn` (SHA256 `804E331A...`) | ✅ НЕ трогался, рабочий |
| `boot` | **LOS 18.1 boot.img** (перезаписан при прерванном откате) | ⚠️ не совпадает с system |
| `system` | **Частично записан** — только 1/5 бэкапа LOS 18.1 | ❌ **СЛОМАН**, ни LOS, ни PixelOS не загрузится |
| `cust` (vendor) | **PixelOS 14** raw образ (`cust_raw.img`) | ⚠️ несовместим с текущим boot/system |
| `recovery` | **TWRP 3.7.0** (чистый, записан через `fastboot flash recovery`) | ✅ но не грузится через `fastboot boot` (см. ниже) |
| `userdata` | Чистый ext4 (~349 файлов), FBE-атрибуты от Android 14 | ⚠️ TWRP 3.4 не монтирует |
| Режим устройства | **fastboot** (`45cedca17d63 fastboot`) | ✅ fastboot доступен — главный спасательный путь |

---

## 4. БЭКАПЫ (все целы, проверены по MD5)

Каталог: `O:\markw\backups\pixelos14_migration\markw_backup_pixelos14\`

```
aboot.img      1048576  MD5 86DBC88537361879C936ABADE279841B
abootbak.img   1048576  MD5 86DBC88537361879C936ABADE279841B
boot.img      67108864  MD5 E9DD896DD9555F61A42198F9A7678919   <- LOS 18.1 boot
cust.img     536870912  MD5 6309172F1DD01DFEDB14E2993327E5B6   <- LOS 18.1 vendor
recovery.img  67108864  MD5 F375BDE6A9A9B4A4232E106DEA53C1E5   <- TWRP 3.7
system.img  3221225472  MD5 137D346D7FAF3B55FFDF1EA1345020D0   <- LOS 18.1 system
devinfo.img    1048576  MD5 51CE9F1D4755F033FFFC9E702F4EE612
persist.img   33554432  MD5 5BAB98F55C16AEF1AB561D949AE5BEB0
modem.img     88080384  MD5 A1BF64DD6A0D11B1FE3ABB43AD2F336F
modemst1.img   1572864  MD5 CF21DE38436DE5B8581091C95DA8E74B
modemst2.img   1572864  MD5 A99DFDAF6661D7F8769DF6D3094B78CB
fsg.img        1572864  MD5 30C5B6ED7CFA9872374EDEF60419B752
fsc.img           1024  MD5 0F343B0931126A20F133D67C2B018A3B
splash.img    20971520  MD5 7A7721F2102C39045BEF1DC3FDE08A0F
```

### Чистые (до патча) бэкапы — теперь ТОЖЕ в репозитории
Каталог `O:\markw\backups\original_stock\` (скопированы из `C:\Users\test drive\Tools\markw\2215\` и `...\bak\bak\`):

| Файл | MD5 | Примечание |
|---|---|---|
| `aboot.orig` | `CAEE9B5E20D9079707909D9C08A86792` | **сток до патча** (SHA256 `BDA339F5...`) |
| `abootbak.orig` | `CAEE9B5E20D9079707909D9C08A86792` | идентичен aboot.orig |
| `devinfo.orig` | `51CE9F1D4755F033FFFC9E702F4EE612` | devinfo не патчился |
| `devinfo.img` | `51CE9F1D4755F033FFFC9E702F4EE612` | копия из bak\bak |
| `fsg.img` | `30C5B6ED7CFA9872374EDEF60419B752` | |
| `splash.img` | `7A7721F2102C39045BEF1DC3FDE08A0F` | |

⚠️ **ВНИМАНИЕ — два разных набора бэкапов EFS/модема:**
| Раздел | `bak\bak` (старый, до патча) MD5 | `O:\...\pixelos14_migration` (перед PixelOS) MD5 |
|---|---|---|
| `modemst1.img` | `B4C95A1052A69727189AC0874C38020A` | `CF21DE38436DE5B8581091C95DA8E74B` |
| `modemst2.img` | `3A31C1699C737D500DDD4422BEE4B1B1` | `A99DFDAF6661D7F8769DF6D3094B78CB` |
| `persist.img` | `3E51916D91770D183853E442AE8820ED` | `5BAB98F55C16AEF1AB561D949AE5BEB0` |

`devinfo`, `fsg`, `splash` — одинаковы в обоих наборах; `modemst1/2` и `persist` — **различаются**. Сохранены оба набора (чистый — в `original_stock\`, второй — в `pixelos14_migration\`). Не перезаписывать один другим без понимания.

Также вне репозитория остался «опасный» патченный образ для сравнения:
- `C:\Users\test drive\Tools\markw\2215\patchbl\miflshaboot\images\emmc_appsboot.mbn` — SHA256 `804E331A...` (патченный, сейчас на устройстве)

---

## 5. РЕЗУЛЬТАТЫ АНАЛИЗОВ (что уже известно)

### 5.1 aboot — НЕ трогать (вердикт субагента)
- Патченный aboot — это **не минимальный diff, а другой билд LK**: отличается ~489 000 байт, 37 117 диапазонов, включая заголовок, serтификаты, код и таблицы панелей.
- Сейчас на устройстве именно патченный (`aboot.img` == `emmc_appsboot.mbn`).
- **Восстановление `aboot.orig` опасно** — может вернуть lock/verify и убить fastboot. EDL недоступен → hard-brick.
- Обе версии содержат строку `fastboot boot command is not available.` рядом с «size is greater than boot image buffer can hold».
- **Вывод:** «чинить aboot» — ловушка. Загрузка новых recovery через `fastboot boot` — это **RAM-boot путь**, который этот aboot может отбрасывать для больших/иначе упакованных образов. А загрузка recovery **из раздела** (кнопками Vol Up+Power) — другой путь; именно так TWRP 3.7 **раньше работал**.

### 5.2 Почему bootloop'ятся SAR-ромы
- PixelOS 14, DerpFest 14 и crDroid 13 — все **SAR (system-as-root)**: в образе `system` нет `build.prop` в корне, он лежит в `/system/build.prop`, `init -> /system/bin/init`.
- Device tree `F:\repos\android_device_xiaomi_markw-4.9` (ядро 4.9) показывает **legacy-разметку**: `fstab.qcom` монтирует `/dev/block/by-name/system` → `/system`, `cust` → `/vendor`, `BOARD_SYSTEM_ROOT_IMAGE` отсутствует.
- Наш patched aboot + legacy boot chain не грузят SAR-образы → анимация Google.
- crDroid 11 MICROG (legacy, но с разделами `product`/`system_ext`) тоже не подходит: на markw нет этих разделов → `block_image_update` упадёт.

### 5.3 Boot image recovery (найденное различие)
| Образ | page_size | kernel_size | ramdisk_size | cmdline |
|---|---:|---:|---:|---|
| TWRP 3.4 (работает) | 4096 | 10764383 | 25342033 | `ttyHSL0 ... earlycon=msm_hsl_uart,0x78af000 ... permissive` |
| TWRP 3.7.0/3.7.1, OrangeFox | 2048 | 12173201 | 24–29 МБ | `ttyMSM0 ... earlycon=msm_serial_dm,0x78B0000 ...` |
| Перепаковка 3.7.1 с page 4096 и cmdline от 3.4 | — | — | — | **не помогла** |

Размеры: 3.4 = 34.4 МБ (грузится), 3.7.0 = 34.8 МБ, 3.7.1 = 37.3 МБ, OF = 39.8 МБ (не грузятся). Возможный лимит RAM-буфера в patched aboot.

---

## 6. ЧТО НУЖНО СДЕЛАТЬ ДАЛЬШЕ (рекомендации)

1. **Немедленно (без трогания aboot):** попробовать загрузить recovery **из раздела** кнопками **Vol Up + Power** — там TWRP 3.7. Если загрузится — «проблема новых рекавери» решена, они не сломаны.
2. **Восстановить `system` полностью** из бэкапа (дозаписать 4 оставшиеся части) через `fastboot flash system <bk>\system.img` — сейчас он на 1/5.
3. **Привести `cust` в соответствие** — прошить `<bk>\cust.img` (LOS 18.1 vendor), т.к. сейчас там PixelOS.
4. **boot уже записан** до отката — перезаписывать не обязательно, но можно для чистоты.
5. **`recovery` уже TWRP 3.7** — можно оставить.
6. ** aboot НЕ трогать ни в коем случае.**
7. После восстановления — загрузиться в LOS 18.1, авторизовать ADB, проверить root/Magisk (модули zram_swap, swapfile_ext, recents_card_smaller были на старой системе — после чистого восстановления data их не будет, это нормально; `/data` и так был отформатирован).

---

## 7. Полезные文件路径

- Скрипты/анализы агентов: `C:\Users\test drive\Tools\markw\2215\` (`repack_recovery.py`, `swap_cmdline.py`, `parse_bootimg.py`, `diag_twrp.sh`, `diag2_twrp.sh`, `verify_*.ps1`, `flash_pixelos14.ps1`, `install_gapps.ps1` и др.)
- Собранные SAR-образы: `C:\Users\test drive\Tools\markw\2215\pixelos_extract\`, `derpfest_extract\`, `crdroid13_extract\`
- Device tree: `F:\repos\android_device_xiaomi_markw-4.9`
- Device wiki/гайд: `O:\markw\README.md`, `O:\markw\GUIDE.md`, `docs/`, `wiki/`, `wiki-en/`
- Ромы в `O:\markw`: PixelOS 14, DerpFest 14, crDroid 13, crDroid 11 MICROG, LOS 18.1, MindTheGapps 11, OrangeFox R12, TWRP 3.7.0/3.7.1
