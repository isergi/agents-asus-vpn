# Операционные процедуры

Все команды для роутера — через SSH; пароль/ключ не публикуй. Переменные для примеров:

```bash
KEY=/Users/isergi/Documents/deepseek-harness/default-workspace/router-setup/keys/proxy_rsa
ROUTER=admin@192.168.73.1
VPS=root@103.85.115.104
OLD_VPS=root@135.136.177.229   # legacy/резерв, не основной
```

## 1. Проверить состояние

```bash
ssh -i "$KEY" "$ROUTER" '/jffs/scripts/vpn status; \
  grep -E "enabled|running|firewall|last_error|pid" /tmp/var/wwwext/singbox/status.json'
ssh -i "$KEY" "$VPS" 'systemctl is-active xray; \
  /usr/local/bin/xray run -test -config /usr/local/etc/xray/config.json 2>&1 | tail -2'
```

Ожидаемо: `enabled=1`, `mode=all`, `running: true`, `firewall: true`, `last_error: ""`,
Xray `active`, конфиг `Configuration OK`.

Проверка сервисов (выбери 2–3 запроса, не запускай длинную серию, чтобы не провоцировать DPI):

```bash
curl -sS -o /dev/null -w 'youtube=%{http_code}\n' https://www.youtube.com/robots.txt
curl -sS -o /dev/null -w 'facebook=%{http_code}\n' https://www.facebook.com/
curl -sS -o /dev/null -w 'instagram=%{http_code}\n' https://www.instagram.com/robots.txt
curl -sS -o /dev/null -w 'pornhub=%{http_code}\n' https://www.pornhub.com/robots.txt
curl -sS -o /dev/null -w 'chatgpt=%{http_code}\n' https://chatgpt.com/robots.txt
curl -sS https://sidequestvr.com/cdn-cgi/trace | grep -E '^(ip|loc)='
curl -sS --max-time 10 https://api.ipify.org; echo
```

Последний должен вернуть домашний IP (не `103.85.115.104`).

## 2. Включить / выключить

```bash
ssh -i "$KEY" "$ROUTER" '/jffs/scripts/vpn on'
ssh -i "$KEY" "$ROUTER" '/jffs/scripts/vpn off'
```

В веб-интерфейсе: `Tools → sing-box` → **「启用代理」** → **「应用设置」**.
После `off` whitelist-сервисы пойдут напрямую. После `on` при активном флаге `all` список клиентов
синхронизируется заново.

## 3. Выбор устройств

- Все устройства + новые:
  ```bash
  ssh -i "$KEY" "$ROUTER" '/jffs/scripts/vpn all'
  ```
- Только выбранные:
  1. `ssh ... '/jffs/scripts/vpn manual'`
  2. `Tools → sing-box → 接管设备`
  3. Отметить нужные IP и MAC, нажать **「应用设置」**.
- Проверить:
  ```bash
  ssh -i "$KEY" "$ROUTER" '/jffs/scripts/vpn status'
  ```
- **Не правь устройства в UI, пока включён режим all** — cron перезапишет список.
- Автоскрипт смотрит только `192.168.73.0/24`. При смене подсети обнови `/jffs/scripts/vpn-autoclients.sh`.

## 4. Ручной белый список

```bash
ssh -i "$KEY" "$ROUTER" '/jffs/scripts/vpn-whitelist list'
ssh -i "$KEY" "$ROUTER" '/jffs/scripts/vpn-whitelist add example.com'
ssh -i "$KEY" "$ROUTER" '/jffs/scripts/vpn-whitelist add 1.2.3.4 1.2.3.0/24'
ssh -i "$KEY" "$ROUTER" '/jffs/scripts/vpn-whitelist remove example.com'
ssh -i "$KEY" "$ROUTER" '/jffs/scripts/vpn-whitelist reload'
```

Файл: `/opt/share/singbox/whitelist.txt`.
Скрипт перегенерирует `manual-domains.json`/`manual-ips.json` и перезапускает sing-box.
Если плагин выключен, список просто сохраняется без запуска.

Проверка механизма через `ipinfo.io`:

```bash
ssh -i "$KEY" "$ROUTER" '/jffs/scripts/vpn-whitelist add ipinfo.io'
curl -sS https://ipinfo.io/ip      # должен быть 103.85.115.104
ssh -i "$KEY" "$ROUTER" '/jffs/scripts/vpn-whitelist remove ipinfo.io'
curl -sS https://ipinfo.io/ip      # домашний IP
```

