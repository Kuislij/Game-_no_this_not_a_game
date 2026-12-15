# Муршрут · Два кадра до рассвета для Mac

Промежуточная сборка команды. В одном приложении есть arm64 для Apple Silicon и x86_64 для Mac с процессорами Intel. Распакуйте ZIP через Finder. Перенесите распакованную папку в удобное место, откройте Murshrut.app и нажмите Enter. Подсказки есть в PLAY.txt. Папка audio с личными записями остаётся рядом с приложением.

Приложение использует локальную подпись ad hoc. Подписи Apple Developer ID и нотариального заверения Apple нет. macOS может запросить подтверждение или заблокировать первый запуск. Если вы проверили происхождение архива, используйте [инструкцию Apple для отдельного приложения](https://support.apple.com/ru-ru/102445). Настройки защиты для всей системы менять не требуется.

## Повторить сборку

В чистой копии ветки установите Godot 4.7.2 Standard и экспортные шаблоны 4.7.2. Команды для терминала Mac из корня проекта приведены для установки редактора в Applications.

~~~sh
godot=/Applications/Godot.app/Contents/MacOS/Godot
mkdir -p build/mac
git rev-parse --short=10 HEAD > memory/revision.txt
"$godot" --headless --import
"$godot" --headless --fixed-fps 30 --script res://tests/memory.gd
"$godot" --headless --export-release macOS build/mac/Murshrut.app
open build/mac/Murshrut.app
~~~

В GitHub Actions задача macOS Universal стартует из feature/city-memories при изменениях файлов сборки. Из чистой копии исходников она прогоняет сценарий без графического окна, проверяет архитектуры, подпись, запуск исполняемого файла без окна и целостность ZIP. Тесты не проверяют изображение и звук на пользовательском Mac. [Руководство Godot по экспорту](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_macos.html).
