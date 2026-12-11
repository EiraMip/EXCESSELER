<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:0edcd6c273059e0e2636d46518a04117a1af72d9a947451c18d4def9b7275e55 -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:24dcbc69e607bda9f98658598bb85845bc27a249f86e488608b0afaab395549d -->

# EXCESSELER — Godot pre-beta

<!-- /coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:4d79bfc8fa3f695be27250aadc5e971c4a5b0bfa7206afe1c9c7f97d3377b56e -->

Откройте `godot/project.godot` в стандартном Godot 4.7.2 и нажмите **F5**. Базовое разрешение и стартовый размер окна — **1920×1080 (Full HD)**. Границы окна можно перетаскивать: камера и интерфейс подстраиваются под его пропорции без принудительных чёрных полос.


<!-- /coderabbit-ai-generated:v1 -->

**WASD** — движение, **Shift** — бег, **пробел** — прыжок. Щелчок захватывает мышь, **Esc** освобождает её. Чтобы увидеть перестройку, оглядитесь в открытом месте, отвернитесь на несколько секунд и посмотрите назад. Ближайший пол и конструкции защищены; искать изменения нужно дальше от себя. Старая сцена `scenes/test_arena.tscn` доступна через **F6** после открытия в редакторе. Там по-прежнему работает **E** для толчка красного блока.

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:22c834a0612cabcdf1fa3786ac592d4ba22a2560b25f1e3bd4f96d376e63c5e6 -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:ee2e4821eb6d9f18e703481769ecf19111a9d3493807831853eb179eb3f10205 -->

## Движение и полигон (Stage 3)

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:45d90835bdd145bc02ad1932d315a64db97778d69ae74b4368b5841830050884 -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:02355a0bf842a6c5f84f67aac313490b67af4276151e162c15f57ac58f0f660c -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:3c9aff0af44ddfdb45942d4741d97a23f09007b8ee6dc98df221b92e4092d909 -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:2cae98b6d318fbe92ba718ec83160126f73d67b132b3b216c0879cfe258edf55 -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:c16a234e0ae3aa72a5b3645fbe07e21a6fdff992ca25a55e26e3f9abe6e04df7 -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:55d7de7b3d350a31c443b2670da6bd0499bb19685c3215ec792edc81e2f304e3 -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:105a83509ea709661deef1b39e83ba24c0abdebd8949dfa95384ecd0cdac4e41 -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:2fd6c23fb0f5f29f6f8f4fe213ed13d722e8e4ff59fcb32b0a7de09025799d2c -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:efe2553dcf8b3c7bb7713904eaf8f9c29cd6e6278b227d23cd1b773fd8efdfa1 -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:8e84b3040020b3ee867d6ead0a58f92d0dbb8cc430bf0fdcef5ee98fe3a7605e -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:a95dadb8dfb882e036355fe3ca2f1cf8b80a3b7bf5d241d7ed2799181b8a1f63 -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:a04d55a887fbdb4d1c17d7e90aa5d2e5ec293ff41d73b287507283eb82a5c003 -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:4e3bc7d6ac9337b12337e8800c533b240ee73055c0d048bca636e20d6926e68e -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:7c2065d18538951e1ed1614f1c4babb74bc898989334bf95527c3ebf9f61b49d -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:37c5ead9846ee76b02f15e1bc9366c78d2e4cfae5d21ba5a8bb7114f0fd232d4 -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:0871322101ff9ff52572f3a440669e460f633cd844a9142ac5a9e97bce010831 -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:5901c6d72b2b55e66a88c3ceb9abe4e37aa1142b96af06e41004bcb9a9a59393 -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:452035aef1ef689cd84fa5d24aa2a388d2eeeb9be70e9267756c36830305c585 -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:730a3227dd2af5d9e2104a85cc5b392029071275b6eac7530c0aa0ca2c8b878f -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:5c75348bd905bdfe1f472d686dae96dcf5df3dd877d12da9cc0d655d859c5e88 -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:d230c6eeba2284a1fc6d633c1a25e36b5221eba90ce85f3444799414d53ae82e -->

