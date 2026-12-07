# Ubuntu Touch 24.04 (noble) для Xiaomi Poco M3 (`citrus`) — community-порт

Репозиторий **community-порта** Ubuntu Touch 24.04 для Xiaomi Poco M3
(codename `citrus`, Qualcomm SM6115 / Android 10). Собирается общими
build-tools проекта UBports (`halium-generic-adaptation-build-tools`) по той же
схеме, что и остальные порты `ubports/porting/community-ports`.

---

## ⚠️ Статус: официального образа 24.04 для Poco M3 не существует

* На странице устройства [devices.ubuntu-touch.io/device/citrus](https://devices.ubuntu-touch.io/device/citrus/)
  указано: *«The Xiaomi Poco M3 is not supported by the current Ubuntu Touch release»*.
  Поддерживается только старый релиз **16.04 (xenial)**, статус — *Device is unmaintained*.
* Официальных образов 24.04 для `citrus` нет ни в репозиториях UBports, ни в
  системе образов `system-image.ubports.com`.
* Последняя стабильная ветка Ubuntu Touch — **24.04-2.2**; 24.04-2.3 и 24.04-1.7
  сейчас в статусе RC (call for testing).

**Что это значит:** то, что собирается из этого репозитория, — это
собранный вами community-порт. Он не зарегистрирован в системе образов UBports,
поэтому его нельзя поставить «по имени» через UBports Installer: образы нужно
прошивать вручную (раздел «Прошивка») либо опубликовать самостоятельно.

**Порт не проверялся на реальном устройстве** — железа Poco M3 у меня нет.
Что именно проверено, а что нет, — в разделе «Журнал проверки».

---

## Состав репозитория

| Файл / каталог | Назначение |
| --- | --- |
| [`deviceinfo`](deviceinfo) | Описание устройства для build-tools: ядро, образы, разделы, канал Ubuntu Touch |
| [`.gitlab-ci.yml`](.gitlab-ci.yml) | Подключение общего CI-шаблона `gsi-port-ci.yml` + переопределение job'а `flashable` под noble-канал |
| [`build.sh`](build.sh) | Обёртка локальной сборки (клонирует build-tools и зовёт их `build.sh`) |
| [`prepare-symlinks.sh`](prepare-symlinks.sh) | Создаёт два симлинка, которые нужны overlay'ю |
| `overlay/system/**` | Файлы, попадающие в rootfs устройства (init-конфиги, ofono, udev, halium-overlay) |
| [`dtbo.img`](dtbo.img) | Готовый dtbo из upstream-порта, sha256 `6a0270409a8b40a0fa46fd2e488f3be6931ee69d43742681c8ca5b380c445d93` |
| [`xiaomi-citrus.dtb`](xiaomi-citrus.dtb) | Готовый DTB из upstream-порта, sha256 `9abf366563dad1f6973884a9a6977969f06861a0f8941800adcadc37b3886c57` |
| [`LICENSE`](LICENSE) | Apache-2.0 (наследуется от upstream-порта `xiaomi-citrus`) |

`ramdisk-recovery.img` из upstream-репозитория **намеренно не включён**: порт
использует единый (unified) UBports recovery для Halium 10, который
build-tools скачивает сам (см. `deviceinfo_prebuilt_recovery_ramdisk_source`).
Если такой файл лежит в дереве, сборка падает с ошибкой.

### Файлы overlay и что они делают

| Файл | Роль |
| --- | --- |
| `etc/init/ipa_fws.conf` | Загружает прошивку Qualcomm IPA — без неё модем не оживает |
| `etc/init/lxc-android-config.override` | Стартует lxc-android-config после монтирования `/vendor`, поднимает cgroup-иерархию systemd |
| `etc/init/mount-android.conf` | Монтирует разделы Android (`/vendor`, `/system`, `/odm`) и шлёт событие `mounted-android` |
| `etc/init/mtp-state.conf` | Переключает USB-гаджет между MTP и MTP+ADB по `persist.sys.usb.config` |
| `etc/init/repowerd.override` | Заставляет repowerd использовать sysfs-бэкенд (Android HAL подсветки на этом аппарате не работает) |
| `etc/ofono/ril_subscription.d/citrus.conf` | Два RIL через binder (`slot1`, `slot2`), `SetRadioCapability=off` |
| `etc/gbinder.conf` | `ApiLevel = 29` (Android 10 = Halium 10) |
| `etc/deviceinfo/devices/citrus.yaml` | Описание устройства для сессии Lomiri: GridUnit 21, ориентации, тип устройства |
| `etc/ubuntu-touch-session.d/android.conf` | Legacy-параметры сессии (GRID_UNIT_PX, QTWEBKIT_DPR, FORM_FACTOR) |
| `lib/udev/rules.d/70-citrus.rules` | Права на kernel-устройства, которые ожидает Android-вендор (взят из upstream дословно) |
| `usr/share/upstart/sessions/mtp-server.conf` | MTP-сервер в пользовательской сессии |
| `usr/share/usbinit/setupusb` | Конфигурация USB-гаджета (configfs): MTP и MTP+ADB |
| `usr/share/halium-overlay/vendor/etc/init/hw/init.qcom.usb.rc` | Симлинк на `/dev/null` — глушит USB-init Qualcomm в вендоре |
| `usr/share/halium-overlay/usr/libexec/lxc-android-config/device-hacks` | Точечные правки перед стартом Android-контейнера (Qualcomm/SM6115) |
| `usr/lib/lxc-android-config/device-hacks` | Симлинк на предыдущий файл |

### Симлинки в overlay

Два файла должны быть симлинками:

```
overlay/system/usr/lib/lxc-android-config/device-hacks
    -> ../../share/halium-overlay/usr/libexec/lxc-android-config/device-hacks
overlay/system/usr/share/halium-overlay/vendor/etc/init/hw/init.qcom.usb.rc
    -> /dev/null
```

Второй симлинк нейтрализует USB-init скрипт Qualcomm в vendor'е. На Linux они
создаются сами при checkout'е из git. Если дерево выкачано на Windows (где
симлинки не поддерживаются без developer mode), файлы лежат как обычные файлы
с текстом цели — тогда выполните:

