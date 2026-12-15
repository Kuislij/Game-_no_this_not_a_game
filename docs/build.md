# Сборка «Муршрут. Два кадра до рассвета»

Рабочая ветка — [feature/city-memories](https://github.com/Kuislij/Game-_no_this_not_a_game/tree/feature/city-memories). Главная сцена — [memory/episode.tscn](../memory/episode.tscn). Содержимое промежуточного архива соответствует указанному коммиту. После следующих изменений в ветке изображения и модели могут отличаться.

## Готовые архивы

Для скачивания артефактов GitHub Actions войдите в GitHub. Если срок хранения истёк, используйте новый успешный запуск на нужной ветке или локальный экспорт.

### Windows x64

Откройте [Windows build](https://github.com/Kuislij/Game-_no_this_not_a_game/actions/workflows/windows.yml), проверьте ветку и коммит. В разделе **Artifacts** выберите `Murshrut-Windows-x64-<ревизия>`. Распакуйте архив целиком и запустите `Murshrut.exe`. Ресурсы PCK встроены в EXE. Оставьте остальные экспортированные файлы рядом с приложением.

[Процесс Windows](../.github/workflows/windows.yml) автоматически запускается при изменениях в `main`, за исключением правок только в документации. Чтобы собрать рабочую ветку при наличии прав на запуск, выберите **Run workflow → feature/city-memories**. Процесс на Ubuntu импортирует проект, запускает проверки и экспортирует Windows x64. После публикации архива отдельный шаг снимает галерею `Murshrut-Screens` через Mesa. Сам экспорт в Linux не проверяет работу EXE на Windows.

### macOS Universal

[Скачать ZIP для 9f832392d9](https://github.com/Kuislij/Game-_no_this_not_a_game/actions/runs/49525629687/artifacts/16871127313) · [Журнал сборки](https://github.com/Kuislij/Game-_no_this_not_a_game/actions/runs/49525629687) · [Исходники этой ревизии](https://github.com/Kuislij/Game-_no_this_not_a_game/tree/9f832392d901bd83253786583af13375e3313189)

Распакуйте ZIP через Finder и откройте `Murshrut.app`. В `COMMIT.txt` лежит полный идентификатор ревизии. Для исходного файла `Murshrut-macOS-Universal-9f832392d9.zip` контрольная сумма SHA-256 равна `65835b10b10da030d3f83adb8493c45669b881e0d61d198139c6a7b2d6eaaa4f`.

В исполняемом файле проверены обе архитектуры, `x86_64` и `arm64`. На Mac с процессором Intel прошли проверка маршрута и запуск экспортированного приложения без графического окна. Изображение, звук и запуск на Apple Silicon требуют отдельной проверки. Подпись приложения **ad hoc**, подписи Developer ID и нотариального заверения Apple нет. macOS может заблокировать первый запуск. См. [инструкцию для Mac](MAC.md) и [справку Apple](https://support.apple.com/ru-ru/102445).

[Процесс macOS](../.github/workflows/macos.yml) собирает Universal, проверяет архитектуры, локальную подпись и целостность ZIP. Для получения новой версии после изменений только в игре запустите его вручную на рабочей ветке. Автоматический запуск в ней зависит от списка путей в файле процесса.

## Проверка из исходников

Для работы с исходниками нужен [Godot 4.7.2 Standard](https://godotengine.org/download/archive/4.7.2-stable/). Для экспорта установите шаблоны 4.7.2 через **Editor → Manage Export Templates**. Blender нужен только для пересборки отдельных моделей. В проект включены готовые игровые ресурсы.

Запустите команды из корня проекта в PowerShell. Если Godot не добавлен в PATH, замените `godot` в первой строке полным путём к консольному исполняемому файлу.

```powershell
$Godot = "godot"
& $Godot --headless --import
if ($LASTEXITCODE) { throw "Ошибка импорта" }
& $Godot --headless --script res://tests/voice.gd
if ($LASTEXITCODE) { throw "Ошибка загрузки реплик" }
& $Godot --headless --fixed-fps 30 --script res://tests/memory.gd
if ($LASTEXITCODE) { throw "Ошибка прохождения" }
```

[Тест озвучки](../tests/voice.gd) читает OGG, WAV и отсутствующую запись. [Тест маршрута](../tests/memory.gd) ведёт кота от меню до альбома с реальной физикой, проверяет два возвращения в парк, шесть приземлений, две съёмки, паузу, блокнот и перезапуск. В конце успешного прогона ищите в журнале `Memory OK`. Без окна настоящие фотографии не создаются.

## Проверка с изображением

На машине с экраном повторите маршрут в 720p и 1080p. Эти команды рассчитаны на уже заданную переменную `$Godot`.

```powershell
& $Godot --windowed --borderless --resolution 1280x720 --fixed-fps 30 --script res://tests/memory.gd -- --screens
& $Godot --windowed --borderless --resolution 1920x1080 --fixed-fps 30 --script res://tests/memory.gd -- --screens --1080
```

Результаты появятся в `build/1280/` и `build/1920/`. Тест сверяет размер буфера и проверяет запись двух фотографий в подпапку `Murshrut`. Просмотрите `01-Opera.png` и `02-Arena.png` без подсказок и рамок видоискателя. Фиксированный шаг нужен для воспроизводимости. Для замера времени прохождения уберите `--fixed-fps 30` и добавьте `--realtime` после разделителя `--`.

[Галерея](../tests/gallery.gd) отдельно показывает заранее выбранные ракурсы. Команда `godot --windowed --resolution 1280x720 --script res://tests/gallery.gd` сохраняет их в `build/screens/`. Флаг `-- --docs` дополнительно обновляет снимки `docs/screens/dawn-*.webp`.

## Локальный экспорт Windows

После проверок используйте пресет **Windows Desktop** в **Project → Export** с выключенным **Export With Debug**. Из консоли в чистой копии ветки можно выполнить следующий блок. Первая строка записывает номер сборки в исключённый из Git файл `memory/revision.txt`. Для этого шага требуется клон с историей Git.

```powershell
git rev-parse --short=10 HEAD | Set-Content -Encoding ascii memory/revision.txt
if ($LASTEXITCODE) { throw "Не удалось получить ревизию" }
New-Item -ItemType Directory -Force -Path build/windows/audio/voice/ru
& $Godot --headless --export-release "Windows Desktop" build/windows/Murshrut.exe
if ($LASTEXITCODE) { throw "Ошибка экспорта" }
Copy-Item assets/OFL.txt build/windows/Nunito-OFL.txt
Copy-Item memory/fonts/*-OFL.txt build/windows/
Copy-Item docs/PLAY.txt,docs/VOICE.md,docs/ASSETS.md,docs/CAT.md,docs/OPERA.md,docs/ARENA.md build/windows/
Copy-Item docs/VOICE.md build/windows/audio/voice/ru/README.md
$source = "https://raw.githubusercontent.com/godotengine/godot/ed1daf0bf001b61586d9930840f2f1394092c079"
foreach ($file in "LICENSE.txt","COPYRIGHT.txt") {
    Invoke-WebRequest -Uri "$source/$file" -OutFile "build/windows/Godot-$file"
}
```

В архив включите всё содержимое папки `build/windows/` с [лицензиями и уведомлениями об авторах](ASSETS.md). Для локального экспорта приложения под macOS есть [отдельная инструкция](MAC.md).

## Перед демонстрацией

1. Распакуйте дистрибутив в новую папку на компьютере показа. Проверьте запуск без редактора, русский текст, звук и паузу.
2. Если есть собственные записи, добавьте их по [листу реплик](VOICE.md) в `audio/voice/ru/` рядом с `Murshrut.exe` или пакетом `Murshrut.app`. Без записей остаются субтитры.
3. [Пройдите маршрут](jam.md), сделайте оба снимка и сохраните их клавишей **S** из альбома. Кнопка «Открыть папку» покажет результат. При обычном запуске игры это подпапка с уникальным именем в системной папке `Изображения/Murshrut`.
