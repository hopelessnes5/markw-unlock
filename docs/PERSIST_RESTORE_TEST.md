# Тест восстановления persist (изолированное изменение)

## Обоснование
Все критические разделы побайтно совпадают с бэкапом рабочей LineageOS 18.1:
- boot `e9dd896d…`, system `137d346d…`, cust `6309172f…`, modem `a1bf64dd…`, devinfo `51ce9f1d…`, aboot/abootbak `86dbc885…`.
- Единственная расходящаяся переменная — `persist`: текущее значение `7291afa6…` не совпадает ни с одним бэкапом.
- Загрузка доходит до монтирования `/data` и начала инициализации (51 каталог Android 11: `apex`, `dalvik-cache`, `fpc`, `drm`, `gsi`, `lineageos_updates` и др.), но не завершается.
- Вердикт субагента: GO (условно, уверенность ~60%) на восстановление persist из бэкапа, снятого при рабочей LOS.

## Выполненные действия (только persist)
1. Текущий persist сохранён на ПК: `O:\markw\backups\persist.current.7291afa6.img` (33 554 432 байт, MD5 `7291AFA60F34AC771B1D2427166DF512`).
2. Источник проверен: `O:\markw\backups\pixelos14_migration\markw_backup_pixelos14\persist.img` (MD5 `5BAB98F55C16AEF1AB561D949AE5BEB0`).
3. Запись: `dd if=/data/local/tmp/persist_restore.img of=/dev/block/bootdevice/by-name/persist bs=4096`, `sync`.
4. Верификация раздела: `md5sum /dev/block/bootdevice/by-name/persist` → `5bab98f55c16aef1ab561d949ae5beb0` ✅.
5. Перезагрузка в систему, ожидание до 150 с.

## Результат
Отрицательный. После восстановления persist перезагрузка выполнена, ожидание более 200 с: устройство недоступно по USB и сети, ADB не поднимается — bootloop на анимации сохраняется. Изменение persist не устранило проблему. Текущее состояние persist — `5bab98f55c16aef1ab561d949ae5beb0` (бэкап рабочей LOS). Откат к `7291afa6…` не выполнялся (состояние из бэкапа LOS предпочтительнее).

Следующий шаг — только инструментированная загрузка (boot.img с логированием в `/cache`) либо аргументированный откат. Дополнительные слепые восстановления разделов не допускаются.

## Откат (если тест не помог)
```
adb push O:\markw\backups\persist.current.7291afa6.img /data/local/tmp/persist_rollback.img
adb shell dd if=/data/local/tmp/persist_rollback.img of=/dev/block/bootdevice/by-name/persist bs=4096
adb shell sync
adb shell md5sum /dev/block/bootdevice/by-name/persist   # ожидается 7291afa6...
adb reboot
```

## Ограничения
- `aboot`/`abootbak` не трогались.
- Другие разделы не изменялись.
- Если тест не помог — дальше только instrumented boot log capture, не дополнительные слепые восстановления.
