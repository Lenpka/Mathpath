# Mathpath

Игра в духе Undertale, где противники — университетская математика, физика и химия.

Два разных пути:

- **Играть** — лаунчер скачивает последнюю сборку с GitHub Releases и сам обновляет её.
- **Добавлять** — проект GameMaker в этом репозитории. Новый бой пишется в `scripts/scr_my_fights/scr_my_fights.gml` и предлагается pull request'ом.

Репозиторий: https://github.com/Lenpka/Mathpath

## Играть (Windows)

1. Скачай [Mathpath-launcher.zip](https://github.com/Lenpka/Mathpath/releases/latest) из последнего релиза (или клонируй репозиторий).
2. Распакуй и запусти **Play-Mathpath.bat**. Откроется окно: PLAY, тетрадь справа, MULTIPLAYER пока только табличка «скоро».
3. **PLAY** или **START ADVENTURE** скачает игру в `%LOCALAPPDATA%\Mathpath\game` и запустит `Mathpath.exe`.
4. В следующий раз лаунчер снова спросит GitHub. Если тег релиза новый — скачает его. Если сети нет, запустит то, что уже стоит. Проценты справа берутся из `notebook_1.sav`, если тетрадь уже есть.

Пока релиза с файлом `Mathpath-windows.zip` нет, лаунчер так и напишет. Сборку делает автор из GameMaker, в репозиторий exe не кладётся.

## Выложить сборку

В GameMaker: **Build → Create Executable**, платформа Windows. Нужна папка, внутри которой лежит `Mathpath.exe`.

```powershell
powershell -ExecutionPolicy Bypass -File tools\publish-release.ps1 -ExportDir "C:\path\to\export" -Version 0.1.0
```

Скрипт собирает два архива в `dist\`:

| файл | зачем |
|---|---|
| `Mathpath-windows.zip` | сама игра. Имя фиксировано: лаунчер ищет именно его |
| `Mathpath-launcher.zip` | `Play-Mathpath.bat` для тех, кто не клонирует репозиторий |

Дальше нужен [GitHub CLI](https://cli.github.com/): `gh auth login`. Если `gh` уже вошёл в аккаунт, скрипт сам создаёт релиз `v0.1.0`. Без `gh` архивы остаются в `dist\`, их можно прикрепить вручную на странице Releases. Тег вида `v0.1.0`, черновики и pre-release лаунчер не подхватывает.

## Добавлять контент

Нужен [GameMaker](https://gamemaker.io/) (проект сохранён в IDE 2026). Клонируй репозиторий, открой `Mathpath.yyp`.

Бои, которые видны по **F1** в игре, живут в `scripts/scr_my_fights/scr_my_fights.gml`. Готовые рецепты атак: `plot`, `pen`, `math_attack`, `poly_attack`, `physics_attack`, `field_attack`, `wave_attack`, `orbital_attack`, `equilibrium_attack`. Как ими пользоваться — в `GUIDE_attacks.md`. Мир, диалоги и музыка — в `GUIDE_world.md`, `GUIDE_dialogue.md`, `GUIDE_music.md`.

Ветку с правкой открой pull request'ом в `main`. В описании достаточно: какой бой добавлен и что проверить в F1.

Адрес репозитория для лаунчера и для публикации один: `launcher/repo.txt`.
