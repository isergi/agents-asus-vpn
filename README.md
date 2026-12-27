# ASUS RT-AX88U — VPN-администрирование

Репозиторий знаний для будущих агентов-системных администраторов этого роутера.
Он описывает живое состояние, доступы, принятые решения, операции и ограничения.

**Снимок состояния:** 2026-12-27, Москва (UTC+3).
Перед любым изменением сначала прочитай [`AGENTS.md`](AGENTS.md) и [`SECRETS.md`](SECRETS.md), затем проверь живое состояние: документация не заменяет проверку.

## Что настроено

- Роутер **ASUS RT-AX88U** с **Asuswrt-Merlin 3004.388.13_2**.
- На USB-флешке `ENTWARE` установлены Entware, `sing-box 1.14.11` и плагин **leetingo/sing-box-merlin 1.0.0**.
- Вспомогательный плагин `sbhelper` собран локально с патчем под Go 1.27.4 (см. [`patches/`](patches/)).
- На VPS `135.136.177.229` (Helsinki, Финляндия) работает **Xray 26.12.22**.
- Рабочий транспорт — **VLESS + WebSocket + TLS** на домене `shopify.isergi.ru:8444` с настоящим сертификатом Let's Encrypt.
- Через VPS идут только выбранные сервисы:
  - YouTube (rule-set `geosite-youtube`);
  - Facebook (rule-set `geosite-facebook`);
  - Oculus/Meta (rule-set `geosite-oculus` + локальный `meta-extra.json`);
  - Instagram (rule-set `geosite-instagram` + локальный `instagram-extra.json`);
  - Pornhub (rule-set `geosite-pornhub` + локальный `pornhub-extra.json`);
  - ChatGPT/OpenAI (rule-set `geosite-openai`);
  - дополнительные домены/IP из ручного белого списка.
- Всё остальное, включая российский трафик, идёт **напрямую**.
- Все LAN-устройства сейчас выбраны автоматически; новые устройства добавляются в течение минуты.
- VPN включён, плагин работает, firewall активен.
- Сейчас в ручном списке `/opt/share/singbox/whitelist.txt` три технических CIDR для WebRTC Meta
  (`157.240.205.0/24`, `31.13.72.0/24`, `57.144.222.0/24`); пользовательских доменов/IP нет.
  Подробности — в [`docs/09-casting-to-browser.md`](docs/09-casting-to-browser.md).

## Схема

```text
LAN 192.168.73.0/24
        │
        │  DNS + TCP TPROXY на роутере (sing-box)
        ▼
ASUS RT-AX88U ── VLESS + WS + TLS :8444 ──► VPS 135.136.177.229 (Xray)
   │                                                  │
   │ только whitelist                                └─► YouTube / Facebook / Meta / Oculus / Instagram / Pornhub / ChatGPT
   └─ всё остальное — direct (включая РФ)
```

Полное описание — в [`docs/01-architecture.md`](docs/01-architecture.md).

## Быстрый доступ

Ключ SSH (один для роутера и VPS; **не коммитить**):

```text
/Users/isergi/Documents/deepseek-harness/default-workspace/router-setup/keys/proxy_rsa
```

```bash
KEY=/Users/isergi/Documents/deepseek-harness/default-workspace/router-setup/keys/proxy_rsa
ROUTER=admin@192.168.73.1
VPS=root@135.136.177.229

ssh -i "$KEY" "$ROUTER"
ssh -i "$KEY" "$VPS"
```

- Веб-интерфейс роутера: `http://192.168.73.1` → **Tools → sing-box**.
- Пароль веб-интерфейса и root-пароль VPS в репозитории не хранятся; при необходимости их сообщает пользователь.
- Управление доступно только из домашней сети; наружу веб-интерфейс и SSH роутера не публикуются.

## Управление в одну строку

