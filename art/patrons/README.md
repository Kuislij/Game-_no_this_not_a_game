# Прохожие у Донбасс Оперы

## Модели и лицензии

В файле `memory/opera/patrons/people.glb` шесть вариантов прохожих. Для каждого скелета из 16 костей есть полная сетка Person и облегчённая Distant. За 8 м от камеры движок переключает персонажа на облегчённую сетку, при приближении до 6,75 м возвращает полную. Игровая модель использует один материал и один меш. Одежду, шапки, варежки, сумки, аксессуары, радужки глаз и зрачки строит `people.py`. Лекала ботинок из `shoes.py` общие с ближней группой. В скрипте также заданы цвета, румянец, щетина, складки, швы и веса костей. Две текстурные развёртки хранят группу материала с коэффициентом моргания и локальные координаты текстиля. Базовые цвета записаны в атрибут `Pigment`.

* Лица и мимика используют фрагменты [HM08 и морфы MPFB](https://github.com/makehumancommunity/mpfb2/tree/232321450cb8f1090efb30dd70465c6749dc94d6/src/mpfb/data). Авторы исходных данных — Data Collection AB, Joel Palmius и Jonas Hauquier, 2020 г. [Лицензия на ассеты CC0 1.0](https://github.com/makehumancommunity/mpfb2/blob/232321450cb8f1090efb30dd70465c6749dc94d6/LICENSE.ASSETS.md).
* Из [системного комплекта MakeHuman](https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html), автор makehuman_system, [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/legalcode.en), взяты модели причёсок braid01, short04, bob02, short01, ponytail01, глаз low-poly, бровей eyebrow001 и eyebrow006, зубов teeth_base и образцы цвета кожи young_caucasian_female, young_caucasian_male, middleage_caucasian_male. В игровой файл попадают только нужные фрагменты геометрии и выборки цвета.

## Пересборка

Готовый GLB уже входит в проект. Для изменения исходных моделей потребуются Python 3 с пакетом `requests` и Blender 4.5 с включённым экспортёром glTF. Из корня проекта в PowerShell можно выполнить следующие команды.

```powershell
py -3.13 art/stands/mh_assets.py
blender --background --factory-startup -noaudio -t 3 --python-exit-code 1 --python art/patrons/people.py
blender --background --factory-startup -noaudio -t 3 --python-exit-code 1 --python art/patrons/tailor.py
godot --headless --audio-driver Dummy --path . --import
godot --headless --audio-driver Dummy --path . --script res://art/patrons/check.gd
godot --headless --audio-driver Dummy --path . --script res://tests/footwear.gd
godot --headless --audio-driver Dummy --path . --fixed-fps 30 --script res://tests/forecourt.gd
```

Первая команда скачивает общие для стадиона и площади исходные данные в `build/arena/mh`. Blender пишет обе рабочие сцены в `build/wardrobe` и обновляет игровые GLB. В сцене `people.blend` две сетки каждой фигуры совмещены, для правки скрывайте вторую. При повторном экспорте из Blender важно оставить активными цвета вершин и обе UV-карты. `check.gd` проверяет походку по дуге, пять поз, заслонение кота и смену сеток. `footwear.gd` измеряет контакт настоящей подошвы со снегом и положение предметов в кистях. `forecourt.gd` проверяет уступающего прохожего и маршрут между ботинками.

## Восемь ближних зрителей

Внутри площади используются те же исходные данные MakeHuman, что и у дальних групп. Восемь версий одежды для героев 37, 39, 42, 44, 47, 48, 54 и 69 и их скелеты хранятся отдельно в `memory/opera/patrons/front/Near.glb`. Вариант выбирается по месту человека на маршруте. Один и тот же человек остаётся в своей одежде независимо от расстояния до кота. Дополнительные кости ведут подол и шарф. У 42, 48, 54 и 69 свободный конец шарфа реагирует на порыв с задержкой, у 42 отдельно движется коса. Зонты собираются в `keepsake.gd`, букеты с разными цветами и складками бумаги в `front/bouquet.gd`. Источники сканов перечислены в [описании тканей](textile/README.md) и в TEXTILE.md в сборке.

Выкройки находятся в `tailor.py`. При сборке `drape.py` запекает мягкое затенение на стыках и в складках в цвета вершин. Для быстрой примерки можно дописать `-- --fitting` после имени скрипта. В этом режиме Blender сохраняет только сцену без запекания и не затрагивает GLB.

Для просмотра формы без текстур выполнить из корня проекта

```powershell
blender -b --factory-startup -noaudio -t 3 --python-exit-code 1 --python art/patrons/inspection.py -- build/wardrobe/front.blend final
blender -b --factory-startup -noaudio -t 3 --python-exit-code 1 --python art/patrons/inspection.py -- build/wardrobe/people.blend extra
blender -b --factory-startup -noaudio -t 3 --python-exit-code 1 --python art/patrons/inspection.py -- build/wardrobe/people.blend far reduced
```

В `build/wardrobe` появятся виды спереди и сзади, крупные планы обуви, голов и подолов, а также отдельные виды фоновых моделей на обоих уровнях детализации. Для проверки запечённых цветов добавьте `color` в конец команды. Игровое освещение и материалы проверяются в самой сцене.

## Управление

При угле поворота 0 персонаж смотрит вдоль −Z. Единица длины равна метру. Начало координат находится на снегу между стопами. После добавления узла в дерево вызовите `build(variant, seed_id)`. Варианты от 0 до 5 задают фигуру и одежду, начальное число меняет рост, оттенок, снег на ткани и фазу движений.

После перемещения персонажа вызовите `tick(dt, speed, cat_global, pose, amount)`, передав скорость в метрах в секунду и интенсивность позы от 0 до 1. Поддерживаются `idle`, `talk`, `listen`, `wave` и `cat`. Свойство `prop` принимает `umbrella` или `flowers`, чтобы занять правую руку. Точки `grip(side)` и `sole(side)` возвращают мировые координаты кисти и центра подошвы. Левая сторона обозначается −1, правая +1. Сигнал `foot(at, heading, side)` срабатывает при касании снега. Значение `fade` от 0 до 1 задаёт видимость для привязанных эффектов.

Положение стоп рассчитано для ровной площадки. Обход препятствий и высоту ступеней задаёт режиссура сцены. Полы пальто следуют за бёдрами при помощи весов костей. При совмещении глубокого наклона и широкого шага возможны краткие пересечения ткани.
