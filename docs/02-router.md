# Роутер

## Железо и прошивка

- Модель: **ASUS RT-AX88U**.
- Прошивка: **Asuswrt-Merlin 3004.388.13_2** (`buildno 388.13`, `extendno 2`).
- Второй AiMesh-узел: стоковый **ZenWiFi AX Mini** (3.0.0.4.388_25164), не прошивался.
- IPv6 отключён: `nvram get ipv6_service` = `disabled`.
- LAN: `192.168.73.0/24`, роутер `192.168.73.1`.
- WAN: `10.66.10.171`, шлюз `10.66.0.1` — частный адрес, за ещё одним NAT.
- Публичный IP на момент настройки: `5.228.83.174` (Ростелеком, AS42610, Москва; динамический).

Файл прошивки в рабочей области:
`/Users/isergi/Documents/deepseek-harness/default-workspace/firmware/extracted/RT-AX88U_3004_388.13_2_ubi.w`.
SHA-256: `61e50cca15643f10b1218bd6697851c083b4fe3f16dce9e13234882eaea19540`.

JFFS: 63 MiB, занято ~3.6 MiB, свободно ~59 MiB.
USB-флешка: метка `ENTWARE`, ext4, 3.6 GiB, занято ~116 МиБ.

## Установка и автозапуск

- Entware установлен на USB.
- `/jffs/scripts/post-mount`:
  - монтирует `/tmp/mnt/ENTWARE`, создаёт `/tmp/opt`, запускает `/opt/etc/init.d/rc.unslung start`;
  - запускает `sh /jffs/addons/singbox/singbox.sh boot`.
- `/jffs/scripts/services-start`:
  - `singbox.sh boot`;
  - cron `vpn_all_clients` раз в минуту с `/jffs/scripts/vpn-autoclients.sh`;
  - плагин сам добавляет cron `singbox_cron` (`singbox.sh cron`).
- `/jffs/configs/profile.add`: `export PATH=/opt/bin:/opt/sbin:$PATH`.
- Флаг авторежима всех устройств: `/jffs/configs/vpn-all-devices`.
- `/opt` → `tmp/opt`; `/tmp/opt` → `/tmp/mnt/ENTWARE`.
- Живые cron-строки:
  - `* * * * * /jffs/scripts/vpn-autoclients.sh #vpn_all_clients#`
  - `* * * * * sh /jffs/addons/singbox/singbox.sh cron #singbox_cron#`

**Важно:** `post-mount` и `vpn-autoclients.sh` жёстко завязаны на метку `ENTWARE` и подсеть
`192.168.73.0/24`. При смене флешки/подсети их надо править.

Плагин и его cron переживают перезагрузку; полный reboot именно с текущей WS+TLS-конфигурацией
не проверялся после последней смены транспорта (механизм автозапуска проверялся ранее).

## Entware, sing-box и плагин

- Плагин: `leetingo/sing-box-merlin`, версия `1.0.0`.
- Исходники локально: `/Users/isergi/Documents/deepseek-harness/default-workspace/router-setup/sing-box-merlin`.
- Upstream commit: `ecf7bd31bf81929cf7c811a33e3be39f5c39e36e` (2026-12-18).
- Ядро: **sing-box 1.14.11**, установлено из официального `linux-arm64-musl` релиза.
- Установленные компоненты:
  - `/jffs/addons/singbox/install.sh`, `uninstall.sh`, `singbox.sh`, `web/`, `bin/`;
  - `/opt/share/singbox/bin/sing-box`;
  - `/opt/share/singbox/bin/sbhelper` (собран локально, Linux ARM64);
  - `/opt/share/singbox/config.json`, `override.json`, `rules/`, `bin/`.
- `sing-box` и `sbhelper` лежат на USB; скрипты/UI плагина — в JFFS.

## Патч sbhelper

В локальной копии `sbhelper/main.go` удалён импорт `_ "time/tzdata"`: домашний Go 1.27.4
(`go version go1.27.4 darwin/arm64`) не содержит этот std-пакет. Роутер использует системную
зону `/etc/localtime` → `/rom/usr/share/zoneinfo`.

Патч сохранён в [`patches/sbhelper-no-tzdata.patch`](../patches/sbhelper-no-tzdata.patch).
Сборка из корня плагина: `./build.sh` (Go 1.22+; для Linux ARM64). При обновлении плагина
проверь, что патч не конфликтует и `sbhelper` собран заново.

## Файлы и пути

### Плагин

- `/jffs/addons/singbox/singbox.sh` — основной скрипт (`boot`, `restart`, `install-config`, `cron` и др.).
- `/jffs/addons/singbox/web/singbox.asp` — веб-страница.
- `/opt/share/singbox/config.json` — текущий конфиг плагина (UUID внутри; не коммитить).
- `/opt/share/singbox/config.prev.json` — предыдущая версия (может содержать UUID).
- `/opt/share/singbox/override.json` — настройки плагина (log_level, route_mode, block_quic и т. д.).
- `/opt/share/singbox/rules/` — локальные rule-set'ы:
  - `geosite-youtube.srs`;
  - `geosite-facebook.srs`;
  - `geosite-oculus.srs`;
  - `geosite-instagram.srs`, `instagram-extra.json`;
  - `geosite-pornhub.srs`, `pornhub-extra.json`;
  - `geosite-openai.srs`;
  - `sidequest.json`;
  - `meta-extra.json`;
  - `manual-domains.json` и `manual-ips.json` — генерируются `vpn-whitelist`.