**Shift** — разгон до 9 м/с. На этой скорости и выше с зажатым Shift и направлением потеря уже набранной скорости вдвое меньше. Торможение начинается сразу при отпускании Shift или последней клавиши направления, даже если Shift ещё зажат; на 14 м/с и ниже оно усиливается. В этом диапазоне при зажатой клавише направления скорость плавно снижается до шага без остановки, а без ввода персонаж быстро останавливается. Поворот камеры при отпущенном Shift и отсутствии ввода направления по-прежнему запускает короткую остановку по старой траектории. Ниже 6 м/с без Shift белые полосы исчезают. **S** — активный тормоз от 10 м/с, ниже — обычное движение назад; **Ctrl** — присед, подкат или воздушный перекат. Чередование A/D при W + Shift даёт дополнительный разгон.


<!-- /coderabbit-ai-generated:v1 -->


<!-- /coderabbit-ai-generated:v1 -->


<!-- /coderabbit-ai-generated:v1 -->


<!-- /coderabbit-ai-generated:v1 -->


<!-- /coderabbit-ai-generated:v1 -->


<!-- /coderabbit-ai-generated:v1 -->


<!-- /coderabbit-ai-generated:v1 -->


<!-- /coderabbit-ai-generated:v1 -->


<!-- /coderabbit-ai-generated:v1 -->


<!-- /coderabbit-ai-generated:v1 -->


<!-- /coderabbit-ai-generated:v1 -->

<!-- /coderabbit-ai-generated:v1 -->

<!-- /coderabbit-ai-generated:v1 -->

<!-- /coderabbit-ai-generated:v1 -->

<!-- /coderabbit-ai-generated:v1 -->

<!-- /coderabbit-ai-generated:v1 -->

<!-- /coderabbit-ai-generated:v1 -->

<!-- /coderabbit-ai-generated:v1 -->

**Подсказка толчка:** когда крестик увеличится, нажмите Shift заново. **F3** скрывает или показывает отладочную панель: текущую механику, скорость и последние пять переходов с отметками времени. На тренировочной рампе верхняя площадка теперь 5,8 × 5 м; у генерируемых проёмов перед спуском есть ровный участок 6,5 × 5 м.

<!-- /coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:29b3a3609836aface0a8c56fa2ef544bf7a17c399b8461bad7b811afe552ea9f -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:4c7402c801b685a5a8e367b7ca11c5b4a731768f7ca782dc067c73e1ee246183 -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:d0953ca7e5b894a2eb52598843f8111fd98a8a9e632c47cb54d672d78028c565 -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:6e61b43cce9f6162ec08e987d8f9145e8232bd43718d8238d0fdd67753894719 -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:b4b5b8616c38a250c4b1c3adc3e3720c7881e3fb80fd9b334f343f6e2bb4a2dc -->

**Рывок с разворота:** разгонитесь минимум до 14 м/с, чтобы подготовить рывок. После появления подсказки скорость может упасть ниже 14 м/с: нажать Shift ещё можно, пока персонаж не остановился. На земле резко поверните взгляд против движения (от 125° за 0,5 с) или выполните полный оборот за то же время. Медленный поворот и короткий рывок мышью после медленного поворота не открывают подсказку. При отпущенном Shift сам поворот запускает обычную остановку; рывок начинается только при повторном нажатии Shift, пока крестик увеличен. Увеличенный крестик означает, что можно нажать Shift заново; подсказка сохраняется после 360°, пока игрок движется, и гаснет при остановке, подкате или прыжке. Shift запускает короткое торможение до нуля, затем рывок со скоростью 11,5 м/с в направлении взгляда на момент нажатия. Заряд стамины тратится при фактическом рывке, который появляется в журнале F3 как «Рывок».


<!-- /coderabbit-ai-generated:v1 -->

<!-- /coderabbit-ai-generated:v1 -->

<!-- /coderabbit-ai-generated:v1 -->

<!-- /coderabbit-ai-generated:v1 -->

