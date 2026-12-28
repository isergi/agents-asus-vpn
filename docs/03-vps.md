# VPS

Снимок: 2026-12-28.

## Основной VPS (новый)

- IP: `103.85.115.104`.
- Провайдер: IHOR HOSTING LTD, AS207569; локация — Хельсинки, Финляндия.
- Hostname: `world.isergi`.
- ОС: Ubuntu 22.04.1 LTS.
- Ресурсы: 1 vCPU (Intel Broadwell), 969 MiB RAM, диск 20 GiB.
- Диск на момент снимка занят на ~27% (свободно ~14 GiB).
- SSH: `root@103.85.115.104`, ключ из рабочей области; **вход по паролю отключён**.
- UFW: inactive; iptables INPUT ACCEPT.
- Docker на новом сервере не установлен.
- Старый VPS (см. ниже) оставлен как legacy/резерв; роутер его не использует.

## Xray

- Версия: **Xray 26.12.22** (`go1.27.5 linux/amd64`).
- Сервис: `xray.service`, пользователь `xray`, включён в автозапуск.
- Конфиг: `/usr/local/etc/xray/config.json` (владелец `root:xray`, режим `0640`).
- Проверка конфига:
  ```bash
  /usr/local/bin/xray run -test -config /usr/local/etc/xray/config.json
  ```
- Текущие входы:
  - `0.0.0.0:443` — VLESS + REALITY, `dest` `www.apple.com:443`,
    `serverNames` `www.apple.com`, flow `xtls-rprx-vision`;
  - `0.0.0.0:8443` — такой же REALITY-вход;
  - `0.0.0.0:8444` — VLESS + WebSocket + TLS, path `/shopify`, без flow;
    сертификат `/usr/local/etc/xray/world.zvukoryata.crt`, ключ
    `/usr/local/etc/xray/world.zvukoryata.key`.
- Outbound один — `freedom`/direct.
- UUID, REALITY private key и short ID — секреты; в репозиторий не входят.
- 443/8443 роутером не используются; оставлены как резерв. На новом IP домашний 443
  отдельно не тестировался.
- Xray 26.12.22 предупреждает, что WebSocket-транспорт устарел и рекомендует XHTTP H2/H3.
  Это не ошибка; текущий WS работает.
- Обезличенная схема: [`templates/vps-xray-server.json`](../templates/vps-xray-server.json).

## Домен и сертификат

- Домен: `world.zvukoryata.ru`.
- A-запись: `103.85.115.104`.
- NS зоны `zvukoryata.ru`: `ns1.reg.ru`, `ns2.reg.ru`; Cloudflare не используется.
- Сертификат: Let's Encrypt, issuer `CN = YR1`, subject `CN = world.zvukoryata.ru`;
  действителен до **2027-03-28 07:16:23 UTC**.
- Certbot: 1.21.0; `certbot.timer` включён.
- Тип проверки: `standalone` (HTTP-01), значит на момент продления порт 80 должен быть свободен.
- Установленные файлы:
  - live: `/etc/letsencrypt/live/world.zvukoryata.ru/`;
  - рабочие копии: `/usr/local/etc/xray/world.zvukoryata.crt` и `.key`.
- Deploy-hook:
  - `/usr/local/bin/xray-cert-deploy.sh` — копирует fullchain/key в `/usr/local/etc/xray/`
    с правами `0640 root:xray` и перезапускает `xray`;
  - копия в `/etc/letsencrypt/renewal-hooks/deploy/xray-cert.sh`.
- **Не удаляй A-запись** `world.zvukoryata.ru` и не переводи DNS на Cloudflare без отдельного
  плана: продление HTTP-01 и работа VPN зависят от этого.
- Если понадобится 443 с домашнего интернета — рассматривать Cloudflare/CDN, но это отдельная
  миграция (NS, режим проксирования, проверка продления сертификата). Она затронет зону
  `zvukoryata.ru`.
- Приватный ключ сертификата (`world.zvukoryata.key`, `privkey.pem`) — секрет.

## Порты

- `22/tcp` — SSH (только ключ).
- `80/tcp` — свободен, используется только на время HTTP-01.
- `443/tcp`, `8443/tcp` — Xray REALITY (резерв).
- `8444/tcp` — Xray VLESS+WS+TLS (рабочий).

## Безопасность нового VPS

- `PasswordAuthentication no`.
- `KbdInteractiveAuthentication no`.
- `PermitRootLogin without-password` (root только по ключу; в `sshd -T` отображается как
  `without-password`).
- `PubkeyAuthentication yes`.
- Исходный `sshd_config`: `/etc/ssh/sshd_config.bak.20261228`.
- Проверено: ключевой вход работает; попытка только с паролем получает
  `Permission denied (publickey)`.
- UFW неактивен; iptables INPUT ACCEPT.
- В репозитории нет паролей; SSH-ключ пользователя лежит вне репозитория.
- Не включай UFW и не меняй SSH-настройки, пока не проверено, что ключевой доступ и нужные
  порты Xray сохранятся. Любая правка доступа — с согласия пользователя и с планом отката.

## Бэкапы и откат

- Текущий конфиг: `/usr/local/etc/xray/config.json`.
- Бэкап перед миграцией/настройкой: `/root/xray-config-world-20261228.json`.
- Бэкапы содержат секреты; не коммитить и не публиковать.
- Для отката: подменить конфиг, проверить `xray run -test`, `systemctl restart xray`.
- При проблемах со службой: `journalctl -u xray -n 100 --no-pager`.
- После перезагрузки VPS Xray должен подняться сам (сервис enabled). Проверить `systemctl is-active xray`.
- Полный reboot нового VPS проверен 2026-12-28 08:27 UTC: SSH вернулся через ~20 с,
  `xray` active, 443/8443/8444 слушают, `certbot.timer` active, сертификат на месте,
  password auth по-прежнему `no`; трафик через роутер восстановился.

## Про мощность

1 vCPU / 969 MiB RAM / 20 GiB — достаточно для текущей нагрузки; Xray и трафик не упираются
в CPU/RAM. Проблемы с обрывами были вызваны фильтрацией домашнего канала, а не слабым VPS.
Апгрейд имеет смысл только при реальном упоре в скорость/большие загрузки.

---

## Legacy: старый VPS `135.136.177.229`

- Провайдер: IHOR HOSTING LTD, AS207569; Хельсинки. Hostname `vds3017796.my-ihor.ru`.
- ОС: Ubuntu 24.04.4 LTS; 1 vCPU, 709 MiB RAM, диск 6.8 GiB (~92% занято на момент снимка).
- Домен: `shopify.isergi.ru` → `135.136.177.229`; сертификат Let's Encrypt до 2027-03-27.
- Xray 26.12.22, сервис active; конфиг `/usr/local/etc/xray/config.json`, старые входы 443/8443/8444.
- UUID/REALITY-ключи на старом те же, что и на новом (ротации не было).
- На старом **парольный SSH не отключался**; UFW inactive.
- Docker-контейнер `amnezia-socks5proxy` (порт 39288) всё ещё запущен; `mtproto-proxy` остановлен.
  Контейнеры `amnezia-tproxy` и `amnezia-awg2` были удалены ранее по согласованию с пользователем.
- Старые бэкапы: `/root/xray-config-8443.json.bak`, `/root/xray-config-before-final.json`.
- Старый сервер роутером больше не используется. Решение о его выключении/удалении, отключении
  парольного SSH, ротации ключей и судьбе старых контейнеров — за пользователем.
