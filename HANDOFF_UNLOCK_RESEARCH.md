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

## 4. Что дальше
1. Дизассемблировать `aboot.orig` (REA), найти xrefs к строкам, получить таблицу минимальных правок (offset / old bytes / new bytes / confidence).
2. Сверить, что правки ≤10 байт и не задевают панели/буферы.
3. Только после byte-level аудита — решить вопрос прошивки. **EDL недоступен → любая ошибочная прошивка aboot = hard-brick.**

Источники: XDA/4PDA/GitHub code search в среде недоступны (403/401), готовые проверенные offset'ы для markw не найдены — выдумывать нельзя.

## 5. Файлы
- Сток: `C:\Users\test drive\Tools\markw\2215\aboot.orig`, `abootbak.orig`, `devinfo.orig` (+ копии в `O:\markw\backups\original_stock\`)
- Патченный (НЕ использовать): `C:\Users\test drive\Tools\markw\2215\patchbl\miflshaboot\images\emmc_appsboot.mbn`
- Стоковый aboot из MIUI 9.5.3.0 (другой билд, 599692 B): `O:\markw\stock_firmware\V9.5.3.0.MBEMIFA\...\images\emmc_appsboot.mbn`
- Скрипты исходного взлома: `do_unlock.sh`, `try_unlock.ps1` в `C:\Users\test drive\Tools\markw\2215\`
