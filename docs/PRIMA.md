# Солистка «Аврора»

Солистка и четыре артистки кордебалета используют скелет MakeHuman HM08 со 163 костями, включая кисти, пальцы и стопы. Положение голеностопов в базовой сетке изменено под пуанты. Для каждой артистки в Blender сделаны причёска, лиф, пуанты с лентами и многослойная пачка. У солистки шесть слоёв, у ближней пары пять, у дальней четыре. Движение слоёв зависит от поворота, фазы прыжка и положения бёдер.

## Материалы и права

- [MakeHuman Community, данные MPFB2](https://github.com/makehumancommunity/mpfb2/tree/232321450cb8f1090efb30dd70465c6749dc94d6/src/mpfb/data), [лицензия данных CC0, разделы C и D](https://github.com/makehumancommunity/mpfb2/blob/232321450cb8f1090efb30dd70465c6749dc94d6/LICENSE.md). Взяты `3dobjs/base.obj`, штатный скелет и веса `rigs/standard/{rig,weights}.default.json`, пропорции взрослой женщины и мимика из `targets`. Коэффициенты морфов заданы в `art/prima/sources.py` и `art/prima/solo.py`. Код самого дополнения в игру не входит.
- [MakeHuman System Assets, CC0](https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html), [архив источников](https://files.makehumancommunity.org/asset_packs/makehuman_system_assets/makehuman_system_assets_cc0.zip). MakeHuman Team, Data Collection AB, Joel Palmius и Jonas Hauquier. Использованы сетка глаз `eyes/low-poly` и цвет кожи `skins/young_caucasian_female/young_lightskinned_female_diffuse.png`. После адаптации под морфы цвет записан в вершины.
- [Crepe Satin](https://polyhaven.com/a/crepe_satin), фотография colormass, обработка Rico Cilliers, [Poly Haven CC0](https://polyhaven.com/license). Исходные карты 1024² проверяются по SHA256. В `satin.png` упакованы компоненты XY нормали OpenGL (RG), вариация шероховатости (B) и вариация яркости ткани (A). Одна текстура 512² с мипами, линейная выборка. Блеск парчи, жемчуга, волос, трико и кожи регулируется в `satin.gdshader`.

## Движение

Поворот, раскрытие ног, подготовка в приседании и прыжок собраны в клипе `Snowbound`. В зале `lead.gd` ставит клип на время сцены вручную. До 3,52 с центр платформы правого пуанта закреплён на сцене. После отрыва центр движется по параболе до остановки на 3,90 с. Кисти запаздывают относительно локтей, свободная стопа опережает толчковую. На стоп-кадре одинаково замирают скелет и ткань.

Для изучения прыжка использованы [вариация из «Коппелии», запись Fanny Schertzer](https://commons.wikimedia.org/wiki/File:Grand_jet%C3%A9.ogv), [Grand allegro, Royal Ballet and Opera](https://www.youtube.com/watch?v=Acc5akNgImA) и [словарь балета ABT](https://www.abt.org/explore/learn/ballet-dictionary/). Ключи пяти партий выставлены в `art/prima/dance.py`. Видео, фотографии и чужие анимационные клипы не включены в проект.

## Воспроизведение

Для игры достаточно `memory/opera/prima/` и обычного импорта Godot 4.7.2. Для пересборки из корня проекта нужны Python с requests, Pillow и numpy, а для последнего скрипта Python с bpy 4.5.18, numpy и requests. Скрипты сохраняют исходные данные в `build/arena/mh/`. Команды для PowerShell

```powershell
py -3.13 art/stands/mh_assets.py
py -3.13 art/prima/sources.py
py -3.13 art/prima/satin.py
0..4 | ForEach-Object { & python -B art/prima/solo.py $_ }
python -B art/prima/audit.py
godot --headless --audio-driver Dummy --import
godot --headless --audio-driver Dummy --script res://tests/opera.gd -- --hall
```

Скрипт сохраняет `Aurore.blend` и `Corps1.blend`–`Corps4.blend` в `build/atelier/`, экспортирует пять GLB и точку опоры в `memory/opera/prima/`. При изменении позиции пальцев или формы пуанта важно обновить и точку опоры. Проверка зала измеряет опору по кости `foot.R` и проверяет остановку времени.
