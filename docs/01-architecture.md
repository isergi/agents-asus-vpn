# Архитектура

Снимок: 2026-12-28.

## Сеть и компоненты

```text
                         Домашняя сеть
  ┌──────────────────────────────────────────────────────────────┐
  │  Роутер ASUS RT-AX88U, Merlin 3004.388.13_2                  │
  │  LAN: 192.168.73.0/24, шлюз 192.168.73.1                     │
  │  WAN: 10.66.10.171 (частный), выше — NAT провайдера          │
  │  IPv6: отключён                                              │
  │                                                              │
  │  Entware на USB ENTWARE                                      │
  │  sing-box 1.14.11 + плагин sing-box-merlin 1.0.0             │
  │  TPROXY для выбранных клиентов                               │
  │  DNS: local 192.168.73.1 / remote DoH 1.1.1.1 via proxy      │
  └───────────────────────┬──────────────────────────────────────┘
                          │
                          │ VLESS + WebSocket + TLS :8444
                          │ SNI world.zvukoryata.ru, реальный сертификат
                          │
                          ▼
  ┌──────────────────────────────────────────────────────────────┐
  │  VPS 103.85.115.104 (Helsinki, Finland)                      │
  │  IHOR HOSTING LTD, AS207569                                  │
  │  Ubuntu 22.04.1, 1 vCPU, 969 MiB RAM, 20 GiB disk            │
  │  Xray 26.12.22                                                │
  │  Вход 8444 (WS+TLS), 443/8443 (REALITY, резерв)              │
  └───────────────────────┬──────────────────────────────────────┘
                          │
                          ▼
   YouTube / Facebook / Oculus-Meta / Instagram / Pornhub / ChatGPT / SideQuest
```

Домен: **`world.zvukoryata.ru`**. A-запись указывает на `103.85.115.104`.
DNS-зона `zvukoryata.ru` обслуживается в `reg.ru` (`ns1.reg.ru`, `ns2.reg.ru`); Cloudflare не используется.
Сертификат Let's Encrypt для `world.zvukoryata.ru` установлен на новом VPS.

Старый VPS `135.136.177.229` (домен `shopify.isergi.ru`) оставлен как legacy/резерв и роутером
не используется.

Провайдер дома: **Ростелеком / AS42610 National Cable Networks**, Москва.
На момент настройки домашний публичный IP был `5.228.83.174` (динамический). WAN роутера при этом
частный (`10.66.10.171`), то есть присутствует дополнительный NAT.

## Как ходит трафик

1. Устройства из выбранного списка попадают в TPROXY-перехват sing-box на роутере.
   Сейчас выбран режим «все устройства» (DHCP/ARP, подсеть `192.168.73.0/24`).
2. DNS-запросы перехватываются. Для доменов из rule-set'ов используется DoH `1.1.1.1`
   через proxy; остальные разрешаются локальным `192.168.73.1` (финальное правило DNS — `local`).
3. Трафик, совпавший с whitelist-правилами (YouTube, Facebook, Oculus/Meta, Instagram,
   Pornhub, ChatGPT/OpenAI, SideQuest и ручной список), уходит через VLESS+WS+TLS на VPS.
4. Всё, что не совпало, идёт через `direct`. Финальное правило маршрута — `direct`.
   Российский трафик в обычном понимании в whitelist не входит.
5. На VPS Xray принимает VLESS и выпускает трафик напрямую в интернет.

Провайдер режет VPN-протоколы на домашнем канале: на старом VPS 443 был недоступен, а
REALITY/VLESS+TLS после первых соединений сбрасывались. Для нового IP 443 отдельно не
проверялся. Рабочий транспорт — WebSocket поверх TLS с доменом и реальным сертификатом. VLESS+WS+TLS умеет передавать UDP (проверено STUN через туннель); при этом QUIC на
роутере блокируется (`block_quic`). Провайдер режет прямой UDP до некоторых Meta/Google/Cloudflare
IP; для WebRTC Meta используются IP-диапазоны в ручном списке (см. `docs/09`).

## Что видит домашний провайдер

