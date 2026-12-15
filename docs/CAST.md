# Солистка и игрок с кубком

В игре используются два отдельных взрослых персонажа на анатомической основе MakeHuman HM08. У них собственные пропорции, одежда и движения. Инструкции по редактированию есть у [солистки](PRIMA.md) и [футболиста](../art/football/README.md). Игровые ресурсы загружаются напрямую, для экспорта не нужны Blender и доступ в интернет.

## Что определило выбор

В Godot сравнивались загруженные файлы при рассеянном свете спереди, в профиль и в три четверти. Для захвата кубка нужны сгибы отдельных фаланг. Для прыжка нужны подвижные ключица, локоть, кисть, подъём стопы и возможность заменить всё от туфель до юбки. Отдельно проверялись размеры карт, суставы skin и веса. Числа описывают конкретные файлы в декабре 2026 г.

| Автор и модели | Проверка | Решение |
|---|---|---|
| Grab3D [Man in T-Shirt and Jeans](https://grab3d.com/models/characters/man-in-t-shirt/) и [Female Athlete](https://grab3d.com/models/characters/female-athlete/) · CC0, Meshy и доработка в Blender | Варианты rigged GLB, SHA-256 начинается с `fd28741177f5` и `c40e86e7e356`. В каждом один материал, три карты 2048², 24 сустава, walk и run. Веса локтей и колен смешанные. | Хорошо читается мужской профиль. При беге ладонь остаётся единым блоком, нет управления пальцами. У спортсменки нарочито крупные глаза, стилизация причёски и пропорций. Одежда и кожа собраны в единую поверхность. |
| Microsoft, [Rocketbox Adult 01](https://github.com/microsoft/Microsoft-Rocketbox/tree/0943055db6ec570bcef9f2c8b41c9e5467c808f9/Assets/Avatars/Adults), [MIT](https://github.com/microsoft/Microsoft-Rocketbox/blob/0943055db6ec570bcef9f2c8b41c9e5467c808f9/LICENSE.md) | Оба FBX facial из Export, 80 костей, по 15 фаланг на кисть. Материалы головы и тела 2048². Blender и Godot. Сохранилась общая зона весов плеча и предплечья. | Лица различимы, но в профиль видны углы челюсти, в три четверти ломаные контуры плеч и колен. Встроенный гражданский костюм пришлось бы переделывать вместе с телом. |
| [vinish.dev](https://vinish.dev/free-3d-models/), Footballer и Gymnast, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) | По 17 суставов. Idle, Run, Walk. | Угловатые упрощённые лица, кисти без пальцевых костей. |
| Mint, [Ballerina](https://mint.gg/free-3d-models/ballerina) и [Footballer Character](https://mint.gg/free-3d-models/footballer-character), CC0 | В обоих нет скина и клипов. | Только ориентир для силуэта. |
| Innerscene Corp, [Soccer Player Running](https://www.innerscene.com/tools/library/3d-parts/soccer-player-running-3d-person-team-sports-7293f9db) и [Side Glide](https://www.innerscene.com/tools/library/3d-parts/side-glide-dancing-3d-person-animated-26c2ab4e), CC0 | Бегун статичен. У Side Glide 55 суставов в skin, включая пальцы, один клип. | У танцора другой рисунок шага. Обувь и корпус требуют перекроя под балет. |

Эти пробные материалы, клипы и конвертации остаются за пределами проекта. Лицензия [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/).

## Что вошло

- [Сетка, морфы, скелет и веса MPFB](https://github.com/makehumancommunity/mpfb2/tree/232321450cb8f1090efb30dd70465c6749dc94d6/src/mpfb/data), [лицензия данных CC0](https://github.com/makehumancommunity/mpfb2/blob/232321450cb8f1090efb30dd70465c6749dc94d6/LICENSE.ASSETS.md). [Системный набор MakeHuman](https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html), MakeHuman Community, Data Collection AB, Joel Palmius и Jonas Hauquier, CC0. Необходимые компоненты глаз, ресниц, волос, тканей, обуви и кожи отобраны отдельно для каждой роли. Оба исходных скелета содержат по 163 кости. Геометрия стоп, выкройки, костюмы, хват и анимация адаптированы под эти сцены.
- [Crepe Satin](https://polyhaven.com/a/crepe_satin), фотография colormass и обработка Rico Cilliers, [Poly Haven CC0](https://polyhaven.com/license). В одном линейном изображении хранятся XY нормали OpenGL, вариация шероховатости и яркости атласа. Альфа хранит данные.
- [Материал клуба о финале](https://shakhtar.com/en/news/2016/may/20_news/20_uefacup) использован для изучения положения рук и взаимодействия участников. Фотографии и личности игроков в игру не перенесены. Руки держат основание [кубка без ручек](https://www.uefa.com/uefaeuropaleague/thetrophy/). На стадионе в Донецке показано воспоминание о Стамбуле.
- Видеозапись [Grand jeté из «Коппелии»](https://commons.wikimedia.org/wiki/File:Grand_jet%C3%A9.ogv), Fanny Schertzer, использована для изучения последовательности толчка, работы ног в полёте и запаздывания кистей. Ключи балетной фразы и траектории рук футболиста выполнены в проекте. Сторонних клипов в этих анимациях нет.

## Как проверять

В [режиме съёмки](TAKES.md) `--casting` снимает по четыре ракурса в двух фазах каждой партии. Один и тот же свет, ортографическая камера и высота кадра в метрах позволяют оценить саму форму при замене геометрии. В журнале `lens.txt` зафиксированы матрицы и размеры. Отдельный игровой прогон `--take=duet --detail` снимает два видоискателя и вывод камеры стадионного экрана в середине реальной сцены. Игрок фотографирует поле, на табло повтор идёт до замирания. Проверка `tests/costumes.gd` осматривает уже импортированные данные и мипы. Стоп-кадры и движение оцениваются отдельно.
