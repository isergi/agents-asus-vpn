# Rule-set'ы сервисов

Копии файлов из `/opt/share/singbox/rules/` в снимке на 2026-12-27.

| Файл | Тип | Назначение |
| --- | --- | --- |
| `geosite-youtube.srs` | binary | Домены YouTube |
| `geosite-facebook.srs` | binary | Домены Facebook |
| `geosite-oculus.srs` | binary | Домены Oculus |
| `geosite-instagram.srs` | binary | Домены Instagram |
| `instagram-extra.json` | source | `instagram.net`, `instagramstatic-a.akamaihd.net` |
| `geosite-pornhub.srs` | binary | Домены Pornhub |
| `pornhub-extra.json` | source | `pornhub.net` |
| `geosite-openai.srs` | binary | ChatGPT/OpenAI и связанные сервисы |
| `sidequest.json` | source | SideQuest: `sidequestvr.com`, `sdq.st`, `altvr.app`, `bant.ing`, `worldspace.host` |
| `meta-extra.json` | source | Локальные Meta/Oculus-домены |

`.srs` — бинарные rule-set'ы из [SagerNet sing-geosite](https://github.com/SagerNet/sing-geosite)
(ветка `rule-set`). Они были загружены 2026-12-27. Автообновления нет.
`meta-extra.json` — локальный список, поддерживаемый вручную.

## Правила

- Не редактируй `.srs` как текст.
- Для обновления скачай новые файлы в локальную папку, проверь, что пути/формат совместимы,
  и доставь на роутер. Можно использовать `push.sh` из плагина или ручную доставку.
- После обновления: `sing-box check`/`install-config`, перезапуск, 1–2 теста.
- Ручные домены/IP **не** здесь: они в `templates/manual-*.json` и генерируются из
  `/opt/share/singbox/whitelist.txt` командой `vpn-whitelist`.
- Если убрать сервис целиком, нужно также убрать его rule-set из `router-config.json`
  (route и DNS), с бэкапом и проверкой.
- При добавлении сервиса с большим числом доменов лучше сделать отдельный rule-set,
  а не сотни строк ручного списка.

## Проверка

```bash
# На роутере
ls -la /opt/share/singbox/rules
/opt/share/singbox/bin/sing-box version
```

Ссылки на источники и историю обновлений смотри в основном [`README.md`](../README.md) и
[`docs/04-routing-and-whitelist.md`](../docs/04-routing-and-whitelist.md).
