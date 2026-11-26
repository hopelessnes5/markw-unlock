# HANDOFF — текущие проблемы и полная история (для передачи другому агенту)

> **Предупреждение.** Описанный в документе метод разблокировки (`miflshaboot`) является нестабильным и небезопасным: он представляет собой замену загрузчика посторонней сборкой, а не официальную разблокировку. См. [HANDOFF_UNLOCK_RESEARCH.md](HANDOFF_UNLOCK_RESEARCH.md).

> Документ подготовлен 21.11.2026. Назначение: передать агенту точное состояние устройства, перечень выполненных действий и результаты анализов.
> **Ограничение.** Любые действия с разделом `aboot` требуют полной оценки рисков: режим EDL недоступен.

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

## 2. Хронология изменений в текущей сессии

1. Установлен **MindTheGapps-11.0.0-arm64** (для Google Messages).
2. Предпринята попытка перехода на **PixelOS 14** (`PixelOS_markw-14.0-20240117-0629.zip`).
3. Перед прошивкой созданы полные резервные копии критичных разделов (см. раздел 4); копии не повреждены.
4. **Отклонение №1.** Перед прошивкой раздел `system` и `cache` были перезаписаны нулями через `dd if=/dev/zero` вместо форматирования через TWRP. Это создало нестандартное исходное состояние для `block_image_update`.
5. Выполнена установка PixelOS через `twrp install` (TWRP 3.4); скрипт завершился с `script succeeded`, однако загрузка останавливалась на анимации Google.
6. Выполнена запись `fastboot flash boot pixelos14_boot.img` — результат безуспешен.
7. Собраны raw-образы `system_raw.img` и `cust_raw.img` из brotli-пейлоуда (sdat2img) и записаны через fastboot — загрузка по-прежнему останавливалась.
8. Предприняты попытки загрузки OrangeFox и TWRP 3.7.1 через `fastboot boot`; образы не загружались (переход в bootloop/fastboot). Рабочим остаётся только `fastboot boot twrp-3.4.0-1-markw.img`.
9. **Отклонение №2.** Откат к LOS 18.1 был прерван по просьбе пользователя. Завершена запись раздела `boot` (OKAY); запись раздела `system` остановлена после первой части из пяти (`Sending sparse 'system' 1/5 (517260 KB) OKAY`). Разделы `cust` и `recovery` в этом откате не изменялись (`cust` — PixelOS, `recovery` — TWRP 3.7). Позднее запись `system` и `cust` была выполнена повторно в полном объёме.

---

## 3. Текущее состояние устройства (на момент передачи)

Актуальный read-only снимок: [docs/CURRENT_PARTITION_INVENTORY.txt](docs/CURRENT_PARTITION_INVENTORY.txt); состояние fastboot: [docs/FASTBOOT_STATE_READONLY.txt](docs/FASTBOOT_STATE_READONLY.txt).

| Раздел | Текущее содержимое | Примечание |
|---|---|---|
| `aboot` / `abootbak` | Посторонняя сборка `emmc_appsboot.mbn` (MD5 `86DBC885…`, SHA256 `804E331A…`) | Не изменялся; сообщает `Device unlocked: true` |
| `boot` | LOS 18.1 boot.img (MD5 `E9DD896D…`) | Записан повторно в полном объёме |
| `system` | LOS 18.1 system (MD5 `137D346D…`) | Записан повторно в полном объёме (5 из 5 частей) |
| `cust` (vendor) | LOS 18.1 vendor (MD5 `6309172F…`) | Записан повторно в полном объёме |
| `recovery` | TWRP 3.7.0 (MD5 `F375BDE6…`) | При загрузке из раздела завершается перезагрузка |
| `userdata` | ext4, FBE (MD5 `AE5C52BE…`) | TWRP 3.4 не монтирует |
| `devinfo` | MD5 `51CE9F1D…` | Не изменялся |
| `modem` | MD5 `A1BF64DD…` | Не изменялся |
| Режим устройства | fastboot (`45cedca17d63`) |Основной путь восстановления |

---

## 4. Резервные копии (проверены по MD5)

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

