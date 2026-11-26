# Разблокировка markw: что сломано и как чинить (исследование)

> Передача другому агенту. Результат research субагента (Iceman), 26.11.2026. Ничего на устройство не писалось.

## 1. Что было сделано неправильно при исходном взломе
- Временный root: CVE-2019-2215 (`bhsu98`), `su` на стоке Android 6.
- Вместо минимального патча **стокового** `aboot.orig` в `aboot`/`abootbak` записан готовый `emmc_appsboot.mbn` из пакета `patchbl/miflshaboot`.
- Пакет вязан из `land Fastboot Tool Ver 5.0`, `misc.txt` = `device=land`, `build_number=V7.5.1.0.MALCNDE` — то есть **от другого устройства** (Redmi 3S / land). Сам бинарник содержит `product=markw`/`MSM8953`, но это чужой LK-билд.
- Скрипты: `do_unlock.sh` (dd в aboot/abootbak, без devinfo), `try_unlock.ps1` (запуск через эксплойт). `devinfo` не трогался.
- Сравнение с родным стоковым `aboot.orig` (SHA256 `BDA339F5…`):
  - **489 478 отличающихся байт** в 37 117 диапазонах;
  - разные ELF-сегменты (PH[1] vaddr `0x8f679000` → `0x8f67b000`, и т.д.);
  - разные таблицы панелей, код, сертификаты.
- Текущий патченный aboot на устройстве: SHA256 `804E331A…`.

## 2. Почему это ломает современные образы
- Оба билда содержат строки `fastboot boot command is not available.` и `size is greater than boot image buffer can hold` (у стока `0x6e34a`, у патченного `0x6fc0a`).
- Наблюдаемая граница: TWRP 3.4 (34.44 MiB) грузится, TWRP 3.7.1 (37.29 MiB) и OrangeFox (39.85 MiB) — нет. Гипотеза (не доказана дизассемблером): у чужого LK меньше буфер boot image (~0x2400000 = 37.7 MB).
- TWRP 3.7 при загрузке из раздела показывает логотип на ~1 с и ребутится — это краш внутри TWRP из‑за несовместимого vendor/крипто (тогда был Android 14 cust), но корень — чужой загрузчик.
- SAR-ромы (PixelOS 14, DerpFest 14, crDroid 13) не грузятся на legacy markw с этим билдом.

## 3. Правильные методы разблокировки (ранжирование агента)

| Вариант | Суть | Оценка |
|---|---|---|
| **B — минимальный патч стокового `aboot.orig`** | Взять родной загрузчик устройства и изменить только lock/verify-гейты, сохранив панели/буферы/код. Требует дизассемблии под конкретный хэш | **Лучший инженерный путь**. Точные offset'ы пока не найдены — идёт REA-анализ |
| **D — официальный Mi Unlock** | Привязка Mi-аккаунта, ожидание 168 ч, официальный инструмент. Даёт состояние как у обычных юзеров (TWRP 3.7/OrangeFox/Android 17) | Самый чистый end-state, но операционно сложно: сейчас LOS + patched aboot |
| C — оставить как есть | Только TWRP 3.4 | Не решает проблему |
| A — вернуть сток `aboot.orig` | Без proof, что разлок уже выставлен, можно потерять fastboot → hard-brick (EDL нет) | **Опасно** |

