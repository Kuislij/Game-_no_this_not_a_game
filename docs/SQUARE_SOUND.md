# Площадь у Донбасс Оперы

У главного входа слышен разговор очереди, возле скамьи гул смещается к небольшой группе. Когда кот огибает угол, за окном начинает проступать настройка инструментов. Порывы ветра шевелят ткань. Шаги прохожих привязаны к касанию снега и звучат отдельно от лап кота.

## Источники и обработка

Автор полевых записей — [Joseph Sardin](https://josephsardin.fr/). Для всех шести записей [BigSoundBank указывает CC0](https://bigsoundbank.com/licenses.html). Ссылки ниже ведут к карточкам оригиналов с автором и лицензией.

| Файлы в `memory/opera/square_sound/` | Источники | Что изменено |
| --- | --- | --- |
| `foyer.ogg`, 29,5 с | [Outside Talks #2](https://bigsoundbank.com/outside-talks-2-s2969.html) | Три разных фрагмента уличной толпы с разным темпом, фильтр 152–1740 Гц, отражения от стен и плавная склейка. Исходные французские разговоры сведены в неразборчивый гул. |
| `boot1.ogg` … `boot6.ogg`, по 0,55 с | [Footstep in the Snow #2](https://bigsoundbank.com/footstep-in-the-snow-2-s2890.html), [Steps in the snow #3](https://bigsoundbank.com/steps-in-the-snow-3-s3363.html), [Synthetic Coat Rubbed](https://bigsoundbank.com/synthetic-coat-rubbed-s1104.html) | Шесть вариантов. Удар каблука с добавленным низким тоном, хруст снега под подошвой и короткий шорох пальто. |
| `draft.ogg`, 22 с | [Strong Wind #1](https://bigsoundbank.com/strong-wind-1-s0146.html), [Whistling of the Wind #2](https://bigsoundbank.com/whistling-of-the-wind-2-s0155.html), [Synthetic Coat Rubbed](https://bigsoundbank.com/synthetic-coat-rubbed-s1104.html) | Два разнесённых по стереопанораме отрезка ветра, дальний свист и четыре коротких взмаха ткани. |
| `tuning.ogg`, 27,5 с | [VS Chamber Orchestra 2 Community Edition](https://github.com/sgossner/VSCO-2-CE), [CC0 1.0](https://github.com/sgossner/VSCO-2-CE/blob/master/LICENSE) | Оригинальный фрагмент для площади. Ля скрипки, пиццикато, ответы виолончелей и арфы в ре мажоре. Свёрточная реверберация и фильтр 95–1060 Гц имитируют звук через стекло. |

Сэмплы VSCO записали Sam Gossner и Simon Dalzell, нарезку выполнил Elan Hickler / Soundemote. Список WAV, контрольные суммы SHA-256, партитура и алгоритм обработки находятся в [compose.py](../art/square_sound/compose.py). Для игры нужны только девять готовых Ogg Vorbis, 32 кГц. Ветер записан в стерео, остальные дорожки позиционируются в 3D из моно.

## Подключение

[Скрипт площади](../memory/opera/square_sound/square.gd) создаётся один раз как дочерний `Node` уличной сцены. Координаты передаются в мировом пространстве, время в секундах.

- `tick(dt, eye, cat, phase, gust, speaking)` принимает позицию камеры, лап кота, фазу `wide`, `climb` или `curtain`, силу ветра от 0 до 1 и флаг `voice.playing or subtitle != ""`. Во время реплик громкость площади плавно опускается до 24% (−12,4 дБ). В фазе `curtain` звук затихает за 1,45 с. Следующая фаза останавливает все дорожки.
- `step(at, strength)` вызывается на событии шага человека. У трёх диапазонов расстояния независимые ограничения частоты, поэтому шаг рядом с котом звучит даже после дальнего. Шесть проигрывателей берут разные варианты хруста, меняют высоту и панораму. Дальше 20 м звук не запускается.
- `hold(paused)` вызывается вместе с `sound.hold()` при паузе и открытии блокнота. Все дорожки используют общую шину Master, за клавишу M отвечает основной микшер игры. В режиме `--headless` узел не создаёт проигрыватели.

## Пересборка

Из корня репозитория в PowerShell с Python 3.13 и установленными `numpy`, `scipy`, `soundfile` запустите генератор.

```powershell
py -3.13 art/square_sound/compose.py
```

Команда сохраняет WAV вне проекта, по умолчанию в `$env:TEMP/murshrut-square`. Для уже полученных сэмплов VSCO используется также кэш основной партитуры. Путь можно изменить параметром `--cache`. Чтобы сравнить результат без изменения игровых файлов, укажите отдельный каталог `--out`. Перед записью проверяются хеши WAV, после кодирования проверяются длительность, пиковый и среднеквадратический уровни, стыки петель.

## Проверка в отдельном Godot 4.7.2

[Автотест](../art/square_sound/audition.gd) записывает 18 секунд ускоренного маршрута в отдельном проекте. Нужен оконный режим с `--audio-driver Dummy`. В PowerShell укажите путь к консольному Godot в `$env:GODOT` и выполните из корня игры следующие команды.

```powershell
$check = Join-Path $env:TEMP ("murshrut-audition-" + [guid]::NewGuid())
New-Item -ItemType Directory -Path "$check/memory/opera/square_sound", "$check/audio" | Out-Null
Copy-Item -Path memory/opera/square_sound/*.ogg, memory/opera/square_sound/square.gd -Destination "$check/memory/opera/square_sound"
Copy-Item -LiteralPath art/square_sound/audition.gd -Destination $check
foreach ($track in "winter", "wind", "step", "fabric") {
    Copy-Item -LiteralPath "audio/$track.ogg" -Destination "$check/audio"
}
@'
config_version=5
[application]
config/name="Opera exterior soundcheck"
[display]
window/size/viewport_width=480
window/size/viewport_height=270
[rendering]
renderer/rendering_method="gl_compatibility"
[audio]
driver/mix_rate=44100
'@ | Set-Content -LiteralPath "$check/project.godot" -Encoding utf8
& $env:GODOT --path $check --headless --import
if ($LASTEXITCODE -ne 0) { throw "Import failed" }
& $env:GODOT --path $check --windowed --audio-driver Dummy --max-fps 60 --quit-after 1500 --script res://audition.gd
Write-Output $check
```

В каталоге проверки остаются `square.f32` и `combined.f32` с улицей отдельно и с фоновой музыкой, ветром, шагом кота и занавесом. В обеих записях чередуются левый и правый каналы Float32 little-endian. Частоту дискретизации тест печатает перед записью.

Проверка 15 декабря 2026 года при 44,1 кГц дала пик −22,2 dBFS у площади и −11,6 dBFS у общего микса. Потерянных кадров нет, в середине паузы обе дорожки молчат. Проверены флаг отключения Master, позиция воспроизведения после паузы (расхождение 12 мс) и остановка при входе в зал. Событие реплики имитировалось флагом `speaking`, поэтому после записи настоящего голоса нужно отдельно прослушать фразу у окна вместе с окружением.