- `/opt/share/singbox/whitelist.txt` — ручной список (наш механизм).
- `/opt/share/singbox/singbox.log`, `addon.log`, `cache.db`.
- `/opt/share/singbox/api.secret` — секрет Clash API (не коммитить).
- `/tmp/var/wwwext/singbox/status.json` — статус для веб-интерфейса.
- `/jffs/addons/custom_settings.txt` — настройки ключей `singbox_*`.

### Наши скрипты

- `/jffs/scripts/vpn` — on/off/all/manual/status.
- `/jffs/scripts/vpn-autoclients.sh` — синхронизация всех устройств.
- `/jffs/scripts/vpn-whitelist` — ручной белый список.
- Симлинки: `/opt/bin/vpn`, `/opt/bin/vpn-whitelist`.
- Копии в репозитории: [`scripts/`](../scripts/).

### Текущие значения custom_settings

```text
singbox_enable    1
singbox_self      0
singbox_ipv6      0
singbox_cn_bypass 0
singbox_rmem      system
```

`singbox_clients` — строка IP/MAC; сейчас автоматически управляется cron'ом (на снимке 42 токена,
примерно 21 устройство). Список меняется, в репозиторий не коммитится.

## Конфигурация

- Использует VLESS+WS+TLS: `world.zvukoryata.ru:8444`, path `/shopify`, SNI `world.zvukoryata.ru`,
  uTLS Chrome, `packet_encoding: xudp`.
- DNS: `local` = `192.168.73.1`, `remote` = DoH `1.1.1.1` с detour `proxy`.
- DNS-правило: rule-set'ы + `manual-domains` → `remote`; финал — `local`.
- Route: `ip_is_private` → direct; rule-set'ы + `manual-domains` + `manual-ips` → proxy;
  финал — direct.
- `route.default_domain_resolver` = local.
- Override: log_level `warn`, mixed выключен, block_quic `true`, route_mode `rule`,
  ipv6_strategy `prefer_ipv4`.
- Встроенные/сервисные наборы: YouTube, Facebook, Oculus/Meta, Instagram, Pornhub,
  ChatGPT/OpenAI, SideQuest. Ручной список содержит
  три CIDR Meta WebRTC (`157.240.205.0/24`, `31.13.72.0/24`, `57.144.222.0/24`) для трансляции
  Quest → Chrome; см. `docs/09`.
- Подробности и управление — в [`04-routing-and-whitelist.md`](04-routing-and-whitelist.md).

Обезличенные примеры: [`templates/router-config.json`](../templates/router-config.json) и
[`templates/router-override.json`](../templates/router-override.json).

## Веб-интерфейс

`http://192.168.73.1` → **Tools → sing-box**. Страница плагина на китайском. Ключевые элементы:

- **「启用代理」** — включить/выключить плагин; после изменения нажать **「应用设置」**.
- **「接管设备」** — выбор устройств (IP и MAC отдельно).
- **「分流与 DNS」** — здесь находится **「运行模式」**. Должно быть **「规则」** (Rule).
  Не переключать на Global/直连.
- **「配置管理」** — загрузка конфига/обновление ядра. Не использовать для ручного белого списка.
- **「策略组」** — группы/узлы; у нас один outbound.
- **「日志」** — журнал событий.

Веб-интерфейс доступен только из LAN. Пароль не хранится в репозитории.

## Известные особенности и осторожности

- На роутере нет `python3`, `install`, `command`, `timeout`; среда BusyBox. Скрипты пиши на POSIX sh.
- `scp` не работает: Dropbear без `sftp-server`. Используй `cat file | ssh ... 'cat > /path'`.
- Плагин проверяет локальные rule-set'ы и запускает `sing-box check` перед заменой конфига.
  При ручной установке конфига используй `/jffs/addons/singbox/singbox.sh install-config`.
- `/opt/share/singbox/config.json` имеет режим `0600`; не делай его публичным.
- В UI есть кнопка обновления ядра sing-box. Без плана и теста не используй.
- При переустановке плагина могут быть перезаписаны `post-mount`/`services-start`; проверь, что
  наши блоки и cron остались.
- `vpn status` выводит длинный список клиентов — это нормально.
- В режиме `all` ручные правки списка устройств в UI перезаписываются cron'ом.
- Из-за TPROXY в режиме всех устройств весь LAN-трафик проходит через sing-box; это более
  ресурсоёмко, чем выборочный режим.
- `vpn-whitelist` при каждом изменении перезапускает sing-box (короткий разрыв соединений).
- Каталог `sing-box-merlin/.gocache` и `.gotmp` — локальный кэш сборки, не коммитить.

## Резервные копии и обновление

- Бэкапы делать на самом роутере/ Mac в защищённое место, **не в git**:
  - `/opt/share/singbox/config.json`, `override.json`, `rules/`, `whitelist.txt`;
  - `/jffs/addons/singbox/`;
  - `/jffs/scripts/vpn*`, `/jffs/scripts/services-start`, `/jffs/scripts/post-mount`;
  - `/jffs/addons/custom_settings.txt`;
  - `/jffs/configs/vpn-all-devices`.
- Перед обновлением прошивки/плагина — отдельный план отката и бэкап.
- После изменения `/jffs/scripts/*` проверь синтаксис (`sh -n`) и перезапусти при необходимости.
