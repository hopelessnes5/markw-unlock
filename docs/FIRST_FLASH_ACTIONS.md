# Точные действия при ПЕРВОЙ разблокировке и прошивке markw

> 🚨 **НЕ ПОВТОРЯТЬ КАК ЕСТЬ:** шаг с записью `emmc_appsboot.mbn` из `miflshaboot` — это чужая прошивка загрузчика, а не безопасный разлок. Подробности: [HANDOFF_UNLOCK_RESEARCH.md](../HANDOFF_UNLOCK_RESEARCH.md).

> Восстановлено по фактической истории (ноябрь 2026). Это **базовая рабочая последовательность**, которая дала рабочий телефон: LOS 18.1 + Magisk 26.1 + TWRP 3.7. Любые последующие эксперименты (PixelOS/DerpFest/crDroid) привели к bootloop.

---

## 0. Контекст

- Устройство: Redmi 4 Prime (`markw`), сток MIUI 10 (Android 6.0, `V10.2.2.0.MBEMIXM`), загрузчик заблокирован.
- Отказ от официального Mi Unlock, разборки/тестпоинта и патча `devinfo` без бэкапов.
- Результат: LineageOS 18.1 Revived `18.1-20260901-UNOFFICIAL-markw` + Magisk 26.1 + TWRP 3.7.0_12-1 в `recovery`.

---

## 1. Временный root через CVE-2019-2215 (`bhsu98`)

```
Репозиторий эксплойта: https://github.com/Begitdj/cve-2019-2215-markw
```

- Включена отладка по USB на стоке.
- Собран/запущен эксплойт CVE-2019-2215 для markw → получен `su` (временный root на Android 6).
- Dirty COW **не сработал** (ядро пропатчено).
- Подтверждение: `adb shell su -c id` → `uid=0(root)`.

---

## 2. Бэкапы критичных разделов ДО патча

Сняты через root `dd` в `/sdcard/`, затем `adb pull` на ПК:

```sh
adb shell su -c "dd if=/dev/block/bootdevice/by-name/aboot    of=/sdcard/aboot.orig    bs=4096"
adb shell su -c "dd if=/dev/block/bootdevice/by-name/abootbak of=/sdcard/abootbak.orig bs=4096"
adb shell su -c "dd if=/dev/block/bootdevice/by-name/devinfo  of=/sdcard/devinfo.orig  bs=4096"
adb shell su -c "dd if=/dev/block/bootdevice/by-name/persist  of=/sdcard/persist.img   bs=4096"
adb shell su -c "dd if=/dev/block/bootdevice/by-name/modemst1 of=/sdcard/modemst1.img  bs=4096"
adb shell su -c "dd if=/dev/block/bootdevice/by-name/modemst2 of=/sdcard/modemst2.img  bs=4096"
adb shell su -c "dd if=/dev/block/bootdevice/by-name/fsg      of=/sdcard/fsg.img       bs=4096"
adb shell su -c "dd if=/dev/block/bootdevice/by-name/splash   of=/sdcard/splash.img    bs=4096"
adb pull /sdcard/aboot.orig /sdcard/abootbak.orig /sdcard/devinfo.orig /sdcard/persist.img /sdcard/modemst1.img /sdcard/modemst2.img /sdcard/fsg.img /sdcard/splash.img <папка>
```

Локально сохранено:
- `C:\Users\test drive\Tools\markw\2215\aboot.orig`, `abootbak.orig`, `devinfo.orig` (SHA256 `BDA339F5...` для aboot/abootbak)
- `C:\Users\test drive\Tools\markw\bak\bak\` — `devinfo.img`, `fsg.img`, `modemst1.img`, `modemst2.img`, `persist.img`, `splash.img`

---

## 3. Запись патченного aboot (разблокировка)

Из пакета CVE-2019-2215 (`patchbl\miflshaboot\images\emmc_appsboot.mbn`) записан в **оба слота**:

```sh
adb push emmc_appsboot.mbn /sdcard/
adb shell su -c "dd if=/sdcard/emmc_appsboot.mbn of=/dev/block/bootdevice/by-name/aboot    bs=4096"
adb shell su -c "dd if=/sdcard/emmc_appsboot.mbn of=/dev/block/bootdevice/by-name/abootbak bs=4096"
adb shell su -c sync
```

- `devinfo` **НЕ патчился**.
- Патченный `emmc_appsboot.mbn`: SHA256 `804E331A4C9C10ECA2A0A04497DA74A66482B9C7C29348774E6868501E9001D8`.
- Это **другой билд LK**, не минимальный diff (подробности в `HANDOFF_CURRENT_PROBLEMS.md` §5.1).

---

## 4. Установка TWRP 3.4.0-1 в `recovery`

**Важно:** TWRP писался **только в `recovery`**, не в `boot` (прошивка в `boot` давала crash → DIAG 900E).

```sh
adb push twrp-3.4.0-1-markw.img /sdcard/twrp.img
adb shell "dd if=/sdcard/twrp.img of=/dev/block/bootdevice/by-name/recovery bs=4096"
adb shell sync
adb reboot recovery
```

- TWRP 3.4.0-1 — brotli-совместимый, нужен был для установки ROM (3.0.2-2 давал `E1001`).
- SHA256 `0FD837A1FF2A34A23AB746A182AB3401A093388402D7AE78D52DD9619330CDEE`.

---

## 5. Подготовка `data` и установка ROM

```sh
# Снятие шифрования (twrp wipe data НЕ снимал шифрование)
adb shell "mke2fs -t ext4 -m 0 -L data /dev/block/bootdevice/by-name/userdata"

