# Redmi 4 Prime (markw): разблокировка, LineageOS 18.1, Magisk, TWRP

> **Предупреждение (прочитать в первую очередь).** Метод разблокировки посредством записи `emmc_appsboot.mbn` из пакета `miflshaboot` (через CVE-2019-2215), описанный в этом репозитории, является нестабильным и небезопасным. Он не является минимальным изменением, а представляет собой замену загрузчика посторонней сборкой LK (пакет с идентификатором устройства `land`; отличия от стокового `aboot.orig` составляют около 489 000 байт). Следствия: TWRP 3.7/OrangeFox не загружаются, пользовательские прошивки Android 13/14 останавливаются при загрузке, возможна потеря работоспособности устройства (режим EDL недоступен). Метод не рекомендуется к использованию. Корректные пути — официальный Mi Unlock или минимальное изменение стокового `aboot.orig` после подтверждённой дизассемблии. Подробности: [HANDOFF_CURRENT_PROBLEMS.md](HANDOFF_CURRENT_PROBLEMS.md), [HANDOFF_INSTALL_PLANS.md](HANDOFF_INSTALL_PLANS.md), [HANDOFF_UNLOCK_RESEARCH.md](HANDOFF_UNLOCK_RESEARCH.md).

**English version:** [README.en.md](README.en.md) · [GUIDE.en.md](GUIDE.en.md) · [docs/en/](docs/en/) · [wiki-en/](wiki-en/) · [prompts/AGENT_PROMPT.en.md](prompts/AGENT_PROMPT.en.md)

Репозиторий фиксирует **реально пройденный** путь установки LineageOS 18.1 + Magisk + TWRP 3.7 на Xiaomi Redmi 4 Prime (`markw`) без официального Mi Unlock, без разборки/тестпоинта и без патча `devinfo` (без бэкапов критичных разделов такой патч опасен).

> **Ответственность.** Все операции с загрузчиком и разделами выполняются на риск пользователя. Запись неверного образа в `aboot`, блокировка загрузчика в несовместимом состоянии или потеря разделов EFS/модема могут привести к потере работоспособности устройства. Перед изменениями создавайте резервные копии и проверяйте контрольные суммы.

## Что в итоге работает

- LineageOS 18.1 Revived (`18.1-20260901-UNOFFICIAL-markw`, Android 11, ядро `4.9.337-Prototype-v7-Re-based`, SELinux Enforcing)
- Root: Magisk 26.1 (`su` работает, приложение Magisk установлено)
- Recovery: TWRP 3.7.0_12-1 (SonicBSV) в разделе `recovery`
- IMEI/baseband/SIM, Wi-Fi, камеры, звук — в рабочем состоянии

Подробности проверки — в [docs/verification.md](docs/verification.md).

## Рабочий маршрут (кратко)

1. **Временный root на стоке (Android 6)** через CVE-2019-2215 (эксплойт `bhsu98`) — получить `su` и доступ к записи разделов.
2. **Бэкапы** `aboot`, `abootbak`, `devinfo`, `persist`, `modemst1/2`, `fsg`, `splash` на ПК.
3. **Запись патченного `emmc_appsboot.mbn`** в `aboot` и `abootbak` (разблокировка fastboot/boot-проверок по пути CVE-2019-2215/markw).
4. **TWRP в `recovery`** (не в `boot`): сначала совместимый с brotli/установкой (3.4.0-1), затем обновление до 3.7.0.
5. **Форматирование data**: `mke2fs` по `/dev/block/bootdevice/by-name/userdata` (`twrp wipe data` шифрование не снимает).
6. **Установка LineageOS 18.1** через `twrp install`.
7. **Magisk 26.1 через `adb sideload`** (обычный `twrp install` на APK падал с `Digest verification failed`).
8. Первый запуск, установка APK Magisk, подтверждение запроса su.

