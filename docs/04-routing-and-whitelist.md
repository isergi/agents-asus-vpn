# Маршрутизация, устройства и белый список

## Общий принцип

Через VPS идёт только то, что совпало с whitelist'ом. Всё остальное — `direct`.
Плагин на лету подмешивает в маршрут `action: sniff` и перехват DNS; в сохранённом
`config.json` этих служебных правил нет, их добавляет `sbhelper` при сборке runtime-конфига.

Состав whitelist'а:

1. Встроенные сервисы (rule-set'ы):
   - `youtube` — `geosite-youtube.srs`;
   - `facebook` — `geosite-facebook.srs`;
   - `oculus` — `geosite-oculus.srs`;
   - `instagram` — `geosite-instagram.srs`;
   - `instagram-extra` — локальный JSON с доп. доменами Instagram;
   - `pornhub` — `geosite-pornhub.srs`;
   - `pornhub-extra` — локальный JSON с доп. доменом Pornhub;
   - `openai` — `geosite-openai.srs` (ChatGPT/OpenAI);
   - `sidequest` — локальный JSON: `sidequestvr.com`, `sdq.st`, `altvr.app`, `bant.ing`,
     `worldspace.host`;
   - `meta-extra` — локальный JSON с доменами Meta/Oculus CDN.
2. Ручной список:
   - `manual-domains` — JSON, генерируется из `whitelist.txt`;
   - `manual-ips` — IPv4/CIDR, генерируется из `whitelist.txt`.
3. Всё, что не совпало, — `direct` (включая российский трафик).

Фактический маршрут (в сохранённом конфиге):

```json
{
  "ip_is_private": true,
  "outbound": "direct"
}
```

и

```json
{
  "rule_set": ["youtube", "facebook", "oculus", "meta-extra", "instagram", "instagram-extra", "pornhub", "pornhub-extra", "openai", "sidequest", "manual-domains", "manual-ips"],
  "outbound": "proxy"
}
```

Финал: `direct`.

DNS:

```json
{
  "rule_set": ["youtube", "facebook", "oculus", "meta-extra", "instagram", "instagram-extra", "pornhub", "pornhub-extra", "openai", "sidequest", "manual-domains"],
  "server": "remote"
}
```

Финал DNS: `local`.

`remote` — DoH `1.1.1.1` через proxy; `local` — `192.168.73.1`. IP-правила DNS не используют.

## Режимы плагина

- `route_mode = rule` — обязательный режим. Только он даёт «белый список».
- `route_mode = global` — весь трафик через VPS; **не включать**.
- `route_mode = direct` — плагин не проксирует; VPN фактически выключен для трафика.
- `block_quic = true` — QUIC/HTTP3 блокируется плагином. Это не запрет UDP: VLESS+WS+TLS умеет
  передавать UDP (проверено STUN через туннель); блокировка QUIC сделана отдельно.
- `ipv6_strategy = prefer_ipv4`, IPv6 на роутере выключен.

## Встроенные сервисы

| Rule-set | Файл | Источник |
| --- | --- | --- |
| YouTube | `rules/geosite-youtube.srs` | SagerNet `sing-geosite` |
| Facebook | `rules/geosite-facebook.srs` | SagerNet `sing-geosite` |
| Oculus | `rules/geosite-oculus.srs` | SagerNet `sing-geosite` |
| Instagram | `rules/geosite-instagram.srs` | SagerNet `sing-geosite` |
| Instagram extra | `rules/instagram-extra.json` | `instagram.net`, `instagramstatic-a.akamaihd.net` |
| Pornhub | `rules/geosite-pornhub.srs` | SagerNet `sing-geosite` |
| Pornhub extra | `rules/pornhub-extra.json` | `pornhub.net` |
| ChatGPT/OpenAI | `rules/geosite-openai.srs` | SagerNet `sing-geosite` |
| SideQuest | `rules/sidequest.json` | локальный список (5 доменов) |
| Meta-extra | `rules/meta-extra.json` | локальный список |

`meta-extra.json` содержит суффиксы:
`meta.com`, `meta.net`, `metacdn.net`, `metausercontent.com`, `meta.ai`,
`metaaiusercontent.com`, `oculuscdn.net`.

`instagram-extra.json`: `instagram.net`, `instagramstatic-a.akamaihd.net`.
`pornhub-extra.json`: `pornhub.net`.

Threads (`threads.net`) — отдельный сервис Meta и в набор Instagram не входит.
Если он нужен, добавь его отдельно (с согласованием).

`geosite-openai` — это ChatGPT/OpenAI: `chatgpt.com`, `openai.com`, `oaistatic.com`,
`oaiusercontent.com`, `chatgpt.livekit.cloud`, `sora.com` и др. Веб-интерфейс и API проверены
через роутер; голосовой/WebRTC-режим (LiveKit) отдельно не тестировался. Если голос не заработает,
может понадобиться IP-маршрутизация LiveKit по аналогии с Meta WebRTC (см. `docs/09`).

`.srs` — бинарные rule-set'ы. Не редактируй их вручную; для обновления скачай новые и проверь.
Бинарные файлы и локальные JSON продублированы в репозитории в [`rules/`](../rules/).
Сервисы не удаляются из встроенных наборов через ручной список: чтобы убрать Facebook, YouTube,
Instagram, Pornhub, ChatGPT или SideQuest целиком, нужно править `router-config.json` и
переустанавливать конфиг (с бэкапом).

## Ручной белый список

Хранилище: на роутере `/opt/share/singbox/whitelist.txt`.
Текущее состояние: три технических IP/CIDR для WebRTC Meta (см. `docs/09`):
`157.240.205.0/24`, `31.13.72.0/24`, `57.144.222.0/24`; пользовательских доменов/IP нет.

Формат:

```text
# комментарий
example.com
another.example.org
1.2.3.4
1.2.3.0/24
```

- Домен соответствует самому себе и всем поддоменам (`domain_suffix`).
- IPv4 без маски сохраняется как `/32`.
- IPv4/CIDR поддерживается; IPv6 не поддерживается (роутер IPv6 off).
- Комментарии — всё после `#` до конца строки.
- Строки с ошибками отклоняются; при ручном редактировании `reload` сообщит номер строки.
- Для доменов используется только suffix-сопоставление; «точное совпадение» не настраивается.

### Команды

```bash
/jffs/scripts/vpn-whitelist list
/jffs/scripts/vpn-whitelist add example.com
/jffs/scripts/vpn-whitelist add 1.2.3.4 1.2.3.0/24
/jffs/scripts/vpn-whitelist remove example.com
/jffs/scripts/vpn-whitelist reload
```

`vpn-whitelist` доступен как `/opt/bin/vpn-whitelist`. Каждое `add`/`remove`/`reload`
перегенерирует `manual-domains.json` и `manual-ips.json`, затем перезапускает sing-box,
если плагин включён. Возможен короткий разрыв соединений.

### Ручное редактирование файла

```bash
vi /opt/share/singbox/whitelist.txt
/jffs/scripts/vpn-whitelist reload
```

Не редактируй сгенерированные `rules/manual-domains.json` и `rules/manual-ips.json` вручную:
следующий `reload`/`add`/`remove` их перезапишет.

### Проверка

Безопасный способ убедиться, что механизм работает:

```bash
curl -sS https://ipinfo.io/ip                # домашний IP
/jffs/scripts/vpn-whitelist add ipinfo.io
curl -sS https://ipinfo.io/ip                # 103.85.115.104 (новый VPS)
/jffs/scripts/vpn-whitelist remove ipinfo.io
curl -sS https://ipinfo.io/ip                # снова домашний
```

Так уже проверялось; после теста список восстановлен (пуст).

## Устройства

### Авторежим всех устройств

Сейчас включён: `/jffs/configs/vpn-all-devices` существует, `singbox_clients` автоматически
заполняется IP и MAC из DHCP/ARP.

- Cron раз в минуту запускает `/jffs/scripts/vpn-autoclients.sh`.
- Скрипт берёт DHCP-leases и завершённые ARP-записи только для `192.168.73.0/24`.
- При изменении списка перезапускает sing-box.
- Новые устройства добавляются в течение минуты.
- В авторежиме любые ручные правки списка в UI будут перезаписаны.
- Гостевая сеть/другая подсеть в авторежим не попадут, пока скрипт не адаптирован.

### Выборочный режим

1. Выключить авторежим:
   ```bash
   /jffs/scripts/vpn manual
   ```
2. `Tools → sing-box → 接管设备`: снять/поставить галочки нужных IP и MAC.
3. Нажать **「应用设置」** (Apply).
4. Для возврата всех устройств: `/jffs/scripts/vpn all`.

В режиме `manual` новые устройства сами не добавляются. Если устройство есть в сети, но его нет
в списке — можно добавить его IP/MAC через поле ручного ввода в UI.

### Вкл/выкл

- `/jffs/scripts/vpn on` / `off` — глобальный переключатель плагина.
- В UI — переключатель **「启用代理」** + **「应用设置」**.
- Режим выбора устройств (`all`/`manual`) при `off` не меняется; при `on` восстанавливается.

## Ограничения

- **UDP через VLESS+WS+TLS работает** (проверено STUN через туннель). QUIC отдельно блокируется
  `block_quic`. Прямой UDP до части Meta/Google/Cloudflare IP режется провайдером; поэтому
  для WebRTC Meta используются IP-диапазоны в ручном списке (см. `docs/09`).
- **Quest**: текущие правила покрывают Oculus/Meta-домены; сторонние игровые серверы — нет.
  Трансляция Quest → Chrome пока не работает; диагностика — `docs/09`.
- **IP/CIDR**: в ручном списке сейчас три диапазона Meta WebRTC; механизм готов к добавлению
  пользовательских IP/CIDR. Не удаляй эти три диапазона без проверки трансляции.
- **Российский трафик**: встроенные сервисы могут включать домены с не-российской привязкой
  (например, youtube.ru), но общего правила «всё .ru через direct» нет; финальное правило и так direct.
- **Один outbound**: переключения между серверами/провайдерами в UI нет.
- **Нет автообновления geosite**; обновление — ручное.
- **Плагин не умеет per-service маршруты в UI**; ручной список — отдельный CLI.
- **Роутер сам себя** не проксирует (`singbox_self = 0`).
- **IPv6** отключён; IPv6-трафик не туннелируется.

## Если нужно добавить новый сервис

- Единичные домены/поддомены — ручной список.
- Много доменов и CDN — лучше отдельный source rule-set и одна строка в конфиге; согласуй с
  пользователем и протестируй. Не тащи в список широкие ASN/`.ru`.
- Если сервис уже есть в `geosite-youtube/facebook/oculus/instagram/pornhub/openai` или в
  локальном `sidequest`, добавлять его в ручной список не нужно.
- SideQuest: сторонние CDN/аналитика (Google, jsDelivr, Stripe, Hotjar, CookieYes, imgur и т.п.)
  в набор не входят; они идут по общим правилам.