# Установка ROM
adb push lineage-rev-18.1-20260901-UNOFFICIAL-markw.zip /sdcard/
adb shell "twrp install /sdcard/lineage-rev-18.1-20260901-UNOFFICIAL-markw.zip"
```

- `twrp format data` как команды не существовало — использовался `mke2fs` по `userdata`.
- ROM: MD5 `6D0B3B3F0DFC09CFE3A883B3CA947E27`, SHA256 `359819415B14B3785036ED1E64281FAFB275DCB0B6384EEE92440B2BB3CF4C86`.

---

## 6. Установка Magisk 26.1

**Проблема:** `twrp install Magisk-v26.1.apk` падал:
```
Отсутствует файл контрольной суммы ...
E:Aborting zip install: Digest verification failed
```
`twrp set tw_zipverify 0` **не помог**.

**Рабочий способ — sideload:**
```sh
# В TWRP на устройстве:
adb shell "twrp sideload"
# На ПК:
adb sideload Magisk-v26.1.apk
```

Затем (важно!):
```sh
adb install -r Magisk-v26.1.apk      # APK нужен для выдачи su
# На экране телефона подтвердить запрос SU -> "Разрешить"
adb shell su -c id                    # uid=0(root) context=u:r:magisk:s0
```

- Magisk v31.1 не подходил для Android 6 (`requires Android 7.0+`); v26.1 работал и на 6.0.1, и на Android 11.

---

## 7. Обновление recovery до TWRP 3.7.0

После загрузки в систему с root:

```powershell
adb push twrp_3.7.0_12-1-markw_by_SonicBSV_18_11_2023.img /sdcard/twrp370.img
adb shell "dd if=/sdcard/twrp370.img of=/dev/block/bootdevice/by-name/recovery bs=4096"
adb shell sync
adb reboot recovery       # проверить getprop ro.twrp.version -> 3.7.0_12-1
adb reboot
```

- MD5 `BDBE82BE15D2A0057B5CA77F3BEE242B`, SHA256 `D28E68061EF87E2CDC66070D8CD175712F3E0FABA341DF965775BFC917372A00`.
- **Именно TWRP 3.7.0 при загрузке из раздела recovery работал** до всех экспериментов.

---

## 8. Итог рабочего состояния (до поломки)

| Проверка | Значение |
|---|---|
| `sys.boot_completed` | `1` |
| `ro.lineage.version` | `18.1-20260901-UNOFFICIAL-markw` |
| `uname -r` | `4.9.337-Prototype-v7-Re-based` |
| SELinux | Enforcing |
| Magisk | `26.1:MAGISK:R`, `su -c id` → `uid=0(root) context=u:r:magisk:s0` |
| TWRP (recovery) | `3.7.0_12-1` |
| IMEI / baseband / SIM | `863285038799275` / `c1-00063-8953_GEN_PACK-1.97777.1.98470.1_V052` / LOADED |
| Wi-Fi / камеры / звук | работали |

---

## 9. Ключевые уроки (что НЕ делать)

| Не делать | Почему |
|---|---|
| Не шить TWRP в `boot` | crash → DIAG 900E |
| Не патчить `devinfo` без бэкапов | риск потери IMEI/калибровок |
| Не делать `fastboot oem lock` | patched aboot + несовместимость |
| Не перепрошивать `aboot` «на всякий» | EDL недоступен → hard-brick |
| Не users `twrp wipe data` для снятия шифрования | использовать `mke2fs` |
| Не ставить Magisk через `twrp install` | `Digest verification failed` → `adb sideload` |
| Не начинать прошивку с `dd if=/dev/zero of=system` | ломает baseline для `block_image_update` |
| Не ставить SAR-ромы (PixelOS 14, DerpFest 14, crDroid 13) | legacy boot chain их не грузит |