**Стамина:** шкала внизу показывает общий запас (100). Удержание стены расходует 30 единиц в секунду, успешный толчок после торможения — 25 единиц. При пустом запасе игрок отпускает стену; если на толчок не хватает сил, крестик не увеличивается. Через секунду после траты на земле восстанавливается 18 единиц в секунду, в том числе во время бега. Сам бег и прыжок от стены дополнительной стамины не расходуют. Баланс настраивается на **Player → Stamina**.

<!-- /coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:5f0ef1e0f71bd5378823a789e7d8e99258de0abb666a1d84c06080612b6c8aa3 -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:0019b875261858283cd78747f1a69ae690588258ab9cd377ac0c6fdd3c09ec98 -->

**Зацеп и отталкивание:** прыгните в сторону стены и удерживайте направление к ней. Рука цепляется, тело плавно замедляется, но в течение первых 0,42 с сохраняется горизонтальная скорость входа. Нажмите пробел в это время: скорость выхода равна сохранённой скорости плюс 7,2 м/с. Импульс уводит от стены с учётом направления захода; после приземления можно нести эту скорость дальше. После начала спуска отталкивание добавляет импульс только к оставшемуся движению. Если просто отпустить направление или исчерпать стамину, запас скорости не возвращается.


<!-- /coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:2a202187989085488939ef1c06901dd78396479c254f96aafd2d59d1e408d108 -->

**Бег назад и тормоз:** S + Shift с места — обычный шаг назад (до 4 м/с), в том числе по диагонали. При активации тормоза на S от 10 м/с или торможения перед рывком начинается общая перезарядка 2 с. Удержание кнопки её не перезапускает. Уже начатую остановку на S можно завершить рывком при готовом крестике. Индикатор под стаминой показывает оставшееся время либо «ТОРМОЗ · ГОТОВ», даже когда панель F3 скрыта.


<!-- /coderabbit-ai-generated:v1 -->

<!-- /coderabbit-ai-generated:v1 -->

Настройки торможения, импульса и зацепа находятся на **Player**. Контроллер отвечает за скорость и смену состояний, а `scripts/movement/wall_contact.gd` находит поверхность для зацепа. Руки и нога только отображают состояние. Для проверки связок: `godot --headless --fixed-fps 60 --path . --script res://tests/advanced_parkour_smoke.gd`.

<!-- /coderabbit-ai-generated:v1 -->

<!-- /coderabbit-ai-generated:v1 -->

Стартовая секция закреплена и не зависит от seed: впереди ступени, слева низкая балка, справа подъём, площадка и спуск. За пределами полигона встречаются проёмы с наклонным спуском; в них можно запрыгнуть с разбега. Скорость сохраняется в воздухе, а при подкате по склону меняется под действием силы тяжести и трения. Порог подката, разгон, торможение и окно ритма настраиваются на **Player**. Вероятность и угол процедурных рамп настраиваются на **World**.

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:57d80c8299192874b8f11c1cc20b06e49f6ef7ef9ec664e2e7eb902d04a7c002 -->

Звёздочки показываются при воздушном перекате, перекате с приземлением, прыжке от стены или скорости выше 30 м/с. Зажатый Shift сам по себе звёзды не включает. Три рисунка меняются раз в секунду.

<!-- /coderabbit-ai-generated:v1 --> <!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:bc960b2c4a63cb2c0ca8c624eeaaad5beb3a4737ec5816365c65761a69f03429 -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:ffca1caeffd8701b14df7cf1875dbfee72c9314afff5c4df188cdd24817b1885 -->

Белая виньетка зависит от скорости: проявляется выше 6 м/с и достигает максимальной непрозрачности к 45 м/с. Её два рисунка меняются раз в секунду. Руки рисуются поверх эффектов.

<!-- /coderabbit-ai-generated:v1 -->

<!-- /coderabbit-ai-generated:v1 --> Размах рук уменьшен, а внешние срезы текстур удерживаются за границей кадра.