```bash
./prepare-symlinks.sh
```

---

## Требования к хосту

Сборка возможна **только на Linux** (Ubuntu 22.04 / Debian, x86_64):

```bash
sudo apt install bc bison build-essential ca-certificates cpio curl flex git \
     kmod libelf-dev libssl-dev libtinfo5 lz4 python2 python3 sudo unzip \
     wget xz-utils
```

* Нужно ~60 ГБ на диске и 8 ГБ RAM (сборка ядра).
* Для сборки `super.img` дополнительно нужен `lpmake` (Android OTA tools).
* Windows: WSL2 на этой машине не запускается (в BIOS отключена
  виртуализация, WSL1 не поддерживается), `git`/`gh` не установлены —
  **локально на этой Windows-машине собрать образ невозможно**, нужен
  Linux-хост или GitLab CI.

---

## Сборка

### Вариант 1 — GitLab CI (рекомендуемый)

1. Заведите форк репозитория в группе
   `ubports/porting/community-ports/android10/xiaomi-poco-m3/` (или в любой
   своей группе — для сборки права UBports не нужны).
2. Залейте содержимое этого репозитория.
3. Pipeline подхватит общий шаблон
   `halium-generic-adaptation-build-tools/-/raw/main/gsi-port-ci.yml`:
   * **build** — собирает ядро, `boot.img`, `dtbo.img`, `recovery.img` и
     `device_citrus.tar.xz` (device tarball с overlay'ем);
   * **flashable** (manual) — переопределён в `.gitlab-ci.yml`, чтобы собирать
     образ под канал `24.04-2.x/arm64/android9plus/daily` (общий шаблон всё
     ещё указывает на 20.04);
   * **devel-flashable** — «девел»-образ с включёнными SSH и USB tethering:
     `boot.img`, `dtbo.img`, `recovery.img`, `ubuntu.img.zst`.

Артефакты job'а **build**: `out/boot.img`, `out/dtbo.img`, `out/recovery.img`,
`out/device_citrus.tar.xz`.

Если нужен собственный `build.sh` в репозитории (например, чтобы добавить
шаг сборки `super.img`), включите в `.gitlab-ci.yml`:

```yaml
variables:
  ADAPTATION_TOOLS_USE_BUILD_WRAPPER: 1
```

Тогда CI зовёт `./build.sh` вашего репозитория вместоgeneric-версии из tools.

### Вариант 2 — локальная сборка на Linux

```bash
git clone <ваш-репозиторий> xiaomi-citrus && cd xiaomi-citrus
./prepare-symlinks.sh          # только если симлинки не выставились
./build.sh
```

Результат — в каталоге `out/`:

| Файл | Что это |
| --- | --- |
| `boot.img` | Ядро + ramdisk Halium (dynparts) + DTB |
| `dtbo.img` | Копия `dtbo.img` из репозитория |
| `recovery.img` | Unified UBports recovery (Halium 10) |
| `device_citrus.tar.xz` | Device tarball: overlay' + настройки устройства |
| `rootfs.img` | Ubuntu Touch rootfs (собирается из образа noble, см. ниже) |

Собрать «флешабельный» образ (rootfs + Halium GSI в одном пакете) вручную:

```bash
export ROOTFS_URL="https://ci.ubports.com/job/ubuntu-touch-rootfs/job/ubports%252F24.04-2.x/lastSuccessfulBuild/artifact/ubuntu-touch-android9plus-rootfs-arm64.tar.gz"
export OTA_CHANNEL="24.04-2.x/arm64/android9plus/daily"
./build/prepare-fake-ota.sh out/device_citrus.tar.xz ota
./build/system-image-from-ota.sh ota/ubuntu_command out
```

---

## Используемые артефакты Ubuntu Touch (все проверены, HTTP 200)

| Что | Ссылка |
| --- | --- |
| Rootfs 24.04-2.x (arm64) | `https://ci.ubports.com/job/ubuntu-touch-rootfs/job/ubports%252F24.04-2.x/lastSuccessfulBuild/artifact/ubuntu-touch-android9plus-rootfs-arm64.tar.gz` |
| Halium 10 GSI (arm64) | `https://ci.ubports.com/job/UBportsCommunityPortsJenkinsCI/job/ubports%252Fporting%252Fcommunity-ports%252Fjenkins-ci%252Fgeneric_arm64/job/halium-10.0/lastSuccessfulBuild/artifact/halium_halium_arm64.tar.xz` |
| Unified recovery (Halium 10) | `https://ci.ubports.com/job/UBportsCommunityPortsJenkinsCI/job/ubports%252Fporting%252Fcommunity-ports%252Fjenkins-ci%252Fgeneric_arm64/job/halium-10.0/lastSuccessfulBuild/artifact/ramdisk-recovery.img` |
| Boot ramdisk (dynparts) | `https://github.com/halium/initramfs-tools-halium/releases/download/dynparts/initrd.img-touch-arm64` |
| vbmeta (для отключения verity) | `https://dl.google.com/developers/android/qt/images/gsi/vbmeta.img` |

Канал выбран в `deviceinfo` → `deviceinfo_ubuntu_touch_release="24.04-2.x"`.
Чтобы собрать под предыдущую noble-ветку, поставьте `"24.04-1.x"` и поправьте
канал в job'е `flashable` в `.gitlab-ci.yml` на `24.04-1.x/arm64/android9plus/daily`.

---

## Прошивка

### 0. Разблокировка загрузчика

Poco M3: разблокировка через **Mi Unlock** (нужен Mi-аккаунт, ожидание до
нескольких суток; актуальные правила — <https://en.miui.com/unlock>).

```bash
fastboot devices   # устройство должно быть в fastboot (Vol Down + Power)
```

### 1. Что нужно прошить

Устройство на Android 10 использует **динамические разделы (super)**: rootfs
Ubuntu Touch заменяет логический раздел `system` внутри `super.img`.

| Раздел | Файл | Откуда |
| --- | --- | --- |
| `vbmeta` | `vbmeta.img` | Google GSI, прошивается с `--disable-verity --disable-verification` |
| `dtbo` | `dtbo.img` | этот репозиторий |
| `super` | `super.img` | стоковый из `ubuntu-touch-citrus-20210929` либо собранный (см. ниже) |
| `boot` | `boot.img` | сборка порта |
| `recovery` | `recovery.img` | сборка порта (unified UBports recovery) |
| `system` | `rootfs.img` / `ubuntu.img` | сборка порта (noble rootfs) |

Стоковые файлы для `super.img` (релиз `20210929`):
<https://github.com/ubuntu-touch-juice/ubuntu-touch-citrus/releases/tag/20210929>

```
super.zip      sha256 2e54e32f1a1dcb858ea1880284a9aee92c32656211b1a337f233eaa1bb33fee8
dtbo.img       sha256 6a0270409a8b40a0fa46fd2e488f3be6931ee69d43742681c8ca5b380c445d93
recovery.img   sha256 7230d19149e208dc4786e65b453de5dbf578ced87fec451f3d35b745aa4e4231
```

### 2. Вариант A — fastboot (рекомендуемый)

```bash
# 1) bootstrap: стоковые Android-10 компоненты
fastboot flash vbmeta --disable-verity --disable-verification vbmeta.img
fastboot flash dtbo dtbo.img
fastboot flash super super.img

# 2) наши образы
fastboot flash boot boot.img
fastboot flash recovery recovery.img

# 3) rootfs в логический раздел system (fastbootd умеет логические разделы)
fastboot reboot fastboot
fastboot flash system rootfs.img
fastboot reboot
```

`--disable-verity --disable-verification` обязательны: стоковый `vbmeta`
описывает хеши разделов, а после подмены `system` они не сойдутся.
Ровно эту последовательность (минус логические разделы) использует официальный
UBports Installer для `citrus` (см. `installer-configs/v2/devices/citrus.yml`).

### 3. Вариант B — через recovery

Если логические разделы не прошиваются через fastbootd, rootfs можно положить
вручную:

```bash
adb push rootfs.img /data/local/tmp/          # или на SD-карту
adb reboot recovery
# в recovery:
#   dd if=/data/local/tmp/rootfs.img of=/dev/block/by-name/system bs=4M
```

### 4. Пересборка super.img, если rootfs не влезает в `system`

Нужно знать точный размер раздела `super` на устройстве:

```bash
fastboot getvar super_partition_size
```

Впишите это число (в байтах) в `deviceinfo`:

```
deviceinfo_super_partition_size="<значение из fastboot>"
```

Подготовьте каталог со стоковыми логическими разделами (`system_ext.img`,
`product.img`, `vendor.img`, `odm.img` — извлекаются из стокового `super.img`)
и соберите образ:

```bash
./build/make-superimage.sh out/rootfs.img partitions/ out/super.img
```

`make-superimage.sh` сам разложит `system` (rootfs) и остальные разделы по
группе `ubuntu` через `lpmake`.

### 5. UBports Installer

Готовый конфиг установщика для этого устройства существует только под 16.04:
<https://github.com/ubports/installer-configs/blob/master/v2/devices/citrus.yml>

Им можно поставить **стоковые** компоненты (super/dtbo/vbmeta/recovery) и
затем вручную залить rootfs из сборки порта. Чтобы установщик умел ставить
**noble**-образ по имени устройства, нужно:

1. опубликовать собранные образы в `system-image.ubports.com` на канале
   `24.04-2.x/arm64/android9plus/daily` с `device: citrus` — это делает
   владелец канала (UBports), для community-порта требуется отдельная
   регистрация устройства;
2. добавить/обновить `v2/devices/citrus.yml` в `ubports/installer-configs`.

---

## Журнал проверки

### Проверено (фактическими запросами)

| Что | Как |
| --- | --- |
| Актуальные ветки и релизы Ubuntu Touch; отсутствие поддержки `citrus` в 24.04 | `devices.ubuntu-touch.io/device/citrus/`, страница релизов UBports |
| Все URL артефактов из таблицы выше | HTTP HEAD → 200 |
| Опции `deviceinfo` | Сверка с актуальным `deviceinfo.sample` и с `build.sh`, `setup_repositories.sh`, `prepare-fake-ota.sh`, `make-superimage.sh` из `halium-generic-adaptation-build-tools` (ветка `main`) |
| Канал `24.04-2.x` поддерживается build-tools | `prepare-fake-ota.sh`: ветки `focal` / `24.04-1.x` / `24.04-2.x` / `26.04-1.x`, по умолчанию `24.04-2.x` |
| Unified recovery для Halium 10 берётся из job'а `halium-10.0` | `setup_repositories.sh` + `deviceinfo_prebuilt_recovery_ramdisk_source`; сам `ramdisk-recovery.img` — HTTP 200 |
| Boot ramdisk `dynparts` (динамические разделы) | `setup_repositories.sh`, `setup_ramdisk()` |
| Ядро: репо, ветка `halium-10.0`, defconfig | GitLab API: project id 25194704, `arch/arm64/configs/vendor/citrus-perf_defconfig` существует; старый URL группы (`ubports/community-ports`) отвечает 200 и редиректит |
| Ключи `deviceinfo` | Скрипт сравнил 26 ключей upstream и 38 моих: ни одного потерянного или молча изменённого, 12 добавленных (noble/Halium 10), битых строк нет |
| Overlay-файлы | Побайтовое сравнение с upstream: `70-citrus.rules`, `setupusb`, `citrus.conf` — **идентичны** (после исправления найденных расхождений); остальные — идентичны по строкам |
| `dtbo.img` | sha256 совпал с checksum из `installer-configs/v2/devices/citrus.yml` → это тот же артефакт, что в релизе 20210929 |

Найденные и исправленные при проверке расхождения (ручной перенос файлов):

1. `70-citrus.rules` — в семи строках был сбит владелец/группа
   (`smd2`, `smd3`, `smd7`, `btpower`, `rfcomm0`, `ttyUSB0`, `nfc-nci`,
   `nq-nci`, `assd`) и в одной — имя узла (`4804000.ufshc` →
   `4804000.sdhci`), плюс `msm_ac3` → `msm_ac3_in`. Файл заменён на
   побайтово совпадающий с upstream.
2. `setupusb` — в `reset_usb` табы заменились пробелами, и в
   `setup_mtp_adb` была опечатка `$GADSET_DIR` → `$GADGET_DIR`. Файл заменён
   на побайтово совпадающий с upstream.
3. `citrus.conf` — убрано лишнее trailing-пробел в `name=slot2`. Файл заменён
   на побайтово совпадающий с upstream.

### НЕ проверено (нужен реальный Poco M3)

* Загрузка собранного `boot.img` и старт rootfs.
* Камера, сканер, NFC, Bluetooth, RIL/VoLTE, стабильность Wi-Fi и сети.
* Совместимость ядра Linux 4.19 (Halium 10) с rootfs 24.04: возможны
  расхождения в новых systemd-юнитах, fscrypt/overlayfs и пространстве имён.
* Влезает ли rootfs 24.04 в логический раздел `system` стокового super.img
  (зависит от варианта памяти 3/4/6 ГБ). `deviceinfo_system_partition_size`
  сейчас равен `3000M` — это оценка; поправьте по факту.
* Путь подсветки для repowerd: в `citrus.yaml` поле `BacklightSysfsPath` не
  задано, используется sysfs-бэкенд (как в upstream-порте). Если подсветка не
  работает — укажите путь (`ls /sys/class/leds/`, `ls /sys/class/backlight/`).
* `wlan1` в `device-hacks` — имя второго WLAN-интерфейса на этом чипе
  предположительное; проверьте `ip link` после старта.

---

## Возможные проблемы и что делать

| Симптом | Что делать |
| --- | --- |
| `deviceinfo_use_unified_recovery` и в дереве лежит `ramdisk-recovery.img` | Удалите файл из репозитория — tools откажутся собирать |
| rootfs не влезает в `system` | Увеличьте `deviceinfo_system_partition_size`, пересоберите `super.img` по разделу «Пересборка super.img» |
| Устройство не загружается, в fastboot видно `dm-verity` ошибки | Прошейте `vbmeta` с `--disable-verity --disable-verification` (иначе хеши не сойдутся) |
| Нет сети | Проверьте, что `systempart=/dev/mapper/system` в `deviceinfo_kernel_cmdline` совпадает с тем, как смонтирован `system`; для сборки из этого репозитория cmdline взят из upstream-порта без изменений |
| Не работает модем | Проверьте, что загрузился `ipa_fws` (лог: `echo 1 > /dev/ipa`), и что `/dev/binder` доступен (права — в `70-citrus.rules`) |

---

## Ссылки

* Upstream community-порт 16.04: <https://gitlab.com/ubports/porting/community-ports/android10/xiaomi-poco-m3/xiaomi-citrus>
* Ядро: <https://gitlab.com/ubports/porting/community-ports/android10/xiaomi-poco-m3/kernel-xiaomi-sm6115> (ветка `halium-10.0`)
* Build-tools: <https://gitlab.com/ubports/porting/community-ports/halium-generic-adaptation-build-tools>
* Noble-эталон (Halium 10 + 24.04, MediaTek): <https://gitlab.com/ubports/porting/community-ports/android10/xiaomi-redmi-note-8-pro/xiaomi-begonia>
* Документация UBports по портированию: <https://docs.ubports.com/en/latest/porting/>
* Статус устройства: <https://devices.ubuntu-touch.io/device/citrus/>
* Unified recovery: <https://github.com/ubports/halium_bootable_recovery>
* Installer-конфиг: <https://github.com/ubports/installer-configs/blob/master/v2/devices/citrus.yml>

---

## English summary

Community port of **Ubuntu Touch 24.04 (noble)** for the **Xiaomi Poco M3**
(`citrus`, Qualcomm SM6115, Android 10), built with the shared UBports
`halium-generic-adaptation-build-tools` (Halium 10 GSI + noble `android9plus`
rootfs, release channel `24.04-2.x`).

**There is no official Ubuntu Touch 24.04 image for the Poco M3** — the device
page still lists only the unmaintained 16.04 (xenial) release. This repository
is an attempt to build a noble community port; it has **not been tested on real
hardware**.

* `deviceinfo` — device description (kernel `halium-10.0`, defconfig
  `vendor/citrus-perf_defconfig`, unified recovery from the `halium-10.0` CI
  job, overlaystore rootfs, super image options).
* `.gitlab-ci.yml` — shared `gsi-port-ci.yml` template; the `flashable` job is
  overridden to build against the `24.04-2.x/arm64/android9plus/daily` channel.
* `overlay/system/**` — device files for the rootfs (init jobs, ofono/ModemManager
  RIL config, gbinder, udev rules, USB gadget setup, halium-overlay).
* `dtbo.img`, `xiaomi-citrus.dtb` — prebuilt blobs taken verbatim from the
  upstream 16.04 port.
* `prepare-symlinks.sh` — recreates the two symlinks of the overlay on hosts
  without symlink support.

Build it on Linux with `./build.sh` or through GitLab CI, then flash with
`fastboot` (see the flashing section of this README; `vbmeta` must be flashed
with `--disable-verity --disable-verification`).

---

## Лицензия

Apache-2.0 — см. [LICENSE](LICENSE). Файлы `dtbo.img` и `xiaomi-citrus.dtb`
принадлежат upstream-порту `xiaomi-citrus` и распространяются на тех же условиях.