После теста в списке должны остаться только технические диапазоны Meta WebRTC
(`157.240.205.0/24`, `31.13.72.0/24`, `57.144.222.0/24`, см. `docs/09`), не удаляй их.

## 5. Изменить встроенный сервис

Это не делается через `whitelist.txt`. Нужно редактировать `router-config-vpn.json` и
rule-set'ы на роутере.

1. Снять копию текущего конфига:
   ```bash
   ssh -i "$KEY" "$ROUTER" 'cp /opt/share/singbox/config.json /opt/share/singbox/config.json.bak.$(date +%s)'
   ```
2. Внести изменение локально (шаблон — [`templates/router-config.json`](../templates/router-config.json),
   но UUID подставить из живого конфига; не коммитить реальный файл).
3. Проверить локально (если есть sing-box на Mac) и/или на роутере:
   ```bash
   cat local.json | ssh -i "$KEY" "$ROUTER" 'cat > /tmp/router-config.json'
   ssh -i "$KEY" "$ROUTER" '/jffs/addons/singbox/singbox.sh install-config /tmp/router-config.json'
   ```
4. Проверить `running: true`, `last_error: ""`, 2–3 сервиса.
5. Если плохо — вернуть бэкап тем же `install-config` и перезапустить.

Для добавления новых локальных rule-set'ов используй официальный `push.sh` плагина
(требует `jq`, `sha256sum`, `tar`) или аналогичную ручную доставку; файлы должны лежать в
`/opt/share/singbox/rules/`, путь в конфиге — `rules/<имя>`.

## 6. Перезагрузка роутера

```bash
ssh -i "$KEY" "$ROUTER" 'reboot'
```

После ребута:
1. Подождать 1–2 минуты.
2. Проверить `/opt`, `/tmp/opt`, `df -h /opt`.
3. Проверить плагин: `/jffs/scripts/vpn status`, `status.json`.
4. Проверить один сервис из whitelist и `api.ipify.org`.
5. Проверить `cru l | grep vpn_all_clients`.

Если USB не смонтировалась — смотреть `post-mount`, `dmesg`, метку `ENTWARE`.
Полный reboot-тест именно с текущей WS+TLS-конфигурацией ещё не проводился; желательно
сделать его в спокойное время по согласованию с пользователем.

## 7. VPS: перезапуск и обслуживание

```bash
ssh -i "$KEY" "$VPS" 'systemctl restart xray'
ssh -i "$KEY" "$VPS" 'systemctl restart xray && systemctl is-active xray'
ssh -i "$KEY" "$VPS" 'journalctl -u xray -n 100 --no-pager'
ssh -i "$KEY" "$VPS" 'reboot'
```

После ребута VPS проверить Xray и сертификат. Xray включён в автозапуск.

## 8. Сертификат

- Продление автоматическое: `certbot.timer` + deploy-hook.
- Проверить:
  ```bash
  ssh -i "$KEY" "$VPS" 'certbot certificates; systemctl list-timers --all | grep certbot'
  ```
- Продление `--standalone` использует порт 80. Перед ручным продлением убедись, что порт 80 свободен.
- Не удаляй A-запись `world.zvukoryata.ru` — иначе HTTP-01 не пройдёт.
- `certbot renew --dry-run` может ждать случайную задержку (минуты); не запускай его через короткий
  SSH-таймаут и не оставляй висеть в фоне.
- Если сертификат не продлился: проверить A-запись, порт 80, `/var/log/letsencrypt/letsencrypt.log`,
  затем выполнить продление и `systemctl restart xray`.

## 9. Обновление плагина/ядра

- Не делать без согласования.
- Исходники плагина: локальный клон `sing-box-merlin`, upstream commit `ecf7bd31...`.
- Перед сборкой применить [`patches/sbhelper-no-tzdata.patch`](../patches/sbhelper-no-tzdata.patch)
  (Go 1.27.4, см. [`patches/README.md`](../patches/README.md)).
- Сборка: `./build.sh`; установка — по `README.md` плагина (tar + `install.sh`) или обновление
  только `sing-box` через UI/установщик.
- После установки проверить, что не потеряны:
  - `post-mount`/`services-start` (наш cron и boot);
  - `/jffs/scripts/vpn*`;
  - `/jffs/configs/vpn-all-devices`;
  - конфиг и rule-set'ы;
  - запуск и проход трафика.
