# Секреты и чувствительные данные

**В этом репозитории секретов нет и быть не должно.** Шаблоны в [`templates/`](templates/) используют
плейсхолдеры вроде `<VLESS_UUID>`, `<REALITY_PRIVATE_KEY>`, `<REALITY_SHORT_ID>`.

## Что считается секретом

- приватный SSH-ключ `proxy_rsa` и любые другие приватные ключи;
- UUID VLESS;
- REALITY private key и short ID;
- приватные ключи TLS/Let's Encrypt;
- `api.secret` плагина sing-box (Clash API);
- пароли веб-интерфейса роутера и root/VPS;
- содержимое `/root/.ssh`, `/etc/letsencrypt/accounts`, контейнерные конфиги с паролями;
- локальные выгрузки с реальными UUID/ключами: `vps-client-link.txt`, `vps-xray-server.json`,
  `router-config-vpn.json`, `config.prev.json`, бэкапы Xray.

Публичные вещи (домен, IP, сертификат без ключа, публичные SSH-ключи, публичные rule-set'ы)
секретами не являются.

## Где лежат живые секреты

### SSH-доступ

- Ключ: `/Users/isergi/Documents/deepseek-harness/default-workspace/router-setup/keys/proxy_rsa`
  (права должны быть `0600`). Публичная часть — рядом, `.pub`.
- Один ключ используется для `admin@192.168.73.1`, нового VPS `root@103.85.115.104` и
  старого VPS `root@135.136.177.229` (legacy).
- На роутере и обоих VPS он добавлен в `authorized_keys` соответствующего пользователя.
- Парольные данные пользователь хранит сам; в репозитории их нет.

### Роутер

- `/opt/share/singbox/config.json` — текущий конфиг плагина; содержит UUID VLESS.
- `/opt/share/singbox/config.prev.json` — предыдущая версия; тоже может содержать UUID.
- `/opt/share/singbox/api.secret` — секрет локального Clash API плагина (права `0600`).
- `/opt/share/singbox/rules/` — rule-set'ы; секретов не содержат.
- `/jffs/addons/custom_settings.txt` — настройки и список клиентов; секретов доступа нет,
  но содержит MAC/IP домашних устройств (персональные данные).
- `/jffs/scripts/` — управляющие скрипты; секретов не содержат.

### Новый основной VPS `103.85.115.104`

- `/usr/local/etc/xray/config.json` — UUID и REALITY private key (владелец `root:xray`, режим `0640`).
- `/usr/local/etc/xray/world.zvukoryata.crt` — сертификат (публичный).
- `/usr/local/etc/xray/world.zvukoryata.key` — приватный ключ TLS (владелец `root:xray`, режим `0640`).
- `/etc/letsencrypt/live/world.zvukoryata.ru/` — live-сертификаты и приватный ключ.
- `/etc/letsencrypt/accounts/` — аккаунт ACME; чувствительно.
- `/root/xray-config-world-20261228.json` — бэкап конфига с теми же секретами.
- `/root/.ssh/authorized_keys` — публичные ключи, не секрет.
- `/etc/ssh/sshd_config.bak.20261228` — бэкап конфига SSH (не содержит ключей).

### Старый VPS `135.136.177.229` (legacy)

- `/usr/local/etc/xray/config.json` — те же UUID и REALITY private key.
- `/usr/local/etc/xray/shopify.crt` / `shopify.key` — старый сертификат `shopify.isergi.ru`.
- `/etc/letsencrypt/live/shopify.isergi.ru/` — старый live-сертификат и ключ.
- `/root/xray-config-8443.json.bak`, `/root/xray-config-before-final.json` — старые конфиги.
- Docker-контейнер `amnezia-socks5proxy` может иметь собственные учётные данные; считать секретом.
- Старый сервер пока принимает те же UUID/REALITY-ключи; вход по паролю на нём не отключался.

### Локальная рабочая область (вне репозитория)

- `/Users/isergi/Documents/deepseek-harness/default-workspace/router-setup/vps-client-link.txt`
  содержит UUID в ссылке.
- `/Users/isergi/Documents/deepseek-harness/default-workspace/router-setup/vps-xray-server.json`
  содержит REALITY private key.
- `router-config-vpn.json` содержит UUID; `keys/` — приватный ключ.
- `vps-xray-server-shopify.json.bak` — локальная копия старого конфига.
- Эти файлы не должны коммититься; `.gitignore` в корне их исключает.

## Как безопасно читать секреты

- Не печатай значения без необходимости и не вставляй их в чат/скриншоты/документацию.
- Читай через SSH на роутер/VPS, когда нужен конкретный параметр, например UUID для клиента.
- Для клиентских ссылок собирай их на месте или проси пользователя; не коммить готовую ссылку.
- Если нужно передать файл на роутер, используй `cat file | ssh ... 'cat > /path'`; на VPS можно
  использовать `scp`/`rsync`, но не оставляй там лишние копии.

## Если секрет попал в git

1. Немедленно сообщи пользователю.
2. Считай секрет скомпрометированным; для UUID/REALITY/SSH ключей/сертификатных ключей нужна
   ротация (UUID — заменить в Xray и на роутере; SSH — новый ключ; сертификат — перевыпуск).
3. Удали секрет из истории репозитория (`git filter-repo`/история) и запушь исправление.
4. Проверь, не попал ли он в GitHub-кэш/PR/логи.
5. Не ограничивайся простым удалением файла новым коммитом.

## Проверка перед коммитом

```bash
cd /Users/isergi/www/agents/asus-vpn
git diff --cached
grep -RInE 'BEGIN (RSA|OPENSSH|EC|PRIVATE) KEY|api\.secret|proxy_rsa|privateKey|"id"[[:space:]]*:[[:space:]]*"[0-9a-f-]{36}"' .
```

Если команда нашла реальные значения — не коммить. В шаблонах должны быть только плейсхолдеры.
