import tarfile, os, sys

SRC = r"O:\markw\markw_global_images_V9.5.3.0.MBEMIFA_20180406.0000.00_6.0_global_bd90722df5.tgz"
DST = r"O:\markw\stock_firmware\V9.5.3.0.MBEMIFA"
TOP = "markw_global_images_V9.5.3.0.MBEMIFA_20180406.0000.00_6.0_global"

# What we actually need for repair/reference
WANT = [
    TOP + "/images/system.img",
    TOP + "/images/boot.img",
    TOP + "/images/recovery.img",
    TOP + "/images/cust.img",
    TOP + "/images/cache.img",
    TOP + "/images/persist.img",
    TOP + "/images/splash.img",
    TOP + "/images/emmc_appsboot.mbn",   # stock aboot - REFERENCE ONLY, never flash
    TOP + "/images/rawprogram0.xml",
    TOP + "/images/patch0.xml",
    TOP + "/images/NON-HLOS.bin",        # modem - reference only
    TOP + "/misc.txt",
    TOP + "/flash_all.bat",
    TOP + "/flash_all.sh",
    TOP + "/flash_all_except_data_storage.bat",
    TOP + "/flash_all_except_data_storage.sh",
    TOP + "/flash_all_lock.bat",         # reference only - NEVER RUN
    TOP + "/flash_all_lock.sh",
]

os.makedirs(DST, exist_ok=True)
with tarfile.open(SRC, "r:gz") as tf:
    members = {m.name: m for m in tf.getmembers()}
    for name in WANT:
        m = members.get(name)
        if not m:
            print("MISSING:", name)
            continue
        print("extract %-70s %12d" % (name, m.size))
        tf.extract(m, DST)

print("done ->", DST)
