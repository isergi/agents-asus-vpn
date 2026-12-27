# Патч sbhelper

## Контекст

Плагин `leetingo/sing-box-merlin` собирает вспомогательный бинарник `sbhelper`.
В локальной копии (upstream commit `ecf7bd31bf81929cf7c811a33e3be39f5c39e36e`) при сборке
под Homebrew Go 1.27.4 возникла ошибка:

```text
package time/tzdata is not in std
```

Поэтому из `sbhelper/main.go` удалён импорт `_ "time/tzdata"`.
Роутер использует системную зону `/etc/localtime` → `/rom/usr/share/zoneinfo`.

Файл: [`sbhelper-no-tzdata.patch`](sbhelper-no-tzdata.patch).

## Применение

В локальном клоне плагина:

```bash
cd /Users/isergi/Documents/deepseek-harness/default-workspace/router-setup/sing-box-merlin
git apply /Users/isergi/www/agents/asus-vpn/patches/sbhelper-no-tzdata.patch
./build.sh
```

`build.sh` собирает `sbhelper` под `linux/arm64` без CGO:

```sh
CGO_ENABLED=0 GOOS=linux GOARCH=arm64 go build -trimpath -ldflags='-s -w' -o ../singbox/bin/sbhelper .
```

На Mac использовались локальные `GOCACHE`/`GOTMPDIR` (в рабочей области). После сборки
устанавливать бинарник штатным способом плагина; не подменять работающий `sbhelper` без теста.

## Когда пересматривать

- Если обновляется Go (версия исправлена/патч не нужен).
- Если обновляется плагин и меняется `sbhelper/main.go`.
- Если на роутере перестали корректно отображаться локальные времена/логи.

Патч не затрагивает сетевую логику, только импорт встроенной базы часовых поясов.
