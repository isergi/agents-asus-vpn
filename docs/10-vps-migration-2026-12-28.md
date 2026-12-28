# Миграция на новый VPS — 2026-12-28

## Итог

- **Новый основной VPS:** `103.85.115.104` (Helsinki, IHOR HOSTING / AS207569).
- **Новый VPN-домен:** `world.zvukoryata.ru` (A → `103.85.115.104`, NS `reg.ru`).
- **Роутер уже переключён** на `world.zvukoryata.ru:8444`; трафик к whitelist-сервисам идёт через
  новый VPS.
- **Вход по паролю на новом VPS отключён**, SSH только по ключу.
- **Старый VPS** `135.136.177.229` / `shopify.isergi.ru` пока остаётся онлайн как legacy/резерв;
  роутер его больше не использует. Старые контейнеры `amnezia-socks5proxy` и `mtproto-proxy`
  на новый сервер не переносились.

## Новый сервер: факты

| Параметр | Значение |
| --- | --- |
| IP | `103.85.115.104` |
| Провайдер | IHOR HOSTING LTD, AS207569 |
| Локация | Helsinki, Finland |
| Hostname | `world.isergi` |
| ОС | Ubuntu 22.04.1 LTS |
| CPU | 1 vCPU, Intel Broadwell |
| RAM | 969 MiB |
| Диск | 20 GiB, занято ~27% |
| Xray | 26.12.22 (`go1.27.5 linux/amd64`) |
| Certbot | 1.21.0 |
| Сертификат | Let's Encrypt `world.zvukoryata.ru`, до 2027-03-28 (issuer `YR1`) |
| UFW | inactive; iptables INPUT ACCEPT |
| Docker | не установлен |

SSH:

- ключ тот же, что и для роутера;
- `PasswordAuthentication no`;
- `KbdInteractiveAuthentication no`;
- `PermitRootLogin without-password` (root только по ключу);
- `PubkeyAuthentication yes`;
- исходный конфиг сохранён в `/etc/ssh/sshd_config.bak.20261228`;
- проверено: ключевой вход работает, попытка только с паролем возвращает
  `Permission denied (publickey)`.

## Что перенесено

- Xray 26.12.22 установлен на новый сервер.
- Конфиг Xray перенесён с сохранением:
  - VLESS UUID;
  - REALITY private key / short ID;
  - REALITY-входов 443 и 8443 (target `www.apple.com`);
  - WS-входа 8444 с path `/shopify`.
- Сертификат Let's Encrypt для `world.zvukoryata.ru` получен через HTTP-01; deploy-hook:
  `/usr/local/bin/xray-cert-deploy.sh` и
  `/etc/letsencrypt/renewal-hooks/deploy/xray-cert.sh`.
- Рабочие сертификаты: `/usr/local/etc/xray/world.zvukoryata.crt` и
  `/usr/local/etc/xray/world.zvukoryata.key` (root:xray, 0640).
- Бэкап конфига нового сервера: `/root/xray-config-world-20261228.json`.

UUID/REALITY-ключи **переиспользованы без ротации**. Старый сервер пока также их принимает.
Если старый сервер остаётся онлайн, его стоит выключить или позже ротировать UUID/REALITY-ключи.

## Что не перенесено

- `amnezia-socks5proxy` (порт 39288) — остался на старом VPS.
- `mtproto-proxy` (остановлен) — остался на старом VPS.
- Старый certbot/сертификат `shopify.isergi.ru` — остался на старом VPS.
- Docker и старые образы — на новом сервере не устанавливались/не переносились.

## Проверка

1. DNS `world.zvukoryata.ru` → `103.85.115.104`.
2. `world.zvukoryata.ru` резолвится с роутера в `103.85.115.104`.
3. Локальный sing-box-клиент через `world.zvukoryata.ru:8444` с настоящим сертификатом:
   YouTube, Facebook, ChatGPT, ipinfo — `200`; egress IP — `103.85.115.104`.
4. Роутер после переключения:
   - YouTube — `200`;
   - Facebook — `200`;
   - Instagram — `200`;
   - Pornhub — `200`;
   - ChatGPT — `200`;
   - `api.ipify.org` (не в whitelist) — домашний IP `5.228.83.174`.
5. SSH:
   - ключом на новый VPS — успешно;
   - только пароль — `Permission denied (publickey)`.
6. Xray config test — `Configuration OK`; сервис active; слушает 443, 8443, 8444.
7. `certbot.timer` активен; сертификат действителен.

Примечание: Xray 26.12.22 при старте предупреждает, что WebSocket-транспорт устарел и
рекомендует XHTTP H2/H3. Это не ошибка; текущий WS работает.

## Открытые вопросы

- Старый VPS `135.136.177.229` всё ещё онлайн; вход по паролю на нём **не отключался**.
  Нужно решение пользователя: выключить/удалить или сохранить как резерв.
- Если старый остаётся, желательно:
  - отключить на нём парольный SSH;
  - ротировать UUID/REALITY-ключи, чтобы старые учётные данные не действовали на новом;
  - решить судьбу старых контейнеров.
- На новом VPS UFW неактивен; менять это — только с согласия пользователя и после проверки
  ключевого доступа.
- Полный reboot нового VPS проверен 2026-12-28 08:27 UTC: SSH вернулся через ~20 с, Xray active,
  443/8443/8444 слушают, `certbot.timer` active, сертификат на месте, password auth `no`,
  трафик через роутер восстановился. Полный reboot роутера после миграции ещё не проверялся.
- Сертификат нового домена: `world.zvukoryata.ru`; A-запись не менять.
- Трансляция Quest → Chrome после миграции не перепроверялась. Мета-IP для WebRTC изменились:
  `stun.fbsbx.com` → `57.144.62.*`, вне текущих ручных диапазонов. Это открытый вопрос
  (`docs/09`).
