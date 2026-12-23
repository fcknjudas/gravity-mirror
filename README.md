# Gravity Linux mirror (GitHub)

Публичное read-only зеркало официальных файлов **Gravity Linux 44 KDE
(20261213)** и установщика Gravity Installer 0.1.8, разложенных в GitHub
Releases, чтобы их можно было скачать дома без `cdn.gravitylinux.org`.

Зеркало не аффилировано с проектом Gravity Linux. Все артефакты — неизменённые
официальные файлы (только ZIP-образ разбит на части до 2 ГиБ из-за лимита
GitHub Release assets). Проект Gravity пока в альфе: делай бэкап Mac и читай
[инструкцию по установке](https://gravitylinux.org/docs/) и
[How We Keep Your Mac Safe](https://gravitylinux.org/docs/installer-safety/).

## Что внутри

| Файл | Размер | SHA-256 |
|---|---:|---|
| `gravity-44-kde-20261213T090621Z.zip` (собирается из 4 частей) | 6 061 144 823 Б | `059f599573799ff8c7464bdd83b73cf380557503774fc645f23cf6a406d3027d` |
| `gravity-44-kde-20261213T090621Z.zip.part-00` | 1 887 436 800 Б | `87422e089e595c57b112c8c27593d20e0d77f61dc1506db374d0c86abd2ca144` |
| `gravity-44-kde-20261213T090621Z.zip.part-01` | 1 887 436 800 Б | `aece7eac9748f818ef040da329093196da4c328d3de801c890fcc29f3429f46c` |
| `gravity-44-kde-20261213T090621Z.zip.part-02` | 1 887 436 800 Б | `73ac719796b325bd3e1ed906230a7668aa4bf847d7ba92db4dbc3315039849c7` |
| `gravity-44-kde-20261213T090621Z.zip.part-03` | 398 834 423 Б | `d1a4f95ca8e60c5136fb9323a7177c9bfb9c488611fbb77d4429a9f981eeebc3` |
| `installer-0.1.8.tar.gz` (Gravity Installer.app) | 2 098 975 Б | `696571c2b3202ab184c36c2be481c717764239d3d2568b6c313ccf005aeba017` |
| `installer_data.json` (каталог образов) | 4 666 Б | `15c14c85ef332c6cf800d99aa535e21e1db5703bbf8d2436c6dfa2bfd3517100` |
| `latest` | 6 Б | `76f81f64ece28d0bcfe39dd35f6d14f3c87fe000b77aee11561e18d1919f607e` |
| `m1n1.bin` (stage1 загрузчик) | 1 638 400 Б | `d3ad61ff03458cabd1928d1b249a3abefcedd888514c63b109f0aee47efd9cc9` |

Плюс оригинальные файлы контрольных сумм (`*.sha256`) и общий `SHA256SUMS`.
Машиночитаемое описание — в [`mirror.json`](mirror.json), источники и лицензии —
в [`NOTICE.md`](NOTICE.md).

Релиз: <https://github.com/fcknjudas/gravity-mirror/releases/tag/gravity-44-kde-20261213>

## Быстрая установка с зеркала (Apple Silicon Mac)

Нужен сам Mac с macOS (Apple Silicon, `arm64`), ~7 ГБ свободного места под
скачивание зеркала (пик ~6,3 ГБ: части проверяются и склеиваются по одной с
удалением) и интернет до `github.com`. Место под раздел Linux installer
потребует отдельно — ориентир из документации Gravity 100+ ГБ.

Одной командой в Терминале macOS:

```sh
curl -fsSL https://raw.githubusercontent.com/fcknjudas/gravity-mirror/main/install.sh | sh
```

GUI-вариант (best-effort): добавь `-s -- --gui` к `| sh`. Скрипт скачает свои
файлы в `~/gravity-mirror` (переопределяется `GRAVITY_MIRROR_DIR`), затем части
образа и установщик с GitHub Releases, проверит SHA-256, соберёт
`~/gravity-mirror/mirror` и запустит официальный установщик. Для повторного
запуска или ручного контроля можно клонировать репозиторий:

```sh
git clone https://github.com/fcknjudas/gravity-mirror.git
cd gravity-mirror
./scripts/install-macos.sh
```

Скрипт:

1. если локального зеркала ещё нет — скачает части и файлы из GitHub Releases
   и проверит все SHA-256 (`scripts/download.sh`);
2. распакует официальный `Gravity Installer.app` 0.1.8 из зеркала;
3. запустит его в текстовом режиме (TUI) с локальными источниками:

   ```sh
   gravity-installer --tui --no-auto-update \
     --catalog "$PWD/mirror/installer/installer_data.json" \
     --repository "$PWD/mirror"
   ```

   то есть **без обращения к `cdn.gravitylinux.org`** за образом, каталогом и
   stage1.

Дальше следуй шагам установщика: выбери диск и размер раздела, выбери
**KDE**, дождись установки и перезагрузки. Установщик спросит пароль
администратора macOS. Он не стирает macOS, а уменьшает её раздел через
`diskutil`, но это всё равно операция с диском — бэкап обязателен.

Если хочется графический интерфейс: `./scripts/install-macos.sh --gui`
(запускает тот же `Gravity Installer.app` через `open --args`; если GUI не
подхватит локальные пути — используй TUI).

### Скачать только образ / подготовить зеркало заранее

```sh
./scripts/download.sh            # создаст ./mirror, ~6,3 ГБ
# можно на Linux, затем скопировать папку mirror/ и репозиторий на Mac:
./scripts/install-macos.sh --mirror /path/to/mirror
```

`download.sh` умеет докачивать части (`curl -C -`) и проверяет SHA-256 каждой
части и собранного ZIP. Без `--keep-parts` части удаляются сразу после
склейки.

### Ручная проверка

```sh
shasum -a 256 -c SHA256SUMS        # в папке с ассетами релиза
# или для собранного зеркала:
shasum -a 256 mirror/os/gravity-44-kde-20261213T090621Z.zip
# ожидается 059f5995...d3027d
```

## После установки Gravity — MacDeck

Gravity — только база. Когда система загрузится, создай пользователя (uid
1000+), подключи сеть и в терминале Gravity поставь MacDeck:

```sh
git clone https://github.com/fcknjudas/macdeck.git
cd macdeck
sudo ./install.sh install
```

MacDeck превращает Gravity в Steam-консоль (FEX, gamescope, авто-логин в Big
Picture): <https://github.com/fcknjudas/macdeck>. Полный порядок действий —
в разделе [Installing Gravity Linux](https://github.com/fcknjudas/macdeck#installing-gravity-linux)
и в [docs/GRAVITY.md](https://github.com/fcknjudas/macdeck/blob/main/docs/GRAVITY.md).

## Ограничения

- Зеркалируется только **KDE-образ 20261213** и установщик **0.1.8**; GNOME,
  Sway и автообновление установщика (`latest.json`) не зеркалируются.
- `install-macos.sh` и `install.sh` проверены на уровне исходников установщика
  и логики скриптов, но **не запускались на реальном M4/Mac** — это
  альфа-инсталлятор Gravity. Если локальный запуск не сработает, официальный
  bootstrap остаётся запасным вариантом:
  `curl -fsSL https://install.gravitylinux.org | sh`.

## English (short)

Unofficial read-only mirror of the official Gravity Linux 44 KDE (20261213)
image split into 4 GitHub Release parts, plus Gravity Installer 0.1.8, catalog
and stage1. On Apple Silicon macOS, one command:

```sh
curl -fsSL https://raw.githubusercontent.com/fcknjudas/gravity-mirror/main/install.sh | sh
```

It downloads the scripts to `~/gravity-mirror`, verifies all SHA-256 hashes,
assembles the image, and runs the official installer with
`--catalog`/`--repository` pointing at the local mirror instead of
`cdn.gravitylinux.org`. Manual clone: `git clone
https://github.com/fcknjudas/gravity-mirror.git && cd gravity-mirror &&
./scripts/install-macos.sh`. After Gravity boots, install MacDeck:
<https://github.com/fcknjudas/macdeck>. See `NOTICE.md` for upstream attribution
and licenses. Not affiliated with Gravity Linux; alpha software, back up first.