```bash
# Состояние и режим выбора устройств
ssh -i "$KEY" "$ROUTER" '/jffs/scripts/vpn status'

# Включить / выключить весь VPN
ssh -i "$KEY" "$ROUTER" '/jffs/scripts/vpn on'
ssh -i "$KEY" "$ROUTER" '/jffs/scripts/vpn off'

# Устройства: все автоматически / только выбранные вручную
ssh -i "$KEY" "$ROUTER" '/jffs/scripts/vpn all'
ssh -i "$KEY" "$ROUTER" '/jffs/scripts/vpn manual'

# Ручной белый список (домены и IP)
ssh -i "$KEY" "$ROUTER" '/jffs/scripts/vpn-whitelist list'
ssh -i "$KEY" "$ROUTER" '/jffs/scripts/vpn-whitelist add example.com'
ssh -i "$KEY" "$ROUTER" '/jffs/scripts/vpn-whitelist remove example.com'
```

Подробности — в [`docs/05-operations-runbook.md`](docs/05-operations-runbook.md).

## Важные факты и ограничения

- **443/TCP с домашнего Ростелекома до этого VPS режется.** Рабочий порт роутера — 8444.
  На VPS порты 443 и 8443 тоже слушают (REALITY), оставлены как резерв для других сетей.
- **REALITY и VLESS+TLS с домашнего канала нестабильны** — провайдер режет их после нескольких соединений.
  Стабильно работает только VLESS+WS+TLS через домен; реальный сертификат и совпадение SNI/IP важны.
- **VLESS+WS+TLS умеет передавать UDP** (проверено STUN-запросом через туннель). Плагин отдельно
  блокирует QUIC/HTTP3 через `block_quic`; это не то же самое, что запрет UDP.
  Прямой UDP до Meta/Google/Cloudflare с домашнего канала режется, поэтому WebRTC Meta
  маршрутизируется по IP-диапазонам (см. `docs/09`).
- **Трансляция Quest → Chrome пока не работает:** страница `horizon.meta.com/casting` показывает
  «Трансляция остановлена». Quest находится в сети (`192.168.73.23`, Meta MAC) и выбран в
  авторежиме. Диагностика и текущие шаги — [`docs/09-casting-to-browser.md`](docs/09-casting-to-browser.md).
- Текущие правила покрывают Oculus/Meta-сервисы, но не сторонние игровые серверы Quest.
- **Полный туннель для всего трафика не включать.** Режим маршрутизации должен оставаться `rule`, финальное правило — `direct`.
- **Поддомен `shopify.isergi.ru` занят под VPN** и не является веб-сайтом. A-запись должна оставаться на `135.136.177.229`.
  От неё зависят работа VPN и автопродление сертификата.
- **VPS слабая, но это не причина проблем.** 1 vCPU, 709 MiB RAM, диск занят на ~92%.
  CPU/память в норме; узкое место — фильтрация канала. Апгрейд не требуется, пока нет упора в скорость.
- **Старый SOCKS5-контейнер `amnezia-socks5proxy`** (порт 39288) и остановленный `mtproto-proxy` оставлены.
  Удаление — только после явного разрешения пользователя.
- Плагин и его веб-интерфейс частично на китайском. Вкладка **「配置管理」** может перезаписать конфиг;
  не используй её для управления белым списком.
- На VPS включена парольная аутентификация SSH, UFW неактивен. Это известные риски; изменения требуют согласования с пользователем,
  чтобы не потерять доступ.

## Локальные артефакты (вне репозитория)

- `/Users/isergi/Documents/deepseek-harness/default-workspace/router-setup/` — ключ, локальные
  конфиги, rule-set'ы, клон плагина, тестовые файлы.
- `/Users/isergi/Documents/deepseek-harness/default-workspace/router-setup/sing-box-merlin/` —
  исходники плагина, локально пропатчен `sbhelper/main.go`.
- `/Users/isergi/Documents/deepseek-harness/default-workspace/firmware/extracted/` — файл прошивки
  и контрольная сумма.