- Обычный TLS-поток на нестандартный порт 8444 к `world.zvukoryata.ru`.
- Отдельный VPN-порт 443 на старом IP был заблокирован; на новом IP не проверялся.
- DNS-запросы к локальному резолверу; для части доменов — DoH через туннель.

## Роутер

- Модель: ASUS RT-AX88U.
- Прошивка: Asuswrt-Merlin `3004.388.13_2` (buildno `388.13`, extendno `2`).
- Второй Mesh-узел: стоковый ZenWiFi AX Mini, не прошивался.
- USB-флешка `ENTWARE`, ext4, 3.6 GiB; `/opt` → `/tmp/opt` → `/tmp/mnt/ENTWARE`.
- JFFS 63 MiB, свободно ~59 MiB.
- Entware и плагин запускаются через `/jffs/scripts/post-mount` и `/jffs/scripts/services-start`.
- Плагин и его конфиг: см. [`02-router.md`](02-router.md).

## VPS

- Провайдер: IHOR HOSTING LTD, AS207569; хостинг в Хельсинки.
- ОС: Ubuntu 22.04.1 LTS; hostname `world.isergi`.
- Ресурсы: 1 vCPU, 969 MiB RAM, 20 GiB disk; на момент снимка занято ~27%.
- Xray 26.12.22 (systemd, сервис `xray`, пользователь `xray`).
- Входы:
  - `0.0.0.0:443` — VLESS+REALITY, dest `www.apple.com:443` (резерв);
  - `0.0.0.0:8443` — VLESS+REALITY (резерв);
  - `0.0.0.0:8444` — VLESS+WebSocket+TLS, path `/shopify` (рабочий).
- HTTP-порт 80 свободен и нужен `certbot --standalone` для продления.
- TLS-ключи: `/usr/local/etc/xray/world.zvukoryata.crt` и `.key` (копии из Let's Encrypt).
- SSH на новом VPS: только по ключу, password auth отключён.
- Подробности: [`03-vps.md`](03-vps.md).

### Legacy VPS

- `135.136.177.229`, `shopify.isergi.ru`, Ubuntu 24.04.4, 1 vCPU, 709 MiB RAM, 6.8 GiB disk
  (~92% занято).
- Xray 26.12.22, сертификат `shopify.isergi.ru` до 2027-03-27.
- Парольный SSH не отключался; UFW inactive.
- `amnezia-socks5proxy` (39288) и остановленный `mtproto-proxy` остались на нём.
- Роутер его не использует; решение о выключении/удалении — за пользователем.

## Устройства

- Режим выбора устройств: `all`.
- Cron `/jffs/scripts/vpn-autoclients.sh` каждую минуту объединяет DHCP-leases и ARP-записи
  для `192.168.73.0/24` и записывает IP+MAC в `singbox_clients`.
- Новые устройства добавляются сами в течение минуты.
- Ручной выбор: `/jffs/scripts/vpn manual`, затем `Tools → sing-box → 接管设备`.
- Роутер сам себя через VPN не пускает (`singbox_self 0`).
- IPv6 на роутере отключён (`singbox_ipv6 0`, `nvram ipv6_service disabled`).

## Что через VPS не идёт

- Весь трафик, не попавший в rule-set'ы, включая обычные российские сайты.
- Игровые серверы Quest (они не входят в Oculus/Meta-домены).
- Трафик роутера и его служебные соединения (`singbox_self 0`).
- QUIC/HTTP3 — блокируется плагином. UDP в целом может идти через VLESS+WS (подтверждено STUN);
  прямой UDP до части Meta/Google/Cloudflare IP режется провайдером, поэтому Meta WebRTC
  маршрутизируется по IP-диапазонам.
- IPv6 — отключён на роутере.

## Историческая деталь

До перехода на WS+TLS пробовали REALITY на 443/8443 и VLESS+TLS на разных портах/SNI.
С домашнего канала 443 режется, а REALITY/VLESS+TLS нестабильны. Подробный журнал — в
[`07-history-and-decisions.md`](07-history-and-decisions.md).
