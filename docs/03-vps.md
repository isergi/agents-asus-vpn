# VPS

Снимок: 2026-12-27.

## Общие сведения

- IP: `135.136.177.229`.
- Провайдер: IHOR HOSTING LTD, AS207569; локация — Хельсинки, Финляндия.
- Hostname: `vds3017796.my-ihor.ru`.
- ОС: Ubuntu 24.04.4 LTS.
- Ресурсы: 1 vCPU (Xeon E5-2640 v4), 709 MiB RAM, диск 6.8 GiB.
- Диск на момент снимка занят на ~92% (свободно ~579 МиБ).
- Uptime на момент снимка: 35 дней; load average низкий.
- SSH: `root@135.136.177.229`, ключ из рабочей области.
- IPv6 на VPS есть, но роутер его не использует.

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
    сертификат `/usr/local/etc/xray/shopify.crt`, ключ `/usr/local/etc/xray/shopify.key`.
- Outbound один — `freedom`/direct.
- UUID, REALITY private key и short ID — секреты; в репозиторий не входят.
- 443/8443 сейчас не используются роутером (домашний провайдер их режет/фильтрует);
  оставлены как резерв для других сетей.
- Обезличенная схема: [`templates/vps-xray-server.json`](../templates/vps-xray-server.json).

## Домен и сертификат

- Домен: `shopify.isergi.ru`.
- A-запись: `135.136.177.229`.
- NS зоны `isergi.ru`: `ns1.reg.ru`, `ns2.reg.ru`; Cloudflare не используется.
- Сертификат: Let's Encrypt, issuer `CN = YE1`, subject `CN = shopify.isergi.ru`;
  действителен до **2027-03-27 12:35:59 UTC**.
- Certbot: 2.9.0; `certbot.timer` включён (проверка дважды в день).
- Тип проверки: `standalone` (HTTP-01), значит на момент продления порт 80 должен быть свободен.
- Установленные файлы:
  - live: `/etc/letsencrypt/live/shopify.isergi.ru/`;
  - рабочие копии: `/usr/local/etc/xray/shopify.crt` и `.key`.
- Deploy-hook:
  - `/usr/local/bin/xray-cert-deploy.sh` — копирует fullchain/key в `/usr/local/etc/xray/`
    с правами `0640 root:xray` и перезапускает `xray`;
  - копия в `/etc/letsencrypt/renewal-hooks/deploy/xray-cert.sh`.
- **Не удаляй A-запись** и не переводи DNS на Cloudflare без отдельного плана:
  продление HTTP-01 и работа VPN зависят от этого.
- Если понадобится 443 с домашнего интернета — рассматривать Cloudflare/CDN,
  но это отдельная миграция (NS, режим проксирования, проверка продления сертификата).
- Приватный ключ сертификата (`shopify.key`, `privkey.pem`) — секрет.

## Порты и контейнеры

- `22/tcp` — SSH.
- `80/tcp` — свободен, используется только на время HTTP-01.
- `443/tcp`, `8443/tcp` — Xray REALITY (резерв).
- `8444/tcp` — Xray VLESS+WS+TLS (рабочий).
- `39288/tcp` — Docker-контейнер `amnezia-socks5proxy` (старый, всё ещё запущен).
- `mtproto-proxy` (`telegrammessenger/proxy:latest`) — остановлен/Exited, оставлен.
- Контейнеры `amnezia-tproxy` и `amnezia-awg2`, их образы и volume были удалены
  (по согласованию с пользователем).
- `amnezia-socks5proxy` и `mtproto-proxy` **не удалять** без явного разрешения пользователя.
  У первого открытый порт 39288 наружу; его аутентификацию/назначение не проверяли.

## Безопасность (фактическое состояние)

- UFW: `inactive`.
- iptables: политика INPUT ACCEPT, FORWARD DROP; правила Docker присутствуют.
- `sshd`: `PermitRootLogin yes`, `PubkeyAuthentication yes`, `PasswordAuthentication yes`.
- Порт 39288 открыт на всех интерфейсах.
- В репозитории нет паролей; SSH-ключ пользователя лежит вне репозитория.
- Не отключай парольный SSH и не включай UFW, пока не проверено, что ключевой доступ и нужные
  порты Xray/Docker сохранены. Любая правка доступа — с согласия пользователя и с планом отката.
- Рекомендации на будущее (не выполнены): ограничить SSH ключами, закрыть ненужные порты,
  проверить/убрать старый SOCKS5, освободить место на диске.

## Бэкапы и откат

- Старые конфиги:
  - `/root/xray-config-8443.json.bak`;
  - `/root/xray-config-before-final.json`.
- Текущий конфиг: `/usr/local/etc/xray/config.json`.
- Бэкапы содержат секреты; не коммитить и не публиковать.
- Для отката: подменить конфиг, проверить `xray run -test`, `systemctl restart xray`.
- При проблемах со службой: `journalctl -u xray -n 100 --no-pager`.
- После перезагрузки VPS Xray должен подняться сам (сервис enabled). Проверить `systemctl is-active xray`.

## Про мощность

1 vCPU и 709 MiB RAM достаточно для текущей нагрузки: Xray/трафик не упираются в CPU/RAM.
Проблемы с обрывами вызваны фильтрацией домашнего канала, а не слабым VPS.
Апгрейд имеет смысл только при реальном упоре в скорость/большие загрузки, а не для обхода DPI.
Свободного места на диске мало (92%), это стоит учитывать при установке пакетов.