Проверка: `godot --headless --fixed-fps 60 --path . --script res://tests/parkour_smoke.gd`.

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:5216149a76f5524f85b6b7affef299cb566f2a4020d2185b836202bb52603c96 -->

## Инерция, перекат и усталость рук

- Нажмите **Ctrl** около приземления после затяжного полёта: нужно провести в воздухе как минимум на 0,15 с дольше обычного прыжка. Есть окно по 0,14 с до и после контакта. Перекат добавляет разово **1,6 м/с** в направлении движения; с места — по взгляду.
<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:d0a76639afbcb031e58fbba78e4fdfc5e6a302b3b677b54208c574b1a39a3f71 -->

- Горизонтальная скорость ограничена **45 м/с**. В свободном полёте без ускорения горизонтальная скорость убывает на **0,055 м/с за секунду**. На земле потеря скорости растёт примерно с её квадратом, но выше **14 м/с** сопротивление инерционному движению снижено на четверть. Сопротивление повороту растёт от 7 до 25 м/с.
<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:78578e5ae6263f670c82c4ef1846c528f24bc0760da45542140fbfcde96a886a -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:43e19c3134ae16ec186ffd56cd5f20c3932a424ac7e38a193f1a6937da61b238 -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:1ceda927bd50ccb9178d9687da35c25fb9cbafb36460945774ef9b4ff7b2f2af -->

- Гравитация игрока — **15,88 м/с²**, при удержании **Ctrl** на спуске в воздухе — около **24,6 м/с²**. Прыжок на ровной поверхности длится примерно **0,83 с**. Поле зрения расширяется с ростом скорости падения (до **+8°**) и плавно возвращается после касания земли.


<!-- /coderabbit-ai-generated:v1 -->
- При зажатом **Ctrl** подкат сохраняет низкую позу и горизонтальный импульс при прыжке с **пробела** и при сходе с рампы или края. После приземления подкат продолжается, пока зажат Ctrl.
- Почти лобовой удар о куб или стену гасит скорость вместо рывка вбок. При касании под углом остаток движения направлен вдоль грани. Отталкивание от стены даёт импульс **7,2 м/с**: до начала спуска он добавляется к скорости входа, после — к остатку скорости.


<!-- /coderabbit-ai-generated:v1 -->


<!-- /coderabbit-ai-generated:v1 -->


<!-- /coderabbit-ai-generated:v1 -->
<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:56559ee170874cf634b440bfce4b843d44f1b7207d3bcb4925cee133d701c663 -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:01817ee120723759e53c4b53151bf3c98b30c6510520bc944be6f0dd0681cd5e -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:5038b7737ad54c8f73698589455809afe64807be24fe03a0f1eb976c00a3f7a8 -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:10bb89642ef5efbc2d5748f9c091d299ca1c84d436f23833465c2ae8a1e8fdeb -->

- После четвёртого отталкивания рука покрывается анимированным рисунком и **10 секунд** не может хвататься за стены.

<!-- /coderabbit-ai-generated:v1 --> Другая рука работает независимо. При усталости от руки падает капля шириной примерно в треть видимой руки поверх рук и индикаторов бега; при восстановлении рука чуть подсвечивается. Светлая точка отмечает фактический хват на стене. Крестик меняет фиксированные кадры 0°, −35°, 0°, +35° раз в 0,25 с, без промежуточных углов. Боковые кадры чуть меньше. При разгоне крестик слегка отстаёт от движения.


<!-- /coderabbit-ai-generated:v1 -->


<!-- /coderabbit-ai-generated:v1 -->

<!-- /coderabbit-ai-generated:v1 -->

Проверка механик: `godot --headless --fixed-fps 60 --path . --script res://tests/momentum_smoke.gd`.

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:0bafcfbc306370d32393a19eb7c2c661918bd4fc46803828f5ef836db26f9c6f -->

## Руки от первого лица (Stage 2.5)

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:3a15ef919db1c01d13810379c77540aac4add3a4c0cbf6dbb48027cc5beefaaf -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:ca8a74c59f9ecd987481bf3f8365ae5fb377fedc368469f00d6923ac79479ed2 -->

