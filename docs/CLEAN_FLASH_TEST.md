# Тест чистой установки LineageOS 18.1

## Обоснование
Форумы (4PDA #120581510) указывают: побайтовое восстановление разделов не равносильно чистой прошивке; для перехода между версиями Android требуется Format Data и полный цикл вайпов.

## Выполненные действия
1. Загружен TWRP 3.4.0-1 через `fastboot boot` (RAM-boot).
2. LineageOS zip скопирован на MicroSD: `/sdcard1/lineage18.zip`, MD5 `6d0b3b3f0dfc09cfe3a883b3ca947e27` совпал с эталоном.
3. `umount /data` → `mke2fs -F -t ext4 -m 0 -L data /dev/block/bootdevice/by-name/userdata` → `blkid` показал ext4 `data`, UUID `70b1ae80-f267-433c-80c8-4012bd23e401`.
4. `umount /cache` → `mke2fs -F -t ext4 -m 0 -L cache ...` → `mount /cache`.
5. `rm -rf /data/dalvik-cache/*`.
6. `twrp install /sdcard1/lineage18.zip`:
   ```
   Patching system image unconditionally...
   Patching vendor image unconditionally...
   Magisk addon.d failed (ожидаемо: data стёрт, Magisk переставим позже)
   script succeeded: result was [1.000000]
   ```
7. `adb reboot`, ожидание более 180 с.

## Результат
Отрицательный. Устройство недоступно по USB, ADB и сети; bootloop на анимации сохраняется. Чистая установка с Format Data не устранила проблему.

## Вывод
Исключены как причины:
- состояние `/data` (неоднократно форматировался);
- способ установки (побайтовая запись образов и чистая установка ZIP дали одинаковый результат);
- разделы `boot`/`system`/`cust`/`modem`/`devinfo` (побайтно совпадают с бэкапом);
- `persist` (восстановлен из бэкапа LOS);
- `misc`/`cache` (очищены).

Остаются подозрения: firmware/TZ/keymaster-разделы, изменённые Android 14-опытами, либо патченный aboot. Следующий шаг — read-only сравнение firmware-разделов с эталонной прошивкой MIUI 9.5.3.0.

## Ограничения
`aboot`/`abootbak` не изменялись. Другие firmware-разделы не прошивались.
