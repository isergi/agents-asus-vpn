# Шаблоны конфигурации

Файлы здесь **обезличены** и не готовы к прямой загрузке. Перед использованием подставь реальные
значения из живых конфигов; не коммить результат.

| Файл | Что это | Плейсхолдеры |
| --- | --- | --- |
| `router-config.json` | Конфиг плагина `sing-box` на роутере (сокращённо) | `<VLESS_UUID>` |
| `vps-xray-server.json` | Конфиг Xray на VPS | `<VLESS_UUID>`, `<REALITY_PRIVATE_KEY>`, `<REALITY_SHORT_ID>` |
| `router-override.json` | `override.json` плагина | — |
| `client-link.txt` | Пример VLESS-ссылки для клиента | `<VLESS_UUID>` |
| `manual-domains.json` | Пустой source rule-set для ручных доменов | — |
| `manual-ips.json` | Пустой source rule-set для ручных IP | — |
| `whitelist.txt` | Заголовок ручного списка | — |

## Где живые значения

- UUID: `/opt/share/singbox/config.json` на роутере и `/usr/local/etc/xray/config.json` на VPS.
- REALITY private key/short ID: `/usr/local/etc/xray/config.json` на VPS (и старые бэкапы в `/root`).
- Сервер/порт/SNI/путь: `world.zvukoryata.ru`, `8444`, `/shopify`.
- Сертификат: `/usr/local/etc/xray/world.zvukoryata.crt` / `.key`; live-файлы в
  `/etc/letsencrypt/live/world.zvukoryata.ru/`.

Не копируй живые значения в git. Реальные файлы в рабочей области и на хостах.
См. [`SECRETS.md`](../SECRETS.md).

## Замечания

- `manual-domains.json` и `manual-ips.json` — генерируемые файлы; шаблоны показывают пустую
  структуру. Управление — через `vpn-whitelist`.
- `router-config.json` — исходный конфиг плагина; runtime-конфиг дополняется `sbhelper`
  (sniff, hijack-dns, default_mark, Clash API, QUIC-блокировка, IPv6-стратегия).
- `client-link.txt` — только справочный формат; не публикуй реальную ссылку с UUID.
- Шаблоны соответствуют состоянию на 2026-12-28.