### Блокировки и гейты в стоковом aboot (для минимального патча)
Строки/код, за которые нужно патчить (offset'ы в файле `aboot.orig`):
- `fastboot boot command is not available.` @ `0x6e37c`
- `size is greater than boot image buffer can hold` @ `0x6e34a`
- `device is locked. Cannot erase` @ `0x6e4dc`
- `Your device has been unlocked and can't be trusted...` @ `0x6dda0`
- `fastboot oem unlock-go` @ `0x6e290`
- `flashing unlock` / `flashing lock` @ `0x6efec`
- `androidboot.verifiedbootstate=` @ `0x6d7e1`
- `androidboot.veritymode=` @ `0x6d881`
- `get_unlock_ability: %d` @ `0x6eb15`

ELF32 ARM, entry `0x8f600000`, load segment file off `0x8000`, vaddr `0x8f600000`, filesz `0x8a68c`, memsz `0x9efc8`.

## 4. Дизассемблия стокового aboot (результат)

База: `aboot.orig`, SHA256 `bda339f5…c3b3`, 1 048 576 B. ELF32 ARM LE, entry `0x8f600000`, PT_LOAD PH[3]: file off `0x8000`, vaddr `0x8f600000`, filesz `0x8a68c`, memsz `0x9efc8`. VA = file_offset − 0x8000 + 0x8f600000. Инструменты: Python + Capstone (ARM). REA не смог deep-анализ ARM ELF на этом хосте. Патченный `804e331a…` НЕ использовался.

### Доказательная база
| Свидетельство | File offset | VA | Статус |
|---|---:|---:|---|
| Строка `fastboot boot command is not available.\n` | 0x6e37c | 0x8f66637c | PROVEN (MOVW/MOVT загружают 0x8f66637c при 0x8f62ca1c) |
| Print+exit для boot-not-available | 0x34a1c–0x34a28 | 0x8f62ca1c–0x8f62ca28 | PROVEN |
| Boot gate branch | 0x34728 | 0x8f62c728 | PROVEN (`cmp r3,#0; bne 0x8f62ca1c` после `ldr [0x8f6993cc]`) |
| `booimage: size is greater than boot image buffer can hold` | 0x6e340 | 0x8f666340 | PROVEN (xref при 0x8f62c9e8) |
| `device is locked. Cannot erase` | 0x6e4dc | 0x8f6664dc | PROVEN (xref при 0x8f62cef4 в erase-хендлере) |
| Хелпер `fun_8f626d4c` всегда возвращает 1 | 0x2ed4c | 0x8f626d4c | PROVEN (`mov r0,#1`) |
| `fun_8f626988`, `fun_8f6269c0` возвращают 1 | 0x2e988 / 0x2e9c0 | 0x8f626988 / 0x8f6269c0 | PROVEN |
| Таблица fastboot-команд (`boot`→0x8f62c5bc, `flashing unlock`→0x8f62bedc) | 0x6d540+ | 0x8f665540+ | PROVEN |
| P1 находится в dispatch-пути fastboot boot | — | — | INFERRED (не трассировано от диспетчера) |
| verifiedbootstate/veritymode выбор | — | — | INFERRED (строки есть, call chain не разобрана) |
| Буфер 64MB одним immediate | — | — | NOT PROVEN (константа 0x02400000 есть в данных, но не как compare-immediate) |

### Таблица кандидатов патча
| # | offset | VA | Инструкция ДО | Инструкция ПОСЛЕ | Old bytes | New bytes | Функция / роль | Доказанная цепочка (PROVEN / INFERRED) | Confidence + причина |
|---:|---:|---:|---|---|---|---|---|---|---|
| P1 | 0x34728 | 0x8f62c728 | `bne 0x8f62ca1c` | `mov r0, r0` (NOP) | `bb 00 00 1a` | `00 00 a0 e1` | `fastboot_boot_gate_check`: блокирует `fastboot boot`, если флаг по `0x8f6993cc` ненулевой | PROVEN: `0x8f62c714 movw r0,#0x93cc; movt r0,#0x8f69` → `bl 0x8f631fc4` → `ldr r3,[r7]` → `cmp r3,#0` → `bne 0x8f62ca1c`; PROVEN: 0x8f62ca1c грузит строку "fastboot boot command is not available." → `bl 0x8f6390bc` → `b 0x8f62c954`. INFERRED: достижимость из dispatch-таблицы (`boot`→0x8f62c5bc, рядом) | MEDIUM: прям xref строки и одиночный branch доказаны; полный путь от диспетчера и др. проверки (подпись, адреса, lock) не доказаны |
| P2 | 0x349a4 | 0x8f62c9a4 | `bne 0x8f62c700` | `b 0x8f62c700` | `55 ff ff 1a` | `55 ff ff ea` | `fastboot_download_unlock_flag_gate`: при `*0x8f67d620 != 0` пускает в 0x8f62c700 | PROVEN: `movw r3,#0xd610; movt r3,#0x8f67; ldr r3,[r3,#0x10]; cmp r3,#0; bne 0x8f62c700`. INFERRED: семантика флага и-eqivalence officially unlocked не доказана | MEDIUM: branch/flag прочитаны, смысловое соответствие офф. разлоку не доказано |
| P3 | 0x2ed60 | 0x8f626d60 | `mov r0,#1` | `mov r0,#0` | `01 00 a0 e3` | `00 00 a0 e3` | `lock_gate_helper_ret1_d4c`: canary-хелпер, возвращает 1; используется erase/flash lock-решением | PROVEN: тело fcn 0x8f626d4c возвращает 1; PROVEN: caller 0x8f62ceac в erase-хендлере (`bl; cmp r0,#0; beq…`, дальше `*0x8f67d620`, печать "device is locked. Cannot erase"); PROVEN: др. caller'ы 0x8f629bd0, 0x8f62c5ec, 0x8f62d1b8, 0x8f62dbd0 | MEDIUM: эффект на erase доказан; семантика остальных caller'ов не проверена |
| P4 | 0x2e99c | 0x8f62699c | `mov r0,#1` | `mov r0,#0` | `01 00 a0 e3` | `00 00 a0 e3` | `lock_gate_helper_ret1_988`: хелпер, возвращает 1; широкий набор caller'ов | PROVEN: fcn 0x8f626988 возвращает 1; PROVEN: caller'ы 0x8f62c61c (boot/download), 0x8f62cecc (erase) + 15 др. INFERRED: семантика каждого caller'а не аудирована | LOW: blast radius велик, последствия не доказаны |
| P5 | 0x2e9d4 | 0x8f6269d4 | `mov r0,#1` | `mov r0,#0` | `01 00 a0 e3` | `00 00 a0 e3` | `lock_gate_helper_ret1_9c0`: хелпер, возвращает 1; boot/download и др. | PROVEN: fcn 0x8f6269c0 возвращает 1; PROVEN: caller'ы 0x8f62c6a0, 0x8f62c6f4 + 6 др. INFERRED: семантика не аудирована | LOW/MEDIUM: код доказан, безопасность не доказана |
| P6 | **НЕ НАЙДЕН** | — | **НЕТ БЕЗОПАСНОГО ПАТЧА** | — | N/A | N/A | `boot_image_buffer_size_check`: отклонение образа > буфера | PROVEN: строка по 0x6e340/0x8f666340, xref 0x8f62c9e8; PROVEN: проверки против RAM-глобалов `[0x8f69b480]`, 0x8f5fffff/0x8f9fffff. NOT PROVEN: единого safe-immediate (0x02400000) в исполняемом коде нет | LOW: доказательств для минимального патча нет; изменение size-check без перестройки карты памяти = brick |

**Итого:** 5 конкретных patch sites (P1–P5), **20 байт** суммарно. P6 — 0 байт, исключён. Это **не** рекомендация к применению: P4/P5 низкой уверенности, P6 неразрешён.

### VERDICT (дословно)
**"Verdict 2: gates found, but required diff is not minimal or the boot-image buffer needs rebuilding — DO NOT APPLY."**

### Влияние на `aboot` и `abootbak`
Если патч когда-либо применялся бы — **оба раздела должны записываться консистентно**; запись только одного даст нестабильный fallback. EDL недоступен → риск hard-brick крайне высок. Минимальные проверки перед записью (только файл): SHA256 = `bda339f5…c3b3`, размер 1 048 576, только целевые offset'ы в diff, сохранение ELF/PHDR/load-сегментов, дизассембли пропатченных VA, внешняя проверка подписи boot-chain, хранение нетронутого оригинала. Этот отчёт **не** даёт разрешения на прошивку.

Источники: XDA/4PDA/GitHub code search в среде недоступны (403/401), готовые проверенные offset'ы для markw не найдены — выдумывать нельзя.

## 5. Файлы
- Сток: `C:\Users\test drive\Tools\markw\2215\aboot.orig`, `abootbak.orig`, `devinfo.orig` (+ копии в `O:\markw\backups\original_stock\`)
- Патченный (НЕ использовать): `C:\Users\test drive\Tools\markw\2215\patchbl\miflshaboot\images\emmc_appsboot.mbn`
- Стоковый aboot из MIUI 9.5.3.0 (другой билд, 599692 B): `O:\markw\stock_firmware\V9.5.3.0.MBEMIFA\...\images\emmc_appsboot.mbn`
- Скрипты исходного взлома: `do_unlock.sh`, `try_unlock.ps1` в `C:\Users\test drive\Tools\markw\2215\`
