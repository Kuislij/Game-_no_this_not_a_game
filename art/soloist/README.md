# Скрипачка и футбольный кубок

Построение обеих композиций в Blender 4.5.18. Все длины в метрах. Ось Y направлена вверх в генераторах и в Godot, при передаче в Blender координаты преобразуются в Z-up.

[Летний вид скрипачки](https://pkf.donbass-name.ru/o-proekte/main/3705-sadovo-parkovaja-skulptura-skripachka.html) и [зимний альбом](https://pkf.donbass-name.ru/galereja/2581-park-v-zimnem-ubranstve.html) определили позу, раскрытый подол из полос и треногу пюпитра. У игровой фигуры есть собственное лицо, причёска, костюм и декоративная нотная запись. Голова сделана на основе [MakeHuman HM08 и морфов MPFB](https://github.com/makehumancommunity/mpfb2/tree/232321450cb8f1090efb30dd70465c6749dc94d6/src/mpfb/data), MakeHuman Community, Data Collection AB, Joel Palmius и Jonas Hauquier, [CC0 1.0](https://github.com/makehumancommunity/mpfb2/blob/232321450cb8f1090efb30dd70465c6749dc94d6/LICENSE.ASSETS.md). Набор морфов указан в [portrait.py](portrait.py).

Для [донецкого кубка](https://pkf.donbass-name.ru/o-proekte/main/3681-kopija-kubka-uefa.html) сохранена решётка [Gefest](../thaw/pedestal.py). Восьмигранная чаша, медальон, чеканные игроки и обвязка опоры построены в [victory.py](victory.py). Для рельефных букв использован игровой шрифт Golos Text. Надпись на табличке сокращена, порядок флагов условный. Фотографии в игру не входят.

## Пересборка

Для скрипачки нужен кэш анатомических моделей из [подготовки Оперы](../../docs/PRIMA.md), включая морфы закрытых век. Из корня проекта в PowerShell

```powershell
blender -b --factory-startup -noaudio -t 3 -P art/soloist/serenade.py -- build/arena/mh preview
blender -b --factory-startup -noaudio -t 3 -P art/soloist/victory.py -- preview
```

Обе команды сохраняют GLB в `memory/winter/soloist/`. Параметр `preview` добавляет серые пробы в `build/soloist/`. Цвета и фактуры назначает [exhibits.gd](../../memory/winter/soloist/exhibits.gd). Отдельная сетка `Bow` имеет общий с фигурой центр координат для анимации в `park.gd`.