При подкате по земле руки опускаются и немного разводятся. При Ctrl в воздухе персонаж группируется и сохраняет низкую позу до касания земли. Полная дуга рук с разгоном запускается только у переката при приземлении после затяжного полёта, если Ctrl нажат близко к касанию земли.

<!-- /coderabbit-ai-generated:v1 -->

<!-- /coderabbit-ai-generated:v1 -->

<!-- /coderabbit-ai-generated:v1 -->

<!-- /coderabbit-ai-generated:v1 -->

<!-- /coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:3e756651aae2ea166db10c4a31f94cadde16c472a0659c4a37a1344a47f463cb -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:237d65e9c52a1320f03b7c1cc2c6b5888c87099116e1962a91f0e6f703db01cd -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:95b0cce701aa0725d28aaa7f24890f28438775aa8e1f975922e4a0bac91541ae -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:c2c0b2619a887a2973be8f164d87fa5322d914f9f65be40e3f989eab3194aa48 -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:e8fdbeaa87cb280a4d8dc74f4091ded5aaa488202c0e53d4d22fe97f14c4fcf5 -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:29f59fe85bb100479dda19175d79f3e7bd38f505a97e894e70b349c09197165e -->

В покое и при свободном прыжке руки опущены. <!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:e46e21365afdefe1bd107afe4f76a3302041af94112c93288059ccec62266ddd -->

При ходьбе и беге руки остаются в нижней части кадра без отдельных махов в такт шагам. Реакция на поворот камеры остаётся. После **24 м/с** шаг камеры становится длиннее и реже.

<!-- /coderabbit-ai-generated:v1 --> В приседе руки выдвигаются из нижних углов кадра. Для ходьбы, бега, приседа, подката, торможения и хвата используется пара `handup.png` / `handup2.png`; для воздушной группировки и переката при приземлении — `handuprun.png` / `handuprun2.png`. При зацепе за стену появляется рабочая рука, при подтягивании — обе.


<!-- /coderabbit-ai-generated:v1 -->


<!-- /coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:83f6d17822cf866a499b7a257d6322a0b7158142d2fcee72c3ac33ae94cc403a -->

Рисунки сменяются раз в секунду. Смена позы реагирует на действие сразу и сглаживается; крестик сохраняет свой ритм. При приближении к камере края рук размываются без уменьшения непрозрачности самого рисунка. Левая рука зеркально отражена.


<!-- /coderabbit-ai-generated:v1 -->


<!-- /coderabbit-ai-generated:v1 -->


<!-- /coderabbit-ai-generated:v1 -->


<!-- /coderabbit-ai-generated:v1 -->


<!-- /coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:295467affc15c5bd0c28c5da8f80209bf765ca2c00eb965caaecae6186209d07 -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:d401da6ff5de9218db7ff32ce3560a116845204f89b4edd67230b9ee3466d513 -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:976231992c69405f4c9492bf3d036e41ba07773c69a9004c018bf157847f1d15 -->

Настройки позы, сглаживания и расстояния размытия находятся на узле **FirstPersonHands**. На каждой руке есть `GripAnchor` для точки хвата и частицы усталости.


<!-- /coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:5f2c55ffb16ace8b13668b85c8401a7762f33005888a1a1e8c01ad6b9eabc9bc -->

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:4be723fc83ae47aa7003aa8bdbe5e8b61598cdbcfb9717bbd0ea71639ce46159 -->

`scripts/movement/head_motion.gd` моделирует движение головы от опоры, инерции и работы ног. Точка обзора идёт по дуге от основания шеи, при этом взгляд сразу следует за мышью. При взгляде почти вертикально и движении вбок камера мягче покачивается по глубине. В покое голова описывает небольшую горизонтальную восьмёрку. При ходьбе она переносит вес с ноги на ногу, а при крадущемся шаге держится ниже и мягче реагирует на постановку ноги. При прыжке голова чуть отстаёт от ускорения тела, при отталкивании от стены кратко наклоняется к опоре. При приземлении камера проседает на величину, зависящую от скорости и позы, и быстро возвращается обратно. Все смещения действуют только на изображение; размах шагов, наклон и амплитуду движения в покое можно настроить на узле **Player** в группе **Camera**.