- Обновление ядра sing-box может потребовать проверки совместимости конфига.

## 10. Бэкапы и восстановление

### Роутер (на сам роутер, не в git)

```bash
ssh -i "$KEY" "$ROUTER" '
  mkdir -p /opt/share/singbox/backups
  tar -czf /opt/share/singbox/backups/singbox-$(date +%Y%m%d-%H%M).tar.gz \
    /opt/share/singbox/config.json /opt/share/singbox/override.json \
    /opt/share/singbox/rules /opt/share/singbox/whitelist.txt \
    /jffs/addons/singbox /jffs/scripts/vpn /jffs/scripts/vpn-autoclients.sh \
    /jffs/scripts/vpn-whitelist /jffs/scripts/services-start /jffs/scripts/post-mount \
    /jffs/addons/custom_settings.txt /jffs/configs/vpn-all-devices
'
```

### VPS

```bash
ssh -i "$KEY" "$VPS" '
  mkdir -p /root/backups
  tar -czf /root/backups/xray-$(date +%Y%m%d-%H%M).tar.gz \
    /usr/local/etc/xray /etc/letsencrypt /root/xray-config-world-20261228.json
'
```

Бэкапы содержат секреты. Хранить на защищённом носителе, не коммитить и не пересылать в чат.

### Восстановление

- Конфиг роутера: вернуть `config.json` и rule-set'ы, затем
  `/jffs/addons/singbox/singbox.sh install-config /opt/share/singbox/config.json`.
- VPS: вернуть `/usr/local/etc/xray/config.json`, проверить права `root:xray 0640`,
  `xray run -test`, `systemctl restart xray`.
- Сертификат: при утере live-файлов использовать `certbot certonly` после проверки DNS/порта 80.

## 11. Удаление старых компонентов

Только с явного разрешения пользователя:

- `amnezia-socks5proxy` (порт 39288) на старом VPS — проверить, нужен ли он; порт открыт наружу.
- `mtproto-proxy` (остановлен) — старый контейнер на старом VPS.
- REALITY-входы 443/8443 на новом VPS — если станут не нужны как резерв.
- старые образы/volumes Docker (на старом VPS).
- сам старый VPS `135.136.177.229` — выключение/удаление/ротация ключей.

Не удаляй их «за компанию» с выполнением другой задачи.

## 12. Безопасность VPS

Новый VPS: root только по ключу, `PasswordAuthentication no`, UFW неактивен.
Изменения (UFW, SSH, порты) — с согласия пользователя и с предварительной проверкой, что текущая
сессия и все нужные сервисы не потеряны. Не блокируй себя снаружи без запасного доступа.

Старый VPS `135.136.177.229` (legacy): по имеющимся данным, парольный SSH всё ещё разрешён;
на нём открыт порт 39288 (`amnezia-socks5proxy`). Решение о выключении/защите старого сервера —
за пользователем.

## 13. Если понадобится 443 с домашнего интернета

На старом VPS 443 был заблокирован Ростелекомом; на новом IP это отдельно не проверялось.
Вариант — Cloudflare/CDN:

1. Перевести зону `zvukoryata.ru` (или отдельный домен) на NS Cloudflare.
2. Настроить проксирование WS-эндпоинта; origin — новый VPS:8444 с TLS.
3. Проверить, что certbot-продление (HTTP-01) продолжает работать. Возможно, понадобится
   DNS-01 или Cloudflare origin certificate.
4. Переключить клиентский SNI/адрес и проверить стабильность.

Не начинать миграцию без согласования: она затрагивает DNS, сертификаты и доступность.

## 14. Трансляция Quest → Chrome

Статус открыт; полная диагностика — в [`09-casting-to-browser.md`](09-casting-to-browser.md).
Коротко:

- Quest в сети (`192.168.73.23`, Meta MAC), выбран в авторежиме.
- В ручном списке три технических CIDR Meta WebRTC: `157.240.205.0/24`,
  `31.13.72.0/24`, `57.144.222.0/24`. Не удалять до отдельного решения.
- Прямые STUN/TURN Meta с домашнего канала режутся; через туннель STUN работает.
- Успешная трансляция пока не подтверждена. Следующий шаг — повторить с тем же аккаунтом
  и `chrome://webrtc-internals`, проверить ICE/TURN.
