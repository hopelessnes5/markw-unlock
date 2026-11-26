# Исследование форумов: markw, bootloop и разблокировка

> Результаты двух research-агентов, 26.11.2026. Источники: 4PDA (через браузер), XDA (через Wayback), GitHub. Nothing на устройство не писалось.

## 1. 4PDA, тема 794653 — пост #144900003 (LineageOS 18.1 Revived)

Прочитано через браузер (спойлеры раскрыты). Дословно:

- **Описание:** «Ядро 4.9.337-Prototype-v7-Re-based; обновлены инит файлы; патч безопасности июнь 2026. **Примечание: без принудительного шифрования**. md5: 6d0b3b3f0dfc09cfe3a883b3ca947e27».
- **Способ установки:** «любое рекавери совместимое с Redmi 4 Prime (markw)».
- Скачать: `https://www.opendesktop.org/p/1344122/`.

**Вывод:** прошивка LOS 18.1 Revived не ожидает принудительное шифрование `/data`. Наше форматирование `/data` через `mke2fs` соответствует ожидаемой схеме. Здесь нет требования к специфической recovery или к дополнительным разделам.

## 2. 4PDA, пост #120581510 (установка Android 13 на markw)

- Чистая установка обязательна; восстановление nandroid-бэкапом не является заменой.
- Требуется recovery под Android 12/13 (TWRP 3.7.0_12-0, SHRP, OrangeFox 12.1, TWRP 3.7.0_12-1 by SonicBSV).
- **Format Data** (ввод `yes`), перезагрузка recovery→recovery, `mkdir -p /data/media/0/`, вайпы system/vendor/data/internal, прошивка ROM+GApps.
- При откате на старый Android: прошить старую recovery, вайпы, Format Data, заново прошить ROM.

Пост #61798859: снятие шифрования через Format Data в TWRP.

## 3. 4PDA, обсуждение в треде (посты #32434–#32441)

- Пользователь с официально разблокированным markw спрашивает, какую recovery ставить.
- SonicBSV отвечает: `fastboot flash recovery <имя>.img`, «самое крайнее»; уточняет, что про Non-Treble можно забыть после Android 7 — всё переведено по канонам Google.
- Комментарий #32441: **TWRP 3.7.0_12-1 и OrangeFox R12.0 не шить lineage-24.0 — «Говорят — ошибка»**. Подтверждает, что эти recovery не совместимы с рядом сборок.

## 4. XDA —Wayback-копии тредов

### Тред 3587493 (All-In-One guide)
- Рекомендует **официальный Mi Unlock** (en.miui.com/unlock) после получения разрешения; для временного разлока — `fastboot oem device-info`, `fastboot oem unlock-go`, reboot.
- TWRP 3.0.3-0 + LazyFlasher; вайпы dalvik/cache/system/data (не internal storage).
- **Нет упоминаний** `miflshaboot`, CVE-2019-2215, EDL/testpoint, TWRP 3.7.

### Тред 3590006 (UnOfficially unlock)
- Требует `_PatchLockedBL_.zip`, TWRP, MiFlash, кабель для EDL/testpoint.
- Процедура: `adb reboot bootloader` → короткое замыкание проводов → EDL → MiFlash прошивает PatchLocked BL → `Doit1.bat`/`Doit2.bat` → TWRP.
- **Нет упоминаний** `miflshaboot` или CVE-2019-2215. Не подтверждено, что `miflshaboot` = `PatchLockedBL`.

## 5. GitHub device tree SonicBSV lineage-18.1

- `BoardConfig.mk`: boot 64MB, system 3GB, vendor(cust) 512MB, cache 256MB, userdata ~24GB, recovery 64MB.
- **Нет** BOARD_PRODUCTIMAGE / SYSTEM_EXTIMAGE / dynamic / super.
- Вывод: LOS 18.1 для markw не требует разделов `product`/`system_ext`.

## 6. Итоговые выводы

1. Наш метод разблокировки (`miflshaboot`) **не совпадает ни с одним из рекомендованных форумами** (официальный Mi Unlock или `PatchLockedBL` через EDL). Происхождение файла остаётся неподтверждённым. Заменять aboot по-прежнему нельзя (EDL недоступен).
2. LOS 18.1 Revived работает **без принудительного шифрования** — форматирование `/data` корректно.
3. TWRP 3.7/OrangeFox не шить ряд сборок — подтверждение наших проблем с recovery.
4. Побайтовое восстановление разделов **не равносильно чистой прошивке**: форумы требуют Format Data и полного цикла вайпов. Мы этого не делали для LOS 18.1 (делали только `mke2fs` /data).
5. Следующий логичный шаг — **чистая установка LOS 18.1 из ZIP через TWRP 3.4** (не восстановление образов), с Format Data и вайпами, по схеме « Способ установки: любое совместимое рекавери ». Это устранит остаточное состояние, которое не убирается побайтовой записью.

## 7. Оговорки
- XDA прямые URL — 403; прочитаны Wayback-копии.
- Некоторые посты 4PDA доступны только через браузер; китайские форумы не дали markw-специфичных материалов.
- Выше — проверенные факты и community-утверждения; выводы помечены как таковые.
