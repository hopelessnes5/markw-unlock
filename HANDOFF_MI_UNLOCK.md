# Официальный Mi Unlock: state-модель и безопасный переход (для передаваемого агента)

> Исследование субагента, 26.11.2026. Только чтение, устройство не трогалось.

## 1. Ключевой вывод
**Aboot byte-swaps/patches — НЕ путь.** Патч/подмена загрузчика меняет *применение/отчёт* проверок, но не создаёт официальную запись о разлоку. Разлок — это комбинация:
- (a) серверная авторизация Xiaomi (Mi-аккаунт);
- (b) привязка устройства в MIUI (Developer Options → Mi Unlock Status);
- (c) device-side persistent state, который читает / enforcing стоковый boot chain.

Идентичные байты стокового aboot **не доказывают** unlock-state — состояние лежит вне образа. Патченный aboot может врать (`fastboot getvar unlocked/lock/verified` пустые — observation).

## 2. Где живёт unlock-state (confidence)
| Компонент | Роль | Confidence |
|---|---|---|
| `devinfo` (magic `ANDROID-BOOT!`) | основной persistent lock/unlock флаг на Qualcomm LK | Medium-High (для LK), Medium (точные offset'ы markw не доказаны) |
| aboot (LK) | *читает* состояние, применяет проверки, выставляет `verifiedbootstate` | High — не является авторитетным хранилищем |
| TZ / RPMB / secure fuse | ARB, key hashes, secure state | Medium (platform-specific) |
| persist / userdata / аккаунт |绑定/токены в MIUI, НЕ bootloader lock bit | Medium |
| Xiaomi server | авторизация, ожидание, лимиты | High |

Локальный `devinfo.orig`: 1 MB, magic `ANDROID-BOOT!\0`, ненулевые слова `0x1c=1`, `0xe0=1`, 32-байтный блоб `0x1e4..0x203`. **Не является готовым рецептом патча** — структура не доказана.

## 3. Переход из текущего состояния
- Запускать Mi Unlock с текущим чужим aboot (SHA256 804e...) — **NO-GO**: getvar нестандартные, инструмент ожидает нормальный state.
- Для официального разлока **нужна прошивка MIUI** — привязка делается только в MIUI, не в LOS.
- Восстановление стока aboot — самый рискованный шаг (EDL нет). `aboot.orig` (1MB, BDA3...) и MIUI 9.5.3.0 `emmc_appsboot.mbn` (599KB, 6AEA...) — **разные образы** (partition dump vs файл или другая версия). Не шить вслепую.
- Read-only определение текущего state: `getvar` — не доверять (патченный aboot); `devinfo` — bytes есть, семантика не доказана; `fastboot boot` тест — показывает только обход enforcement, не официальный state; Mi Unlock Status UI — требует MIUI.
- 📌 **read-only наблюдение (26.11):** `fastboot oem device-info` на текущем патченном aboot даёт `Device tampered: false`, **`Device unlocked: true`**, `Device critical unlocked: false`. При этом `getvar unlocked/lock/verified` пустые. Это **сообщение патченного загрузчика**, а не доказательство официального Mi Unlock (именно «лживый» отчёт, описанный выше). Полный лог: [docs/FASTBOOT_STATE_READONLY.txt](docs/FASTBOOT_STATE_READONLY.txt).
- Текущий снимок разделов: [docs/CURRENT_PARTITION_INVENTORY.txt](docs/CURRENT_PARTITION_INVENTORY.txt).

## 4. Поэтапный план (GO/NO-GO, без EDL)
Каждый этап обязан заканчиваться подтверждённым fastboot.

| Stage | Действие | GO | NO-GO / rollback |
|---|---|---|---|
| 0 | Read-only инвентарь, проверить хэши бэкапов | все бэкапы целы | нет бэкапа / нет容忍 wipe → стоп |
| 1 | Стабильный fastboot, собрать getvar (не доверять) | fastboot стабилен | шаткий USB → стоп |
| 2 | Выбрать доверенный сток aboot (paper decision) | provenance точно известна |的任何 сомнение → не шить |
| 3 | Прошить сток aboot (+ abootbak), только его | после прошивки fastboot работает, getvar адекватный | потеря fastboot = серьёзный инцидент; если fastboot есть → вернуть aboot.orig |
| 4 | Собрать целостный сток MIUI 9.5.3.0 (не `flash_all_lock`) | MIUI грузится, fastboot есть, аккаунт добавляется | bootloop / потеря fastboot → стоп |
| 5 | Привязка аккаунта, ожидание, официальный Mi Unlock tool | tool завершил разлок, wipe/reboot | ошибки «binding time too short» и т.п. → не форсировать |
| 6 | Верификация (getvar, boot test), затем нужный ROM | state консистентен | несовместимость → не пере_lock |

## 5. ЧЕГО НЕ ДЕЛАТЬ
- Не шить/не держать чужой aboot (miflshaboot, 804e...).

### Про эксплойты (важная оговорка)
Ключ втом, что **отказываться от хаков не надо**: CVE-2019-2215 (`bhsu98`, бинарь и сорцы в `C:\Users\test drive\Tools\markw\2215\`: `bhsu98`, `bhsu98.c`, `cve-2215-root.sh`, `do_unlock.sh`, `try_unlock.ps1`) даёт временный `su` на уязвимом стоке и может потребоваться для записи критичных разделов (`aboot`/`devinfo`) через `dd`, если fastboot-путь недоступен или state-флаг можно выставить только из системы. Это **позволено и может быть единственным путём**. Грань:
- ✅ **Можно:** expлойт для temps root; `dd` родного/доверенного образа в `aboot`/`abootbak` под контролем бэкапов; чтение/запись `devinfo` только с доказанной семантикой поля;
- ❌ **Нельзя:** подмена загрузчика чужим билдом (miflshaboot), hex-патчи по Verdict 2, угадывание байтов devinfo, `fastboot oem lock`.
- Не применять hex-патчи aboot из предыдущего отчёта (Verdict 2 — DO NOT APPLY).
- `fastboot oem lock`, `fastboot flashing lock`, `flash_all_lock.bat` — никогда.
- Не шить devinfo с угаданными байтами (`0x1c`/`0xe0` — не рецепт).
- Не верить `getvar unlocked` от патченного aboot.
- Не смешивать образы разных сборок без проверки.
- Не делать factory reset / смену аккаунта в период ожидания привязки.

## 6. Источники
AOSP Locking/Unlocking docs; Qualcomm LK devinfo examples; LineageOS wiki (Mi account binding requirement); XDA markw guide (community, частично); локальные образы. 4PDA/текущая внутренняя политика Xiaomi недоступны — не выдумывать.
