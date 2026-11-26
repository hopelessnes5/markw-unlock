# Runbook сбора диагностики bootloop (markw)

> План субагента. Ничего из перечисленного не применялось автоматически; состояние устройства не изменялось.

## 1. Условия сбора
- Загрузка TWRP 3.4.0-1 только через `fastboot boot` (RAM-boot), без записи в раздел `recovery`.
- Сбор выполняется после неудачной загрузки LOS 18.1.
- Перезагрузка в bootloader предпочтительнее полного обесточивания: ramoops/pstore может сохраняться при «тёплой» перезагрузке.
- Все операции — только чтение. Не выполнять `e2fsck` без `-n`, `mke2fs`, `resize2fs`, запись в разделы.

## 2. Первоочередные команды (результат сохранить на ПК)
```
adb shell getprop
adb shell cat /proc/cmdline
adb shell mount
adb shell df -h
adb shell blkid
adb shell ls -la /dev/block/bootdevice/by-name
adb shell ls -laR /sys/fs/pstore
adb shell dmesg > dmesg_full.txt
adb shell dmesg | tail -n 400
adb shell cat /cache/recovery/last_log
adb shell cat /cache/recovery/log
adb shell cat /cache/recovery/recovery.fstab
adb shell for f in /sys/fs/pstore/*; do echo "===== $f"; cat "$f"; done
```

## 3. Проверка /data только чтением
```
adb shell blkid /dev/block/bootdevice/by-name/userdata
adb shell mount -o ro,noload /dev/block/bootdevice/by-name/userdata /data
adb shell ls -laR /data/tombstones /data/anr /data/system/dropbox 2>/dev/null
adb shell ls -la /data/misc/vold /data/misc/keystore /data/misc/gatekeeper 2>/dev/null
adb shell umount /data
```

## 4. Шаблоны для поиска в логах
| Категория | Шаблон | Значение |
|---|---|---|
| Монтирование /data | `Failed to mount /data`, `vold`, `fscrypt`, `e4crypt`, `EXT4-fs error`, `checkfs` | отказ монтирования данных |
| Крипто | `keymaster`, `gatekeeper`, `KeyMint`, `QSEECom`, `qseecom`, `wrap.*key`, `unwrap.*key` | сбой аппаратных ключей |
| Init | `init: .*failed`, `init: Service .* exited`, `init: .*restarting` | первый упавший сервис |
| Framework | `zygote`, `system_server`, `FATAL EXCEPTION`, `AndroidRuntime` | падение на поздней стадии |
| SELinux | `avc: denied` | только если совсем с блокируемым сервисом |
| Верификация | `dm-verity`, `verity`, `boot_verifier` | ошибки проверки образов |
| Panic | `Received signal`, `pan`, `watchdog`, `BUG:` | причина перезагрузки |
| Хранилище | `mmcblk`, `I/O error`, `Buffer I/O error`, `read-only file system` | аппаратные/драйверные ошибки |

## 5. Дерево решений (упрощённо)
1. Логи указывают на vold/fscrypt/keymaster → сначала read-only проверить разделы и историю firmware; не трогать TZ вслепую.
2. Логи указывают на SELinux/init → проверить согласованность boot/system/vendor и состояние persist/devinfo/misc.
3. Логи указывают на zygote/system_server →Analyze tombstones/dropbox, проверить vendor HAL.
4. Логи указывают на verity → повторно проверить MD5 boot/system, не отключать verity вслепую.
5. Логов нет → улучшить сбор; не менять разделы без доказательств.

## 6. Жёсткие ограничения
- Не изменять `aboot`/`abootbak` (EDL недоступен).
- Не восстанавливать `persist` до получения логов.
- Не трогать firmware-разделы tz/rpm/sbl1/cmnlib без полной проверенной копии.
- Одно изменение за раз, с проверкой и повторным сбором логов.
