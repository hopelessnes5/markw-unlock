# Журнал проверки bootloop LineageOS 18.1

## Контекст
Разделы `boot`, `system`, `cust` восстановлены в полном объёме из проверенных резервных копий; MD5 совпадают с эталонными значениями (`E9DD896D…`, `137D346D…`, `6309172F…`). Загрузчик `aboot`/`abootbak` не изменялся. При загрузке система останавливается на анимации; ADB не поднимается.

## Выполненный тест
1. Загружен TWRP 3.4 через `fastboot boot` (RAM-boot, запись в раздел не выполнялась).
2. Read-only проверки (`docs/BOOTLOOP_DIAGNOSTICS.txt`, `BOOTLOOP_DIAGNOSTICS2.txt`):
   - раздел `misc` обнулён (нет флага bootmode/recovery);
   - `userdata` — ext4, state clean, признаки FBE от Android 14 (`metadata_csum`, `quota`, `project`, `needs_recovery`), последний mount в 1970;
   - `cache` — ext4, содержит только каталоги `lost+found` и `recovery`;
   - инструменты `mke2fs`, `e2fsck`, `tune2fs` доступны.
3. Выполнено форматирование `/data`:
   ```
   mke2fs -F -t ext4 -m 0 -L data /dev/block/bootdevice/by-name/userdata
   ```
   Результат: ext4, label `data`, UUID `a9c73fed-9edf-4dcf-80fe-6babb8f0e391`.
4. Выполнена перезагрузка в систему; ожидание более 3 минут. Результат: устройство недоступно по USB и сети, ADB не поднимается.
5. Устройство найдено по USB только после принудительного перехода в fastboot (COM-порт отсутствует, режим IDLE/fastboot).

## Вывод
Форматирование `/data` устранило признаки FBE, но не восстановило загрузку. Гипотеза о несовместимости шифрования `/data` как единственной причине не подтвердилась. Требуется сбор логов неудачной загрузки (pstore/ramoops, dmesg) через TWRP 3.4 RAM-boot и анализ state загрузчика/крипто (keymaster/TZ) и разделов `persist`, `config`, `oem`.

## Следующий шаг (после перехода в fastboot)
1. `fastboot boot twrp-3.4.0-1-markw.img`.
2. Сбор логов: `/sys/fs/pstore/*`, `dmesg`, `/cache/recovery/*`.
3. Повторная проверка MD5 `boot`/`system`/`cust`.
4. Только затем — обоснованное изменение одного раздела за раз.
