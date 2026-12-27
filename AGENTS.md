# Инструкции для агента-системного администратора

Ты работаешь с VPN-конфигурацией роутера ASUS RT-AX88U и VPS. Репозиторий — каноническая
документация, но **живое состояние главнее записей**. Перед изменениями читай
[`README.md`](README.md), [`SECRETS.md`](SECRETS.md) и профильный документ в [`docs/`](docs/).

## Пользователь и цель

- Пользователь общается по-русски; отвечай по-русски.
- Цель: через VPS должны идти только явно выбранные сервисы/домены/IP.
  Российский и прочий трафик должен идти напрямую.
- Сейчас выбраны YouTube, Facebook, Oculus/Meta, Instagram, Pornhub и ChatGPT/OpenAI;
  все LAN-устройства — автоматически.
  В будущем пользователь может захотеть выборочные устройства.
- Пользователь одобрил прошивку Merlin, Entware, VLESS/REALITY, домен `shopify.isergi.ru` и
  удаление Amnezia VPN (`tproxy`/`awg2`). Не считай это разрешением на удаление
  `amnezia-socks5proxy` или `mtproto-proxy`.
- Пользователь ценит объяснения и предпочитает, чтобы результат был проверен.

## Доступ

Ключ (не коммитить, не пересылать содержимое):

```text
/Users/isergi/Documents/deepseek-harness/default-workspace/router-setup/keys/proxy_rsa
```

```bash
KEY=/Users/isergi/Documents/deepseek-harness/default-workspace/router-setup/keys/proxy_rsa
ssh -i "$KEY" admin@192.168.73.1        # роутер
ssh -i "$KEY" root@135.136.177.229      # VPS
```

- Веб-интерфейс роутера: `http://192.168.73.1` → Tools → sing-box.
- Пароли в репозитории отсутствуют. Если ключ недоступен, запроси его у пользователя.
- `scp` на роутер не работает (нет SFTP-сервера). Передавай файлы так:
  `cat file | ssh ... 'cat > /path'`.
- На роутере нет `python3`, `install`, `command`, `timeout`; это BusyBox-среда.
- Плагин/скрипты и данные лежат на USB (`ENTWARE`). Не вынимай её и не очищай `/jffs`.

## Текущий безопасный маршрут

- Роутер: `VLESS + WebSocket + TLS` → `shopify.isergi.ru:8444`, SNI тем же доменом,
  реальный сертификат, путь `/shopify`.
- 443/TCP с домашнего Ростелекома до этого VPS **не работает** — не переключай роутер на 443.
- REALITY/VLESS+TLS на 443/8443 тоже режутся DPI; они оставлены только как резерв для других сетей.
- Правила: route_mode = `rule`, финальное правило = `direct`. Не ставь `global`/`direct` в веб-интерфейсе.
- QUIC блокируется (`block_quic`), но VLESS+WS+TLS **умеет передавать UDP** — это проверено
  STUN-запросом через туннель. Не путать эти вещи и не писать обратное в документации.
- Ручной белый список: `/opt/share/singbox/whitelist.txt`, команда `/jffs/scripts/vpn-whitelist`.
  Не используй `配置管理` для управления списком и не редактируй `.srs`-файлы вручную.
- Встроенные сервисы — YouTube/Facebook/Oculus/Meta/Instagram/Pornhub/ChatGPT (geosite-openai).
  В ручном списке сейчас три технических CIDR для WebRTC Meta:
  `157.240.205.0/24`, `31.13.72.0/24`, `57.144.222.0/24`.
  Это сделано для трансляции Quest → Chrome; не удалять без проверки и переноса в service rule-set
  (см. [`docs/09-casting-to-browser.md`](docs/09-casting-to-browser.md)).
- **Трансляция Quest → Chrome пока не работает:** страница `horizon.meta.com/casting` показывает
  «Трансляция остановлена». Quest в сети (`192.168.73.23`, Meta MAC) и выбран. Статус,
  тесты и следующие шаги — в `docs/09`. Не считать вопрос закрытым.
- Chrome на Mac: AppleScript/System Events из этой среды дают `privilege violation (-10004)`;
  осматривать страницу можно через `screencapture`. Для WebRTC-диагностики просить пользователя
  открыть `chrome://webrtc-internals`.
- Режим устройств сейчас `all`; каждая минута cron добавляет новые DHCP/ARP-устройства из
  `192.168.73.0/24`. Автоматические правки перезапишут ручной выбор в веб-интерфейсе.

## Обязательные правила безопасности

1. **Никаких секретов в git.** Не копируй сюда ключи, UUID, REALITY private key, `api.secret`,
   сертификатные ключи и пароли. Шаблоны должны содержать `<VLESS_UUID>` и аналогичные плейсхолдеры.
   Прочитай [`SECRETS.md`](SECRETS.md).
2. Не делай изменений «наугад»: сначала сними статус, затем бэкап, затем тест, затем изменение.
3. После изменения конфигурации проверь `sing-box`/Xray и реальный проход трафика. Не оставляй
   пользователя с полуприменённой конфигурацией.
4. Не запускай лавину соединений для проверки: это может спровоцировать DPI. Достаточно 1–3 проверок.
5. Перед перезагрузкой роутера или VPS предупреди пользователя, если он не просил об этом явно.
6. Не отключай парольный SSH и не включай UFW, пока не проверишь, что ключевой доступ и нужные порты
   сохранятся. Сейчас на VPS `PasswordAuthentication yes`, `PermitRootLogin yes`, UFW inactive.
