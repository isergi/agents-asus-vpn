# Диагностика

## Порядок проверки

Не делай десятки тестов подряд: домашний провайдер может усилить фильтрацию. Сначала проверь
статус, потом сделай 1–3 запроса.

```bash
KEY=/Users/isergi/Documents/deepseek-harness/default-workspace/router-setup/keys/proxy_rsa
ROUTER=admin@192.168.73.1
VPS=root@103.85.115.104
OLD_VPS=root@135.136.177.229   # legacy

ssh -i "$KEY" "$ROUTER" '/jffs/scripts/vpn status; \
  grep -E "enabled|running|firewall|last_error|pid" /tmp/var/wwwext/singbox/status.json'

ssh -i "$KEY" "$VPS" 'systemctl is-active xray; \
  /usr/local/bin/xray run -test -config /usr/local/etc/xray/config.json 2>&1 | tail -2; \
  certbot certificates 2>/dev/null | grep -E "Certificate Name|Expiry"'
```

Ожидаемо: VPN `enabled=1`, `running=true`, `firewall=true`, `last_error=""`;
Xray `active`, `Configuration OK`; сертификат действителен.

## Быстрая таблица

| Симптом | Куда смотреть |
| --- | --- |
| YouTube/Facebook/Oculus/Instagram/Pornhub/ChatGPT/SideQuest не открываются | router status → Xray → cert → A-запись → DPI |
| Трансляция Quest → Chrome: «Трансляция остановлена» | WebRTC/STUN/TURN, IP-диапазоны Meta, аккаунт, Chrome; см. `docs/09` |
| Всё идёт напрямую | `route_mode`, `enabled`, выбранные устройства |
| Всё идёт через VPS | `route_mode` = global, не должно |
| Плагин не запущен | `last_error`, `/opt/share/singbox/singbox.log`, USB |
| Устройство не в VPN | режим `all`/`manual`, `singbox_clients`, ARP/DHCP |
| Ручной домен не работает | `vpn-whitelist`/reload, наличие rule-set'а, перезапуск |
| После перезагрузки нет VPN | `/opt`, post-mount, services-start, плагин |
| Сертификат не продлился | A-запись, порт 80, `/var/log/letsencrypt` |
| VPS SSH не отвечает | повторить; статус Xray через другой доступ/панель провайдера |
| Место на VPS кончилось | `df`, старые образы/логи; не удалять конфиги |

## Whitelisted-сайты не открываются

1. Проверь статус плагина и `last_error`.
2. Проверь `vpn on` (не выключен ли).
3. Проверь Xray и сертификат на VPS.
4. Проверь, что A-запись `world.zvukoryata.ru` указывает на `103.85.115.104`.
5. Проверь, что это домен действительно в whitelist'е:
   встроенные sets или `vpn-whitelist list`.
6. Сделай 1–2 теста. Если видишь `000`/timeout, а VPS и сертификат в порядке — вероятно, DPI.
7. Сравни с прямым сайтом (временно `vpn off`): если сайт не открывается и напрямую,
   проблема не в VPN.
8. Проверь логи Xray (`journalctl -u xray -n 100 --no-pager`) на `failed to read client hello`,
   `REALITY: processed invalid connection` и т. п.

**Не** переключай маршрут на 443 или глобальный режим как «быстрое лечение».
443 с домашнего канала заблокирован; глобальный режим нарушит требование «только whitelist».

## Плагин не работает

```bash
ssh -i "$KEY" "$ROUTER" 'grep -E "running|firewall|last_error" /tmp/var/wwwext/singbox/status.json; \
  tail -50 /opt/share/singbox/singbox.log; \
  tail -50 /opt/share/singbox/addon.log'
```

Частые причины:

- USB не смонтирована (`/opt` отсутствует или неверный `/tmp/opt`);
- повреждён/невалиден `config.json` после ручной правки;
- отсутствует один из локальных rule-set'ов (проверь `rules/`);
- конфликт портов или нехватка свободного места;
- после переустановки плагина потерялись наши блоки `post-mount`/`services-start` или cron.

Полезные команды:

```bash
ssh -i "$KEY" "$ROUTER" 'df -h /opt /jffs; ls -la /opt/share/singbox; \
  sh -n /jffs/scripts/vpn /jffs/scripts/vpn-autoclients.sh /jffs/scripts/vpn-whitelist; \
  cru l | grep -E "vpn_all_clients|singbox"'
```

Перезапуск через штатный скрипт:

```bash
ssh -i "$KEY" "$ROUTER" '/jffs/addons/singbox/singbox.sh restart'
```

## После перезагрузки роутера

- Подождать 1–2 минуты, проверить `/opt` и `df -h /opt`.
- Проверить `post-mount` и `services-start`.
- Проверить плагин и cron.
- Если USB не поднялась: смотреть `dmesg`, метку `ENTWARE`, `post-mount`; не форматировать
  и не чистить JFFS без бэкапа.

## Устройство не попадает в VPN

- Проверить `/jffs/scripts/vpn status`: `mode=all` или `manual`.
- В `all`: новое устройство должно появиться в течение минуты; проверь, что оно в
  `192.168.73.0/24` и есть в DHCP/ARP.