<!-- /coderabbit-ai-generated:v1 -->


<!-- /coderabbit-ai-generated:v1 -->


<!-- /coderabbit-ai-generated:v1 -->


<!-- /coderabbit-ai-generated:v1 -->

Проверка: `godot --headless --fixed-fps 60 --path . --script res://tests/hands_smoke.gd`.

<!-- coderabbit-ai-generated:v1 -->

<!-- coderabbit-ai-generated-section:v1:28f1c7af16b68dbd10b883a594c73fee62420fdba9b25cea729c6e6fbe246118 -->

## Хват за уступ двумя руками

Подойдите к кубу, удерживайте направление к нему и нажмите **пробел**. Если кромка в пределах досягаемости и обе руки свободны, персонаж схватится за край. Отпустите пробел и нажмите его второй раз, чтобы подтянуться. **S** или **Ctrl** отпускают кромку. Хват работает на неподвижной геометрии с достаточно широкой кромкой и свободным местом над поверхностью; обычный хват одной рукой остаётся доступен для высоких стен. Для проверки на полигоне есть куб чуть левее центра. Обычные секции мира получают блоки разной формы и высотой от 2,1 до 3,4 м.

## Как устроен мир

<!-- /coderabbit-ai-generated:v1 -->

<!-- /coderabbit-ai-generated:v1 -->

- `section_layout.gd`: пять планировок из стен высотой до 24 м, колонн, блоков и площадок. Секции по 32 м имеют общий уровень пола и открытый периметр, поэтому соседние раскладки не могут перекрыть стык. Вариант и поворот зависят от seed, координат и номера перестройки.
- `procedural_world.gd`: загружает секции с запасом дальше края проекции камеры. Секция может перестроиться, если целиком вышла из расширенного поля зрения, оставалась скрытой достаточно долго и не находится рядом с игроком. Проверка консервативна: стена, заслоняющая соседнюю секцию в кадре, сама по себе не делает её доступной для перестройки. Дальние скрытые секции выгружаются; при повторной загрузке используется их последняя конфигурация, а в режиме исследования она снова может изменяться вне кадра.
- `world_section.gd`: один статический физический объект на секцию. Смена планировки обновляет его меши и коллизии на месте; высвобожденные узлы попадают в ограниченный пул.
- Дополнительный акцент определяется при первом создании секции. Пустые слоты остаются пустыми по умолчанию. `rare_object_chance` (0 по умолчанию, максимум 1%) — однократный детерминированный шанс для изначально пустой секции; если он сработал, акцент появляется после первой перестройки. Повторные перестройки шанс не увеличивают.
- `preserve_path(points, clearance)` закрепляет секции вдоль ломаного маршрута и вокруг него. Закреплённые секции остаются в мире с текущей планировкой, даже за пределами активного кольца. Это внутренний API для будущей механики, сейчас игрок не может вызывать его из игры.

Настройки seed, времени вне кадра, радиусов и вероятностей доступны на узле **World**. Это режим исследования с плоским основанием; планировки повторяются, хотя края карты нет. Данные о посещённых секциях и закреплённые секции хранятся в памяти до перезапуска. Сохранения на диск, перенос начала координат для очень больших расстояний и управление маршрутом из игры не реализованы.

## Проверка

Из папки `godot/`:

```sh
godot --headless --fixed-fps 60 --path . --script res://tests/exploration_smoke.gd
godot --headless --path . --script res://tests/movement_smoke.gd
```

Профиль `Web` требует шаблонов экспорта Godot той же версии и браузера с WebGL2. Встроенный Chromium Preview не предоставляет WebGL2; для игры используйте редактор Godot.


<!-- /coderabbit-ai-generated:v1 -->