7. Не обновляй плагин, sing-box, Xray или прошивку роутера без плана отката.
8. Опасные/невозвратные действия — только с явного согласия пользователя:
   - изменение A-записи или NS домена;
   - удаление `amnezia-socks5proxy`, `mtproto-proxy`;
   - смена VPS/провайдера;
   - удаление старых REALITY-входов 443/8443;
   - очистка USB/JFFS;
   - ужесточение SSH/firewall.
9. VPS-диск занят на ~92%. Не ставь тяжёлые пакеты и не раздувай логи без необходимости.

## Перед изменением: минимальный чек-лист

```bash
# Роутер
ssh -i "$KEY" admin@192.168.73.1 '/jffs/scripts/vpn status; grep -E "running|firewall|last_error" /tmp/var/wwwext/singbox/status.json'
# VPS
ssh -i "$KEY" root@135.136.177.229 'systemctl is-active xray; xray run -test -config /usr/local/etc/xray/config.json; certbot certificates | grep -E "Certificate Name|Expiry"'
```

Затем:
1. Скопируй текущие файлы в бэкап на самом хосте (не в репозиторий, если там секреты).
2. Внеси изменение в локальную копию/шаблон, проверь синтаксис.
3. Примени штатным способом:
   - конфиг роутера: `/jffs/addons/singbox/singbox.sh install-config /tmp/router-config.json`;
   - Xray: `/usr/local/bin/xray run -test -config /usr/local/etc/xray/config.json` и
     `systemctl restart xray`;
   - плагин/скрипты: только после проверки.
4. Проверь статус и один-два сервиса из белого списка.
5. Обнови документацию и шаблоны в репозитории, если структура/пути/порты изменились.
6. Закоммить и запушь в `main`.

## Шпаргалка команд

```bash
# Роутер: включение, выключение, режим устройств
/jffs/scripts/vpn status
/jffs/scripts/vpn on
/jffs/scripts/vpn off
/jffs/scripts/vpn all       # авто: все устройства + новые
/jffs/scripts/vpn manual    # выключить авто; выбор в Tools → sing-box → 接管设备

# Ручной белый список
/jffs/scripts/vpn-whitelist list
/jffs/scripts/vpn-whitelist add example.com
/jffs/scripts/vpn-whitelist add 1.2.3.4 1.2.3.0/24
/jffs/scripts/vpn-whitelist remove example.com
/jffs/scripts/vpn-whitelist reload

# VPS
systemctl status xray
journalctl -u xray -n 100 --no-pager
certbot certificates
systemctl list-timers --all | grep certbot
docker ps -a
```

Проверка через роутер (не чаще пары запросов подряд):

```bash
curl -sS -o /dev/null -w '%{http_code}\n' https://www.youtube.com/robots.txt
curl -sS -o /dev/null -w '%{http_code}\n' https://www.facebook.com/
curl -sS -o /dev/null -w '%{http_code}\n' https://chatgpt.com/robots.txt
curl -sS --max-time 15 https://api.ipify.org   # должно вернуть домашний IP, не VPS
```

Безопасный тест белого списка: временно добавить `ipinfo.io`, проверить, что `https://ipinfo.io/ip`
возвращает `135.136.177.229`, затем удалить и убедиться, что вернулся домашний IP.

## Если пользователь просит добавить сервис

1. Если это отдельные домены — используй ручной список. Помни: `domain_suffix` покрывает поддомены.
2. Для сложного сервиса с множеством доменов/IP лучше сделать отдельный rule-set, а не десятки
   строк в ручном списке. Согласуй с пользователем.
3. Не добавляй широкие диапазоны (`*.ru`, ASN целиком, Google ASN) без явного запроса:
   это нарушит требование «российский трафик напрямую».
4. Если нужно **убрать** встроенный сервис (Facebook/YouTube/Oculus/Instagram/Pornhub/ChatGPT)
   или исключить домен из него,
   это правка `router-config-vpn.json`/rule-set, а не ручной список. Сделай бэкап и переустанови конфиг.

## Известные особенности, которые легко забыть

- Поддомен `shopify.isergi.ru` — VPN-эндпоинт, не веб-сайт. Его A-запись нужна для VPN и продления сертификата.
- Сертификат Let's Encrypt продлевается через `certbot.timer` и deploy-hook:
  `/etc/letsencrypt/renewal-hooks/deploy/xray-cert.sh`. Для продления порт 80 должен быть свободен,
  A-запись должна указывать на VPS.
- Cloudflare не настроен. Если пользователь попросит 443 с домашнего интернета, нужно планировать
  перевод домена на Cloudflare; это затронет продление сертификата и схему подключения.
- VPS слабая (1 vCPU, 709 MiB RAM), но при проблемах с обрывами дело не в мощности.
- `vpn-whitelist` при изменении перезапускает sing-box; возможен короткий разрыв соединений.
- Автоматический cron работает только при наличии `/jffs/configs/vpn-all-devices`.
- Проверка `vpn status` выводит длинный список клиентов; не пугайся его размера.
- Текущая полная перезагрузка роутера именно с WS+TLS-конфигурацией не выполнялась;
  механизм автозапуска (post-mount/services-start) проверялся ранее. Это открытый пункт.

## Документация и коммиты

- После значимых изменений обновляй соответствующий файл в [`docs/`](docs/) и, если менялись
  структуры конфигов, [`templates/`](templates/). Для трансляции используй
  [`docs/09-casting-to-browser.md`](docs/09-casting-to-browser.md).
- Копии скриптов в [`scripts/`](scripts/) должны соответствовать живым `/jffs/scripts/*`.
- Коммиты — в `main`; пиши понятное сообщение. Не коммить мусор, логи и секреты.
- Репозиторий — не замена живому состоянию. Если документация расходится с роутером/VPS, сначала
  проверь ручным чтением, потом обнови документацию.