- В `manual`: добавить IP/MAC через `Tools → sing-box → 接管设备 → 应用设置`.
- В авторежиме правки UI перезаписываются cron'ом.
- Гостевая сеть/другая подсеть автоматически не покрывается.

## Ручной домен не работает

- `vpn-whitelist list` — есть ли запись.
- После ручного редактирования файла обязательно `vpn-whitelist reload`.
- Проверить, что плагин включён и перезапуск прошёл (`running: true`, `last_error: ""`).
- Проверить, что домен не является исключением/не входит в другой сервис.
- Помни: домен в ручном списке работает по suffix-правилу и только после перезапуска.
- Для IP-записей: IPv4/CIDR; IPv6 не поддерживается.

## Трансляция Quest → Chrome

Статус и полная диагностика — в [`09-casting-to-browser.md`](09-casting-to-browser.md).
Кратко:

- Quest в сети (`192.168.73.23`, Meta MAC), выбран в авторежиме.
- Первые попытки Chrome шли к STUN/TURN Meta напрямую и таймаутили; три диапазона Meta
  добавлены в ручной IP-список. STUN через туннель теперь отвечает, но трансляция ещё не
  подтверждена.
- Проверь один аккаунт Meta на шлеме и в браузере; нужна страница `chrome://webrtc-internals`
  для ICE-ошибок.
- Не удаляй `157.240.205.0/24`, `31.13.72.0/24`, `57.144.222.0/24` из белого списка.

## Сертификат и продление

```bash
ssh -i "$KEY" "$VPS" 'certbot certificates; \
  systemctl list-timers --all | grep certbot; \
  tail -30 /var/log/letsencrypt/letsencrypt.log'
```

Проверки:

- A-запись `world.zvukoryata.ru` → `103.85.115.104` (особенно после смены DNS).
- Порт 80 свободен (никакой веб-сервер не должен занимать его постоянно).
- Deploy-hook и файлы `/usr/local/etc/xray/world.zvukoryata.crt/.key` на месте.
- `certbot renew --dry-run` может спать случайную задержку; не вешай его в короткий SSH-сеанс.

Если продление сломалось, не переключай VPN на самоподписанный сертификат без необходимости:
сначала восстанови HTTP-01/DNS-01.

## VPS и Xray

```bash
ssh -i "$KEY" "$VPS" 'systemctl status xray; \
  journalctl -u xray -n 100 --no-pager; \
  ss -ltnp | grep -E ":443|:8443|:8444"; \
  docker ps -a; df -h'
```

- Если Xray не стартует — `xray run -test`; смотреть ошибки прав и конфига.
- Если конфиг менялся, проверь права: `root:xray 0640`.
- Новый VPS: диск занят на ~27%. Старый VPS: ~92% (legacy). Не устанавливай лишнее; чисти
  кэши/старые образы только после оценки риска.
- SSH-соединение изредка обрывается; повтори. Это не повод перезагружать VPS.

## Признаки фильтрации провайдера

- TCP-соединение устанавливается, но TLS ClientHello не доходит; в логах Xray
  `failed to read client hello` / `REALITY: processed invalid connection`.
- 443 до VPS с домашнего канала не проходит, 8444 — проходит.
- VLESS+REALITY и VLESS+TLS работают 2–4 соединения, потом сбрасываются.
- С самого VPS (loopback) тот же клиент работает стабильно 15/15.
- Помогает только смена транспорта на WS+TLS с доменом (уже сделано).

Если TSPU/DPI начнёт резать и WS+TLS:

1. Сделай 1–2 проверки, сохрани время и логи.
2. Не запускай массовые тесты.
3. Сообщи пользователю; следующий шаг — Cloudflare/CDN (см. runbook).
4. Не меняй домен/NS самостоятельно.

## Ошибки, которые уже встречались

- `scp` на роутер: `sh: /opt/libexec/sftp-server: not found` → использовать `cat | ssh`.
- Go 1.27.4: `package time/tzdata is not in std` → патч `sbhelper`.
- `sing-box` ругался на отсутствие `route.default_domain_resolver` → добавлен.
- Xray 26.12.22: `settings.vnext` удалён; старые примеры не подходят.
- Permission denied на TLS-ключ при Xray под user `xray` → `root:xray`, режим `0640`.
- `curl -k https://world.zvukoryata.ru` возвращает `400 Bad Request` от Akamai/Apple —
  это REALITY-фоллбэк, а не веб-сайт. Не использовать домен как сайт.
- `certbot renew --dry-run` может завершиться обрывом SSH из-за случайной задержки; сертификат
  при этом не портится. Проверять таймер и сертификат, а не держать долгий dry-run.

## Чего не делать

- Не загружать конфиг через UI `配置管理` без понимания последствий.
- Не менять `route_mode` на `global`/`direct` для «теста».
- Не редактировать `.srs`.
- Не удалять A-запись и не менять NS без плана.
- Не удалять старые контейнеры/REALITY-входы без разрешения.
- Не менять SSH/firewall VPS, пока не проверена возможность восстановления доступа.
- Не публиковать плагин/Xray-конфиги с UUID/ключами.