### Исходные (до изменения) резервные копии в репозитории
Каталог `O:\markw\backups\original_stock\` (скопированы из `C:\Users\test drive\Tools\markw\2215\` и `...\bak\bak\`):

| Файл | MD5 | Примечание |
|---|---|---|
| `aboot.orig` | `CAEE9B5E20D9079707909D9C08A86792` | **сток до патча** (SHA256 `BDA339F5...`) |
| `abootbak.orig` | `CAEE9B5E20D9079707909D9C08A86792` | идентичен aboot.orig |
| `devinfo.orig` | `51CE9F1D4755F033FFFC9E702F4EE612` | devinfo не патчился |
| `devinfo.img` | `51CE9F1D4755F033FFFC9E702F4EE612` | копия из bak\bak |
| `fsg.img` | `30C5B6ED7CFA9872374EDEF60419B752` | |
| `splash.img` | `7A7721F2102C39045BEF1DC3FDE08A0F` | |

**Внимание — два разных набора резервных копий EFS/модема:**
| Раздел | `bak\bak` (до изменения) MD5 | `O:\...\pixelos14_migration` MD5 |
|---|---|---|
| `modemst1.img` | `B4C95A1052A69727189AC0874C38020A` | `CF21DE38436DE5B8581091C95DA8E74B` |
| `modemst2.img` | `3A31C1699C737D500DDD4422BEE4B1B1` | `A99DFDAF6661D7F8769DF6D3094B78CB` |
| `persist.img` | `3E51916D91770D183853E442AE8820ED` | `5BAB98F55C16AEF1AB561D949AE5BEB0` |

Образы `devinfo`, `fsg`, `splash` совпадают в обоих наборах; `modemst1/2` и `persist` различаются. Сохранены оба набора: `original_stock\` и `pixelos14_migration\`. Заменять один другим без обоснования не допускается.

Вне репозитория хранится посторонняя сборка загрузчика для сравнения:
- `C:\Users\test drive\Tools\markw\2215\patchbl\miflshaboot\images\emmc_appsboot.mbn` — SHA256 `804E331A…` (текущая прошивка устройства)

---

## 5. Результаты анализов

### 5.1 Загрузчик aboot
- Посторонняя сборка не является минимальным изменением стокового загрузчика, а представляет собой другую сборку LK: отличия составляют около 489 000 байт в 37 117 диапазонах, включая заголовок, сертификаты, код и таблицы панелей.
- В данном устройстве установлена именно посторонняя сборка (`aboot.img` совпадает с `emmc_appsboot.mbn`).
- Восстановление `aboot.orig` сопряжено с риском возврата проверок блокировки и потери fastboot. При отсутствии EDL это приведёт к потере работоспособности устройства.
- Обе версии содержат строку `fastboot boot command is not available.` рядом с сообщением о превышении буфера образа загрузки.
- Вывод: загрузку новых образов recovery через `fastboot boot` следует рассматривать как отдельный путь (RAM-boot), который данный загрузчик может отклонять для образов большего размера или иной упаковки. Загрузка recovery из раздела (кнопки Vol Up + Power) является иным путём; ранее он обеспечивал загрузку TWRP 3.7.

### 5.2 Причины остановки загрузки SAR-прошивок
- PixelOS 14, DerpFest 14 и crDroid 13 используют компоновку system-as-root: в образе `system` отсутствует `build.prop` в корне; файл находится по пути `/system/build.prop`, а `init` является символической ссылкой на `/system/bin/init`.
- Device tree `F:\repos\android_device_xiaomi_markw-4.9` (ядро 4.9) задаёт legacy-разметку: `fstab.qcom` монтирует `/dev/block/by-name/system` в `/system`, `cust` в `/vendor`; параметр `BOARD_SYSTEM_ROOT_IMAGE` отсутствует.
- Сочетание постороннего загрузчика и legacy-цепочки загрузки не обеспечивает загрузку SAR-образов; процесс останавливается на анимации Google.
- crDroid 11 MICROG также не подходит: образ legacy, однако предполагает разделы `product` и `system_ext`, которых нет на markw; `block_image_update` завершится ошибкой.

### 5.3 Образы recovery (установленное различие)
| Образ | page_size | kernel_size | ramdisk_size | cmdline |
|---|---:|---:|---:|---|
| TWRP 3.4 (работает) | 4096 | 10764383 | 25342033 | `ttyHSL0 ... earlycon=msm_hsl_uart,0x78af000 ... permissive` |
| TWRP 3.7.0/3.7.1, OrangeFox | 2048 | 12173201 | 24–29 МБ | `ttyMSM0 ... earlycon=msm_serial_dm,0x78B0000 ...` |
| Перепаковка 3.7.1 с page 4096 и cmdline от 3.4 | — | — | — | результата не дала |

Размеры: TWRP 3.4 — 34,4 МБ (загружается); 3.7.0 — 34,8 МБ; 3.7.1 — 37,3 МБ; OrangeFox — 39,8 МБ (не загружаются). Предполагаемое ограничение буфера в посторонней сборке загрузчика не подтверждено дизассемблером.

---

## 6. Направления дальнейшей работы

1. Разделы `boot`, `system`, `cust` уже восстановлены в полном объёме из резервных копий; повторная запись не требуется.
2. Загрузка LineageOS 18.1 останавливается на анимации. Причина не установлена; requires диагностика после восстановления доступа к ADB.
3. Загрузчик `aboot`/`abootbak` изменять не допускается без доказанного плана (см. [HANDOFF_UNLOCK_RESEARCH.md](HANDOFF_UNLOCK_RESEARCH.md) и [HANDOFF_MI_UNLOCK.md](HANDOFF_MI_UNLOCK.md)).
4. после восстановления доступа к ADB проверить версию прошивки, состояние root и Magisk. Модули `zram_swap`, `swapfile_ext`, `recents_card_smaller` после чистого восстановления `/data` отсутствуют — это ожидаемо.

---

## 7. Полезные пути

- Скрипты/анализы агентов: `C:\Users\test drive\Tools\markw\2215\` (`repack_recovery.py`, `swap_cmdline.py`, `parse_bootimg.py`, `diag_twrp.sh`, `diag2_twrp.sh`, `verify_*.ps1`, `flash_pixelos14.ps1`, `install_gapps.ps1` и др.)
- Собранные SAR-образы: `C:\Users\test drive\Tools\markw\2215\pixelos_extract\`, `derpfest_extract\`, `crdroid13_extract\`
- Device tree: `F:\repos\android_device_xiaomi_markw-4.9`
- Device wiki/гайд: `O:\markw\README.md`, `O:\markw\GUIDE.md`, `docs/`, `wiki/`, `wiki-en/`
- Ромы в `O:\markw`: PixelOS 14, DerpFest 14, crDroid 13, crDroid 11 MICROG, LOS 18.1, MindTheGapps 11, OrangeFox R12, TWRP 3.7.0/3.7.1
