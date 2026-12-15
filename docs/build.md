# Сборка «Муршрута» для Windows x64

## Запуск готовой игры

Откройте раздел **Actions** проекта и выберите нужный запуск **Windows build**. В блоке **Artifacts** скачайте **Murshrut-Windows-x64**, распакуйте весь архив и запустите `Murshrut.exe`. Для скачивания артефактов войдите в GitHub. Для игры интернет и установленный Godot не нужны.

**Murshrut-Screens** содержит отдельные PNG из игры. Их создаёт Godot с программным рендерингом Mesa под Linux. Кадры помогают проверять оформление. Перед показом запустите сборку на самом компьютере организаторов и проверьте звук.

Сборка запускается при обновлении игры в `main` и вручную через **Run workflow**. Изменения только в документации пропускаются. Сначала проходит автоматический тест маршрута, затем сохраняется архив с игрой, после него создаются снимки. Если ошибка возникла только на этапе снимков, архив с игрой уже доступен.

## Локальный экспорт

1. Установите [Godot 4.7.2 Standard](https://godotengine.org/download/archive/4.7.2-stable/) и соответствующие **Export templates** через **Editor → Manage Export Templates**.
2. Импортируйте `project.godot` и создайте папку `build/windows` в корне проекта.
3. Откройте **Project → Export → Windows Desktop → Export Project**. Отключите **Export With Debug** и сохраните `build/windows/Murshrut.exe`. Ресурсы PCK встроены в EXE.
4. Для распространения оставьте рядом все экспортированные DLL. Скопируйте туда `assets/OFL.txt` для Nunito, [лицензию Godot](https://github.com/godotengine/godot/blob/4.7.2-stable/LICENSE.txt) и [уведомления о сторонних компонентах](https://github.com/godotengine/godot/blob/4.7.2-stable/COPYRIGHT.txt). В GitHub Actions эти файлы добавляются автоматически.

Те же проверки и экспорт в PowerShell из корня проекта, если команда `godot` доступна в PATH и шаблоны уже установлены.

```powershell
New-Item -ItemType Directory -Force build/windows
godot --headless --import
if ($LASTEXITCODE) { throw "Ошибка импорта" }
godot --headless --script res://tests/smoke.gd
if ($LASTEXITCODE) { throw "Ошибка прохождения" }
godot --headless --export-release "Windows Desktop" build/windows/Murshrut.exe
if ($LASTEXITCODE) { throw "Ошибка экспорта" }
```
