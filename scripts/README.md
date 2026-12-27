# Скрипты роутера

Копии живых скриптов из `/jffs/scripts/`. Источник истины — роутер; после изменения на роутере
обновляй копию здесь и наоборот.

| Файл | Назначение |
| --- | --- |
| `vpn` | Управление плагином: `on`, `off`, `all`, `manual`, `status` |
| `vpn-autoclients.sh` | Автосинхронизация всех LAN-устройств (cron раз в минуту) |
| `vpn-whitelist` | Ручной белый список доменов/IP |

Все три — POSIX `/bin/sh` под BusyBox. Не используй Bash-измы.

## Поведение

### `vpn`

- `on` — включает `singbox_enable=1`, перезапускает плагин, при флаге all запускает автоскрипт.
- `off` — выключает `singbox_enable=0`, перезапускает плагин.
- `all` — создаёт `/jffs/configs/vpn-all-devices`, запускает `vpn-autoclients.sh`.
- `manual` — удаляет флаг; текущий список клиентов сохраняется.
- `status` — печатает `enabled`, `mode`, `clients`.

### `vpn-autoclients.sh`

- Работает только при наличии `/jffs/configs/vpn-all-devices`.
- Читает DHCP-leases и `/proc/net/arp`, фильтрует `192.168.73.0/24`.
- Пишет `singbox_clients` в `/jffs/addons/custom_settings.txt`.
- Перезапускает sing-box, только если плагин включён и список изменился.

### `vpn-whitelist`

- Хранит записи в `/opt/share/singbox/whitelist.txt`.
- Генерирует `/opt/share/singbox/rules/manual-domains.json` и `manual-ips.json`.
- `add`/`remove`/`reload` перезапускают sing-box.
- Домены — suffix-правила (включая поддомены); IP — IPv4/CIDR; IPv6 не поддерживается.
- Не редактируй сгенерированные JSON-файлы вручную.

## Синхронизация с роутером

```bash
KEY=/Users/isergi/Documents/deepseek-harness/default-workspace/router-setup/keys/proxy_rsa
ROUTER=admin@192.168.73.1

cat scripts/vpn-whitelist | ssh -i "$KEY" "$ROUTER" 'cat > /jffs/scripts/vpn-whitelist'

ssh -i "$KEY" "$ROUTER" 'chmod 0755 /jffs/scripts/vpn /jffs/scripts/vpn-autoclients.sh /jffs/scripts/vpn-whitelist; \
  ln -sfn /jffs/scripts/vpn /opt/bin/vpn; \
  ln -sfn /jffs/scripts/vpn-whitelist /opt/bin/vpn-whitelist'
```

Перед установкой проверь `sh -n`. После установки — `vpn status` и тест.

## Секреты

Скрипты не содержат секретов. Они читают настройки с роутера. Не добавляй сюда UUID/ключи.
