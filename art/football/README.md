# Игрок с кубком

В повторе на табло изменён один участник, `crew[4]` в `memory/arena/scoreboard.gd`. Это вымышленный взрослый спортсмен. Номер 5 соответствует индексу в прежнем коде. Изображение и внешность реального футболиста не использовались.

## Источники и права

* [HM08 и данные MPFB](https://github.com/makehumancommunity/mpfb2/tree/232321450cb8f1090efb30dd70465c6749dc94d6/src/mpfb/data), MakeHuman Community. В исходнике указаны Data Collection AB, Joel Palmius и Jonas Hauquier, 2020 г. [Лицензия на ассеты CC0 1.0](https://github.com/makehumancommunity/mpfb2/blob/232321450cb8f1090efb30dd70465c6749dc94d6/LICENSE.ASSETS.md). Использованы сетка тела `3dobjs/base.obj`, штатный скелет `rigs/standard/rig.default.json`, его веса `weights.default.json`, морфы взрослого мужчины, мускулатуры, пропорций тела и выражения лица. Точный перечень в `source.py`.
* [Системные ассеты MakeHuman](https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html), makehuman_system, [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). Футболка и шорты скроены из `male_casualsuit04`, бутсы на основе `shoes06`. Для лица и волос использованы `short01`, `eyebrow001`, `eyelashes01`, `teeth_base`, `low-poly`, `brown_eye`, `young_caucasian_male`. Карты кожи, волос, глаз и обуви уменьшены для игры. Веса одежды перенесены с адаптированного тела. Закрытые одеждой участки тела исключены из экспорта.

## Повторная сборка

1. Из корня проекта запустите `py -3.13 -B art/football/source.py` с установленным requests. Скрипту нужны существующие в репозитории `art/stands/mh_assets.py` и `mh_mesh.py`. Входные OBJ, UV, морфы, веса и текстуры сохраняются в `build/arena/mh`.
2. Выполните `blender -b --factory-startup -noaudio --python-exit-code 1 --python art/football/captain.py` в Blender 4.5.18. Редактируемая сцена появится в `build/football/captain.blend`, игровой GLB — в `memory/arena/first`. Бутсы, гетры, отделка и шнуровка следуют за ногами. У модели 163 кости. Экспортёр оставляет до четырёх влияний на вершину.
3. Импортируйте в Godot 4.7.2. Первая UV-развёртка соответствует исходным картам. Во второй хранятся координаты кроя в метрах. Краска ткани, канты, номер и характер блика собраны в `memory/arena/first/kit.gdshader`. Blender показывает цветовые заготовки. Финальный материал и движения применяются в игре.

Скелет внутри GLB смотрит в +Z, узел спортсмена в игре — в −Z. `memory/arena/first/captain.gd` разводит локти и вращает вторую кость предплечья вслед за кистью. Опора ног решается через бедро и колено. Кости фаланг огибают цоколь чаши. Сама чаша строится прежней процедурой, в неё передаётся общая с кистями поза. В первой примерке реализована только стойка с кубком, бег по полю использует прежние модели.