Полная пошаговая инструкция с командами — [GUIDE.md](GUIDE.md).  
Промпт для агента-исполнителя — [prompts/AGENT_PROMPT.md](prompts/AGENT_PROMPT.md).

## Что не работает / ограничения

- Официальный Mi Unlock, разборка/тестпоинт — **не использовались** (осознанный отказ).
- Патч `devinfo` без бэкапов — **не делался**.
- `fastboot oem edl` на заблокированном состоянии: `device locked, oem edl is not allowed`.
- DIAG 900E в нашем случае — crash dump, `qc_diag` не отвечает; софт-перехода в 9008 не получено (QPST/QXDM boot не пишут).
- Dirty COW — не сработал (ядро патчено).
- TWRP 3.0.2-2 не распаковывает brotli (`E1001`).
- `twrp format data` как команда отсутствует; `twrp set tw_zipverify 0` не отключает digest-проверку ZIP — нужен sideload.
- TWRP, прошитый в `boot`, приводил к crash → DIAG 900E; рабочий вариант — TWRP в `recovery`.

Сводка — [docs/what-works.md](docs/what-works.md), [docs/what-doesnt.md](docs/what-doesnt.md), [docs/troubleshooting.md](docs/troubleshooting.md).

## Передача состояния другому агенту

- **[HANDOFF_CURRENT_PROBLEMS.md](HANDOFF_CURRENT_PROBLEMS.md)** — текущее сломанное состояние устройства, хронология поломки, результаты анализов aboot/SAR, бэкапы и рекомендации
- **[HANDOFF_INSTALL_PLANS.md](HANDOFF_INSTALL_PLANS.md)** — диагноз ребута TWRP 3.7, два блокера crDroid 11 (product/system_ext), чек-лист извлечения стоковой MIUI
- **[HANDOFF_MI_UNLOCK.md](HANDOFF_MI_UNLOCK.md)** — официальный Mi Unlock как целостный процесс, state-хранилище (devinfo/сервер), staged-план без подмены aboot
- **[docs/CURRENT_PARTITION_INVENTORY.txt](docs/CURRENT_PARTITION_INVENTORY.txt)** — read-only снимок текущих разделов (MD5), unit checkpoint
- **[docs/FIRST_FLASH_ACTIONS.md](docs/FIRST_FLASH_ACTIONS.md)** — точные команды самой первой разблокировки и прошивки (рабочая последовательность до поломки)

## Файлы и ссылки

- Контрольные суммы: [files/CHECKSUMS.md](files/CHECKSUMS.md)
- Скрипты (исправленные): [scripts/](scripts/)
- Собственные исследования: [research/](research/)
- Вики-страницы (для копирования в GitHub Wiki): [wiki/](wiki/)

Ключевые источники: [bhsu98/cve-2019-2215-markw](https://github.com/Begitdj/cve-2019-2215-markw), [XDA: unlock/TWRP unofficially](https://xdaforums.com/t/xiaomi-redmi-4-prime-pro-unlock-bootloader-twrp-unofficially.3590006/), [XDA: all-in-one guide](https://xdaforums.com/t/guide-all-in-one-redmi-4-prime-markw-unlock-bootloader-flash-twrp-flash-rom.3587493/), [TWRP 3.4.0-1 (markw)](https://github.com/redispade/device_xiaomi_markw_twrp/releases/tag/twrp-3.4.0-1-markw), [TWRP 3.7.0 SonicBSV](https://androidfilehost.com/?fid=16385555061192795609), [Magisk v26.1](https://github.com/topjohnwu/Magisk/releases/tag/v26.1).

## Структура репозитория

```
.
├── README.md
├── GUIDE.md                 # подробный гайд
├── docs/                    # доп. заметки и верификация
├── prompts/AGENT_PROMPT.md  # промпт для агента
├── research/                # исследования (DIAG/EDL, кнопки, ROM)
├── scripts/                 # исправленные скрипты
├── files/CHECKSUMS.md       # хэши и размеры
└── wiki/                    # страницы для GitHub Wiki
``` 