- Эти пути могут отсутствовать в другом окружении. Они не являются секретами целиком, но
  снимки конфигов/ключи в них — секретны.

## Документация

| Файл | Содержание |
| --- | --- |
| [`AGENTS.md`](AGENTS.md) | Обязательные правила для будущих агентов |
| [`SECRETS.md`](SECRETS.md) | Секреты, где они лежат и как с ними обращаться |
| [`docs/01-architecture.md`](docs/01-architecture.md) | Сеть, компоненты, поток трафика |
| [`docs/02-router.md`](docs/02-router.md) | Роутер, прошивка, Entware, плагин, скрипты |
| [`docs/03-vps.md`](docs/03-vps.md) | VPS, Xray, сертификаты, Docker, безопасность |
| [`docs/04-routing-and-whitelist.md`](docs/04-routing-and-whitelist.md) | Правила, DNS, устройства, белый список |
| [`docs/05-operations-runbook.md`](docs/05-operations-runbook.md) | Повседневные операции и восстановление |
| [`docs/06-troubleshooting.md`](docs/06-troubleshooting.md) | Диагностика и известные ошибки |
| [`docs/07-history-and-decisions.md`](docs/07-history-and-decisions.md) | История, тесты и принятые решения |
| [`docs/08-known-issues-and-next-steps.md`](docs/08-known-issues-and-next-steps.md) | Открытые вопросы и планы |
| [`docs/09-casting-to-browser.md`](docs/09-casting-to-browser.md) | Диагностика трансляции Quest → Chrome |
| [`scripts/`](scripts/) | Копии управляющих скриптов с роутера |
| [`rules/`](rules/) | Локальные rule-set'ы сервисов |
| [`templates/`](templates/) | Обезличенные шаблоны конфигов |
| [`patches/`](patches/) | Патч `sbhelper` для сборки под Go 1.27.4 |

## Что не делать без явного согласия пользователя

- Не менять A-запись `shopify.isergi.ru` и не переводить домен на другие NS.
- Не менять `route_mode` с `rule` на `global`/`direct`.
- Не загружать новый конфиг через `配置管理` без необходимости и без резервной копии.
- Не удалять `amnezia-socks5proxy` и остановленный `mtproto-proxy`.
- Не обновлять плагин/sing-box/Xray и прошивку роутера без плана отката.
- Не вынимать USB-флешку `ENTWARE`, не чистить `/jffs` и не трогать `/jffs/addons/singbox`.
- Не отключать парольный SSH и не включать firewall на VPS, пока не проверено, что ключевой доступ и все нужные порты сохранятся.
- Не запускать «шквал» тестовых соединений: это может спровоцировать DPI-фильтрацию.
- Не удалять из `whitelist.txt` диапазоны `157.240.205.0/24`, `31.13.72.0/24`,
  `57.144.222.0/24`, пока трансляция Quest → Chrome не заработает (или пока они не будут
  перенесены в отдельный rule-set и проверены).

## Открытые вопросы

Кратко (подробнее — в [`docs/08-known-issues-and-next-steps.md`](docs/08-known-issues-and-next-steps.md)):

- удалять ли оставшиеся контейнеры (SOCKS5 и `mtproto-proxy`);
- нужен ли доступ к 443 с домашнего интернета (потребует Cloudflare/CDN);
- нужен ли полный туннель для Quest;
- трансляция Quest → Chrome: добиться успешной трансляции и зафиксировать причину (WebRTC/STUN/TURN);
- проверить ChatGPT voice/WebRTC (LiveKit): текст и API уже доступны, голос не тестировался;
- нужны ли ограничения/исключения для российского трафика сверх финального `direct`;
- стоит ли включать более строгую защиту VPS (UFW, отключение парольного SSH);
- актуальный полный reboot-тест именно с WS+TLS-конфигурацией (механизм автозапуска проверялся ранее).
