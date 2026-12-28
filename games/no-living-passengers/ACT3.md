# NO LIVING PASSENGERS: третий акт и концовки

Файлы не менял, ничего не запускал. Все строки финальные, их можно отдавать в озвучку. Формат реплик: RU / EN.

## 0. Что учесть в коде

- **Списка довезённых по именам сейчас нет.** `G.saved` это только число, а `G.met[key]` ставится при посадке, даже если ночью человека убили. Нужен новый `G.home = {key: 1}`: заполнять в `morning()` по `humans()` и для попутчиков с `kind`, внести в `FRESH`. От него зависят помощники, судьбы и поручители.
- **Порог «Моря» (28)** рассчитан на прежнюю длину игры. С двумя новыми ночами предлагаю 38. Это прикидка, проверьте прогоном бота.
- **Мёртвые не оставляют следов** (`tracks: false`), живые оставляют. Обычным попутчикам игра сейчас даёт следы в 40% случаев, в финале это надо выключить. На этом держится последний кадр «Моря».
- **Три реплики `final.mirror` разнести по ночам**, переозвучка не нужна: [0] ночь 5 в пути, [1] ночь 6 после проверки у коменданта, [2] рассвет ночи 7.
- **Поправить старые тексты:**
  - `intro[3]`: «Впереди пять ночей до моря» → «Впереди семь ночей до моря» / «Seven nights to the sea».
  - `stille[2]` («все пятеро сошли у Стилле») спорит с финалом. Новый текст: «Восьмой вагон едет с нами. Все пятеро сели обратно.» / «Car eight is coming with us. All five got back in.»
  - Карточка «Это последняя станция» у Стилле теперь неверна.
  - Дописать `days`: '17.01', '18.01'; `stations`: 'Зюдпорт', 'Причал' / 'Sudport', 'The Quay'.
- **Новым лицам** даю готовые рисунки: m06, f05, m12, m15, f14, f04. Их надо занести в `G.faces`, чтобы случайные пассажиры не пришли с тем же лицом.

---

# A. ПЛАН ИГРЫ

**Акт 1. «Ищу сестру» (ночи 1–2)**
- Ночь 1, Винтерхольм: кто такие попутчики, стекло, печка. Берта везёт варежки с буквой «Р».
- Ночь 2, Гельт: Нора лежала здесь с обмороженными руками. Уехала не она, она ищет 613-й.

**Акт 2. «Ищут меня» (ночи 3–5)**
- Ночь 3, Тальвальд: на объявлении глаза Робин. Поезд замёрз в пятьдесят первом.
- Ночь 4, Переезд: на 613-м каждый год один и тот же проводник. Рычаг стрелки.
- Ночь 5, Стилле: две Норы. **Главная развилка.** Взял молодую: сразу «Попутчица». Уехал без Норы: сразу «Круг». До Зюдпорта доезжают только с настоящей. В пути она говорит: «Я никуда не уезжала, Робин. Это я тебя провожала».

**Акт 3. «Довезти» (ночи 6–7)**
- Ночь 6, Зюдпорт: живой город проверяет тебя. **Поворот:** стекло от твоего дыхания остаётся чистым при всех, и за тебя ручаются те, кого ты довёз.
- Ночь 7, перегон к морю: все, кого не пустили, идут к вагону. Все, кого довёз, встают рядом. На рассвете стекло подносят тебе ещё раз.

| Концовка | Когда |
|---|---|
| fake, loop | сразу после Стилле; кнопка «Вернуться к Стилле» остаётся |
| fired | любая ночь; в Зюдпорте фуражку забирает комендант |
| knock, «свет погас» | любая ночь |
| empty | любое утро, включая последнее |
| keeper, sea | только рассвет ночи 7 |

---

# 1. ВИСЯЧИЕ НИТИ

1. **Кто уехал.** Три реплики `final.mirror`, разнесённые по трём ночам.
2. **Вторая варежка Берты.** На песке она отдаёт готовую: «Довязала, деточка».
3. **«Доедешь — напиши» (журнал).** На обороте билета рука Робин пишет «Доехали. Р.» и отдаёт Норе.
4. **Мама Тима.** Эбба Альм стоит в Зюдпорте с двумя билетами.
5. **Голос начальника поезда.** В ночь 7 радио зовёт людей к выходу голосом Робин.
6. **Затёртое лицо на снимке бригады.** После «Моря» снимок в меню целый: на месте пятна видны фуражка и поднятая рука с варежкой, лицо в тени козырька.
7. **Пятеро из восьмого вагона.** Сходят на песок и не оставляют следов.
8. **Крендель.** Последний гудок, и в дюнах кто-то воет.
9. **Санки и сломанный зуб.** Санки с выщербленным передком едут в багажном. На песке их тащит за верёвку Тим, а без него Нора.
10. **Жених Линнеи.** Эмиль ждёт в Зюдпорте с ноябрьским билетом.

---

# B. НОЧЬ 6. ЗЮДПОРТ (17.01.58)

**Место.** Перрон на основе `perron0`: больше фонарей, верёвка оцепления, мокрый снег, чайки, портовый гудок. Людей много, у всех пар изо рта.

**Новый приём: поручитель.** Кнопка «Кто поручится?» есть у каждого пассажира. Он называет человека и одну мелочь, поручитель из-за верёвки отвечает. Мелочь сошлась: всё чисто. Не сошлась или повторена слово в слово: одна странность. Правило прежнее, две странности значат попутчик.

### nights[5]
**radio**
1. «Седьмой, это Зюдпорт. Живых тут полный город, и все с бумагами. Сегодня проверять будут вас.» / “Car seven, this is Sudport. A whole city of the living, all with papers. Tonight they'll be checking you.”
2. «У каждого спросите, кто за него поручится, и сверьте мелочь с поручителем. Врут обычно в мелочах.» / “Ask each one who'll vouch for them, then check the small detail. It's the small things they get wrong.”
3. «Про меня коменданту ни слова. Меня в ведомости нет. Вас, по-моему, тоже. Конец связи.» / “Not a word about me to the commandant. I'm not on the register. I don't think you are either. Over and out.”

**tool:** `'vouch'`

**news**
- «Кнопка «Кто поручится?»: пассажир называет человека и одну мелочь.» / “Who'll vouch for you?: the passenger names a person and one small detail.”
- «Поручитель путается или повторяет слово в слово — это странность.» / “If the voucher gets it wrong, or repeats it word for word, that's an oddity.”
- «Две странности — попутчик, как и раньше.» / “Two oddities still means a rider.”
- «Комендант проверит и тебя. Подумай, кто скажет за тебя слово.» / “The commandant will check you too. Think who'd speak up for you.”

**tasks**
- p5: «Пройди проверку коменданта, потом проверь людей. Лодка с товаром в дальнем конце.» / “Get past the commandant, then check the passengers. The boat stall is at the far end.”
- wait5: «Довези людей до утра. В одном из купе слушают чужое дыхание.» / “Get them through to morning. In one compartment, someone is listening to people breathe.”

**Состав (`PLAN[5]`):** `["ebba", "lightman", "doctor", "groom", "H", "T"]`

### Сцена: комендант
**Когда:** сразу после радио, часы стоянки стоят. **Кто:** Хедвиг Стааль, 44, живая, простужена (look f05).
**Что видно:** она у верёвки, протягивает руку. Крупно твои руки: удостоверение, потом стекло.

- «Стойте. Сначала проводник, пассажиры потом. Удостоверение.» / “Hold it. Conductor first, passengers after. Card, please.”
- «Январь пятьдесят первого. За это время мой сын родился и читать выучился.» / “January, fifty-one. My son's been born and learned to read since then.”
- «Теперь стекло. Вы его всем под нос суёте, так что показывать не буду.» / “Now the glass. You stick it under everyone else's nose, so I needn't show you how.”

**Выбор 1. «Дыхнуть честно» / “Breathe on it”.** `mirror0`, стекло чистое.
- «Чисто. У меня насморк, и то потеет. Кто за вас поручится?» / “Clear. I've got a cold and even mine fogs. Who'll vouch for you?”
- Из-за верёвки по очереди выходят люди из `G.home`.
- Трое и больше: «Хватит, вас тут полперрона. Проходите, пока я не передумала.» / “Enough, that's half the platform. Go through before I change my mind.” Помощь +1, ночью 7 приходят все.
- Меньше трёх: «Маловато. Пишу выговор. Ещё раз увижу чистое стекло, сниму с поезда.» / “Not many. That's a reprimand. One more clear glass and you're off this train.” Выговор, но помощники придут все.

**Выбор 2. «Подышать паром из термоса» / “Use the steam from the flask”.** Стоит одну заварку чая. `mirror2`, стекло запотело.
- «Запотело. И чаем пахнет. Ладно. Провожающих за верёвку, на причал никого!» / “It fogged. Smells of tea, too. Fine. Everyone behind the rope, nobody on the quay!”
- Проходишь без выговора, но ночью 7 к поезду прорвутся только трое помощников.
- Подпись под кнопкой: «пройдёшь сразу, но люди останутся за верёвкой» / “you'll pass, but your people stay behind the rope”.

**Кто ручается (первые четверо из `G.home`)**
- Фальк: «По бумагам этого проводника нет. Ручаюсь лично, без бумаг.» / “On paper this conductor does not exist. I vouch in person, without paper.”
- Нина: «Я медсестра. Пульс есть. Тихий, но есть, я считала.» / “I'm a nurse. There's a pulse. Faint, but I counted it.”
- Тим: «Меня без билета пустили! Ой. Это можно было говорить?» / “I got let on with no ticket! Oh. Was I allowed to say that?”
- Отто: «Двадцать лет изучаю вопрос, коллега комендант. Этот чай носит.» / “Twenty years on the subject, colleague commandant. This one brings tea.”
- Ида: «Душа моя, меня везли как примадонну. Ну, почти. Дуло.» / “Darling, I travelled like a diva. Well, nearly. There was a draught.”
- Бруно: «Прошу внести: Шмитт, две «т», ручаюсь.» / “For the record: Schmitt, double t. I vouch.”
- Остальные: «Я с этим поездом доехал{|а}. Чего вам ещё?» / “I got here on that train. What more do you want?”
- Никого нет, выходит Нора: «Я ручаюсь. Семь зим ручаюсь, вы мои письма в печку клали.» / “I vouch. Seven winters I've vouched. You lot burned my letters.”

После сцены в вагоне Нора говорит `final.mirror[1]`: «Вас откопали весной…»

### Поручители случайных пассажиров
Живые (`vouchH`): [слова пассажира, ответ поручителя]
1. [«Спросите Лотту с причала, я ей вчера дверь чинил{|а}.» / “Ask Lotta on the quay, I fixed her door yesterday.”, «Чинил{|а}, да. Теперь снизу дует.» / “Fixed it, all right. Now it draughts at the bottom.”]
2. [«Вон брат стоит. Он мне шапку свою отдал.» / “That's my brother there. He gave me his hat.”, «Одолжил! Пусть вернёт!» / “Lent it! I want it back!”]
3. [«Хозяйка моя. Я ей за два месяца {должен|должна}.» / “My landlady. I owe her two months.”, «За три. А так человек тихий.» / “Three. Quiet enough otherwise.”]
4. [«Пекарь подтвердит, я у него утром булку {брал|брала}.» / “The baker'll tell you, I had a bun off him this morning.”, «Брали. С маком. Мак весь на прилавке остался.» / “You did. Poppy seed. Left half the seeds on my counter.”]

Попутчики (`vouchR`)
1. [«За меня все поручатся.» / “Everyone will vouch for me.”, «Все поручатся.» / “Everyone will vouch.”]
2. [«Спросите соседа. Я ему дверь чинил{|а}.» / “Ask the neighbour. I fixed his door.”, «Какая дверь? Дом с осени пустой стоит.» / “What door? That house has been empty since autumn.”]
3. [«Вот она. Она меня помнит.» / “That's her. She remembers me.”, «Помню. Я на похоронах была. Господи.» / “I do. I was at the funeral. Oh God.”]
4. [«Поручитесь вы. Вы же наш.» / “You vouch. You're one of ours.”, «(За верёвкой никто не отзывается.)» / “(Nobody answers from behind the rope.)”]

### Продавец (sellers[5])
Йорун Сэтер, 58, живая, торгует из перевёрнутой лодки, чинит сети. Всё меряет рыбой. Боится пустых крючков на причале. look f14.

```js
{ key: 'jorun', look: 'f14', name: 'Йорун Сэтер', g: 'f', place: 'Лодка',
  hi: ['Голову пригни, это лодка. Чего тебе? Селёдки не дам, самой мало.', 'Опять голову не пригнуть. Шишку-то потри и говори, чего надо.'],
  buy: { tea: 'Чай рыбой пахнет, зато крепкий. Две селёдки за пачку отдала.', batt: 'С буйка сняла. Буёк всё равно утонул.', coal: 'Пароходный, жирный. Горит с дымом, глаза береги.', locks: 'С рыбного сарая. Замок хороший, рыбы нет.' },
  poor: 'Тут на полселёдки. Добавь или положи назад.', out: 'Всё, пустая лодка. Можешь лодку купить.', bye: 'Ступай. Голову пригни. Ну вот, говорила же.',
  fine: 'Выговор от Стааль? Давай. Я в него камбалу заверну и ей же продам.',
  talk: [['Тут доктор Брем ходит, людей слушает. А трубку свою он осенью утопил, при мне.', 'Сядет к тебе, так рядом никого не сажай.'],
    ['Весной пятьдесят первого сюда возили тех, кого у Стилле откопали. Я парусину шила, на каждого.', 'Заказали на один мешок больше, чем привезли. Лежит вон, под сетью.', 'На нём углём цифра. Семёрка. Сколько раз хотела на парус пустить, рука не идёт.']] }
```
```js
{ key: 'jorun', look: 'f14', name: "Jorun Sather", g: 'f', place: "Boat",
  hi: ["Mind your head, it's a boat. What d'you want? Not herring, I'm short myself.", "Forgot to duck again. Rub that bump and tell me what you're after."],
  buy: { tea: "Smells of fish, but it's strong. Cost me two herring a packet.", batt: "Off a buoy. Buoy sank anyway.", coal: "Steamer coal, greasy stuff. Smokes a bit, watch your eyes.", locks: "Off the fish shed. Good lock. No fish." },
  poor: "That's half a herring's worth. Add to it or put it back.", out: "That's it, boat's empty. You can buy the boat.", bye: "Off you go. Mind your head. There, what did I say.",
  fine: "A reprimand from Staal? Give it here. I'll wrap a flounder in it and sell it back to her.",
  talk: [["There's a Doctor Brehm about, listening to people's chests. Only he dropped his stethoscope in the harbour last autumn. I saw it go.", "If he gets on, don't sit anyone next to him."],
    ["Spring of fifty-one they brought them here, the ones dug out at Stille. I sewed the canvas, one for each.", "They ordered one more than they brought. It's there, under the net.", "There's a number on it in charcoal. A seven. I keep meaning to make a sail of it, and I can't."]] }
```

`spots[5]`: ['Крючки на причале', 'Двенадцать крючков для ламп, по одному на лодку. Горят три. Под пустыми подметено.'] / ["Hooks on the quay", "Twelve lamp hooks, one for each boat. Three lamps are lit. Under the empty hooks, someone has swept."]

### Четыре пассажира
Новое поле `vouch: [слова пассажира, ответ поручителя]`.

**Эбба Альм**, живая, 38, билетная кассирша. Любимое слово «значит».
```js
ebba: { name: 'Эбба Альм', look: 'f04', g: 'f', signs: {}, bag: ['tickets', 'bread', 'cloth'], bagSay: 'Билетов два, значит. Второй на сына. Тимотеус Альм, посмотрите.', born: '19', until: '62', from: 'Эльмсдорф', to: 'Море',
  hello: 'Вы с тринадцатого, значит? Мальчик к вам не садился? Пятнадцать лет, вихры вот так.',
  q: { name: 'Эбба Альм, касса в Эльмсдорфе. Обычно это я спрашиваю.', to: 'До моря. Мы так договорились: если потеряемся, встречаемся у моря.', from: 'Из Эльмсдорфа. Вернулась с билетами, а дома записка и полбуханки нет.', photo: 'Это на пропуск снимали. Тим сзади рожи строил, вот я и косая.' },
  check: { breath: 'Х-ха. Значит, вы всех так? И мальчика так?', hands: 'Чернила это. Штемпель течёт с ноября.' },
  vouch: ['Кассир здешний. Мы с ним по телефону каждую зиму ругаемся.', 'Альм? Она мне трёх лютов в отчёте не простила!'],
  ok: 'Сяду у двери, значит. Вдруг он на ходу запрыгнет.', no: 'Тогда я по шпалам. Он бы тоже пошёл по шпалам.',
  talk: ['Я сорок человек в очереди обслужила, а он дома ждал. Последнему надо было отказать, значит, и всё.', 'Нора Вейн? Каждую зиму билет до Стилле просит. Я ей однажды выписала. От руки. Мне потом влетело.'],
  nb: 'Я [[ему|ей]] хлеба отрезала. Режу и всё на двоих делю, привычка.', tea: 'С сахаром? Один кусок уберите, пожалуйста. Для Тима.' },
```
```js
ebba: { name: "Ebba Alm", look: 'f04', g: 'f', signs: {}, bag: ['tickets', 'bread', 'cloth'], bagSay: "Two tickets, that's right. The other's my son's. Timotheus Alm, have a look.", born: '19', until: '62', from: "Elmsdorf", to: "The Sea",
  hello: "You're off the 613, right? Did a boy get on? Fifteen, hair sticking up like so.",
  q: { name: "Ebba Alm, Elmsdorf ticket office. It's usually me that asks.", to: "The sea. That's what we agreed. If we lose each other, we meet at the sea.", from: "Elmsdorf. I got back with the tickets, and there's a note and half the loaf gone.", photo: "That was for my work pass. Tim was pulling faces behind the camera, that's why I'm squinting." },
  check: { breath: "Hhah. So you do this to everyone, right? You did it to my boy?", hands: "That's ink. The date stamp's been leaking since November." },
  vouch: ["The ticket clerk here. We row on the telephone every winter.", "Alm? She's never forgiven me three luts in the accounts!"],
  ok: "I'll sit by the door, then. In case he jumps on.", no: "I'll walk the sleepers, then. It's what he'd do.",
  talk: ["I served forty people in that queue while he sat waiting. I should've turned the last one away, right, and gone home.", "Nora Vane? Asks for a ticket to Stille every winter. I wrote her one once, by hand. I caught it for that."],
  nb: "I cut [[him|her]] some bread. I keep cutting for two. Habit.", tea: "Sugar? Take one lump out, would you. For Tim." },
```

**Торстен Вик**, живой, 67, смотритель маяка, почти слеп. Считает секунды.
```js
lightman: { name: 'Торстен Вик', look: 'm06', g: 'm', signs: { eyes: 1 }, bag: ['drops', 'tool', 'bread'], born: '90', until: '60', from: 'Зюдпорт', to: 'Море',
  hello: 'Кто идёт? Подковка на каблуке, казённая. Мне на маяк, у меня лампа без присмотра.',
  q: { name: 'Торстен Вик, смотритель. Сорок лет одну и ту же лампу протираю.', to: 'До моря, там моя башня. Погасили приказом. Приказ мне прочли, а я туговат.', from: 'Здешний. В городе мне темно. Фонарей много, и ни один не мигает.', photo: 'Глаза на карточке ещё хорошие. Вы по бороде сверяйте.' },
  check: { eyes: 'Светите? Щёку греет, а света не вижу. Бельма. Капли в сумке.', breath: 'Дышу. На линзу так дышал, перед тем как протереть.' },
  vouch: ['Мальчишка с почты. Я ему на башне часы проспорил.', 'Проспорил! Угадал, сколько ступенек. Сто девять!'],
  ok: 'Семь шагов до печки? Шесть. Хорошо у вас.', no: 'Дойду. Ветер в левое ухо, значит, море прямо.',
  talk: ['Маяк мигает раз в девять секунд. Я и сплю так. На девятой темно, и всё, глаза открыл.', 'Нора ко мне наверх поднималась. Попросила лампу на рельсы повернуть. Повернул. За то меня и сняли.'],
  nb: '[[Он ворочается|Она ворочается]] каждые двенадцать секунд. Сбивает меня.', tea: 'В руку дайте. Нет, в другую, эта считает.' },
```
```js
lightman: { name: "Torsten Vik", look: 'm06', g: 'm', signs: { eyes: 1 }, bag: ['drops', 'tool', 'bread'], born: '90', until: '60', from: "Sudport", to: "The Sea",
  hello: "Who's that? Steel on the heel, railway boots. I'm for the lighthouse. Left my lamp on its own.",
  q: { name: "Torsten Vik, keeper. Forty years wiping the one lamp.", to: "The sea, that's where my tower is. They put it out by order. They read me the order, but I'm a bit deaf.", from: "Local man. Town's dark to me. All those lamps, and not one of them blinks.", photo: "My eyes were still good in that one. Go by the beard." },
  check: { eyes: "You shining it? I feel it on my cheek, that's all. Cataracts. Drops are in the bag.", breath: "There. Same way I'd breathe on the lens before a wipe." },
  vouch: ["The post office lad. I lost my watch to him in a bet, up the tower.", "He did! I guessed the steps. Hundred and nine!"],
  ok: "Seven steps to the stove? Six. Nice car.", no: "I'll get there. Wind's in my left ear, so the sea's straight on.",
  talk: ["She blinks once in nine seconds. I sleep to it. If nine comes up dark, my eyes are open.", "Nora climbed all the way up to me. Asked me to turn the lamp on the rails. I did. That's what they sacked me for."],
  nb: "[[He turns over|She turns over]] every twelve seconds. Puts me off my count.", tea: "In my hand, please. The other one. This one's counting." },
```

**Линус Брем**, попутчик, «портовый врач». Проверяет других твоими словами, тебя считает своим.
```js
doctor: { name: 'Линус Брем', look: 'm12', g: 'm', rider: 1, signs: { breath: 1, hands: 1 }, bag: ['buttons', 'empty', 'tickets'], born: '08', until: '61', from: 'Зюдпорт', to: 'Море',
  hello: 'Портовый врач. Прошу на осмотр. Дыхните. Ах, это вы меня? Забавно.',
  q: { name: 'Доктор Брем. Больные не жалуются. Давно не жалуются.', to: 'До моря. Там воздух. Я послушаю, как им дышат.', from: 'Из порта. Мой кабинет внизу. Там прохладно, для сохранности.', photo: 'Это я до приёма. После приёма не снимали.' },
  check: { breath: 'Моё дыхание? Вы первый его ищете. Себя вы проверяли?', hands: 'Длинные. Удобно держать запястье. И второе, той же рукой.' },
  vouch: ['Мой больной. Вон он, у столба.', 'Мой больной. Вон он, у столба.'],
  ok: 'Благодарю, коллега. Мы с вами одной специальности.', no: 'Себя вы тоже не пустите? Любопытный случай.',
  talk: ['Ночью удобно слушать. Все лежат. Сначала вдох у всех, потом у меньшего числа.', 'Ваша сестра? Я держал её пульс. Горячий, частый. Отдавать не хотелось.'],
  nb: 'Двадцать вдохов в минуту. Многовато. Я убавлю.', tea: 'На ночь не советую. Согревает.' },
```
```js
doctor: { name: "Linus Brehm", look: 'm12', g: 'm', rider: 1, signs: { breath: 1, hands: 1 }, bag: ['buttons', 'empty', 'tickets'], born: '08', until: '61', from: "Sudport", to: "The Sea",
  hello: "Port doctor. Examination, please. Breathe. Oh, you're examining me? How funny.",
  q: { name: "Doctor Brehm. My patients never complain. Not for a long time now.", to: "The sea. The air is good. I shall listen to people using it.", from: "The port. My surgery is downstairs. It is cool there. Things keep.", photo: "That is me before surgery hours. Nobody took one after." },
  check: { breath: "My breath? You are the first to look for it. Have you tried yours?", hands: "Long, yes. Good for holding a wrist. And the other wrist, same hand." },
  vouch: ["My patient. That's him, by the post.", "My patient. That's him, by the post."],
  ok: "Thank you, colleague. We are in the same line of work.", no: "Would you refuse yourself as well? An interesting case.",
  talk: ["Night is good for listening. Everyone lies down. First they all breathe. Then fewer do.", "Your sister? I held her pulse. Hot and quick. I did not want to give it back."],
  nb: "Twenty breaths a minute. Rather a lot. I shall bring it down.", tea: "Not at bedtime. It warms." },
```

**Эмиль Форс**, добрый мёртвый, 26, жених Линнеи. Извиняется за всё.
```js
groom: { name: 'Эмиль Форс', look: 'm15', g: 'm', rider: 1, kind: 1, signs: { breath: 1, eyes: 1 }, bag: ['photo', 'cloth', 'bread'], born: '31', until: '63', from: 'Зюдпорт', to: 'Море', ticketDate: '24.11.57', dateYear: 57, flaw: 'date',
  hello: 'Извините. Девушка в белом не приезжала? Я обещал не пропустить, а стою тут и, кажется, пропустил.',
  q: { name: 'Форс, Эмиль. Извините, что тихо. Голос сел, пока ждал.', to: 'До моря. Мы там сняли комнату. Маленькая, зато окно на воду.', date: 'Двадцать четвёртое ноября, сегодня. Она с дневным должна быть. Нет?', photo: 'Воротничок чужой. Извините, свой я для свадьбы берёг.', from: 'Отсюда. На причале работаю. В шторм канат ловил, промок. Ничего, обсохну.' },
  check: { breath: 'Не выходит. Извините. Я ещё раз могу.', eyes: 'Светите, светите. Вдруг она увидит.' },
  vouch: ['Боцман с третьей лодки. Он меня из воды тянул.', 'Тянул. Вытянул. Ты зачем с ним разговариваешь, начальство?'],
  ok: 'Спасибо. Я у окошка постою, ладно? Чтобы сразу заметить.', no: 'Да, конечно. Извините. Я тут на том же месте буду.',
  talk: ['Я ей письмо писал, а пальцы не держат. В варежке писал. Одно слово и вышло. Холодно.', 'Ваша сестра спрашивала меня про поезд. Я сказал, ждите у путей, я тоже жду. Она мне шарф дала. Извините, не вернул.'],
  nb: 'Я [[ему|ей]] место у стенки уступил. Мне и стоя хорошо, извините.', tea: 'Можно я ей оставлю? Она приедет замёрзшая.', gone: 'сошёл до рассвета. На полке сухая белая гвоздика' },
```
```js
groom: { name: "Emil Fors", look: 'm15', g: 'm', rider: 1, kind: 1, signs: { breath: 1, eyes: 1 }, bag: ['photo', 'cloth', 'bread'], born: '31', until: '63', from: "Sudport", to: "The Sea", ticketDate: '24.11.57', dateYear: 57, flaw: 'date',
  hello: "Sorry. Has a girl in white come through? I promised I wouldn't miss her, and I think I have.",
  q: { name: "Fors. Emil. Sorry, I'm quiet. Lost my voice waiting.", to: "The sea. We've taken a room there. It's tiny, but the window's on the water.", date: "Twenty-fourth of November, today. She'd be on the afternoon one. No?", photo: "That's a borrowed collar. Sorry. I was keeping mine for the wedding.", from: "Here. I work the quay. Went after a rope in the storm and got wet. I'll dry off." },
  check: { breath: "It won't come. Sorry. I can try again.", eyes: "Go on, shine it. She might see." },
  vouch: ["The bosun off boat three. He pulled me out of the water.", "I pulled him out, aye. Why are you talking to him, conductor?"],
  ok: "Thank you. Can I stand by the window? So I see her straight away.", no: "Of course. Sorry. I'll be here, same spot.",
  talk: ["I tried to write to her, but my fingers wouldn't hold. Did it in mittens. Only one word came out right. Cold.", "Your sister asked me about a train. I said wait by the line, I'm waiting too. She gave me her scarf. Sorry, I never gave it back."],
  nb: "I let [[him|her]] have the wall side. I'm fine standing, sorry.", tea: "Can I leave it for her? She'll be frozen when she gets in.", gone: "got off before dawn. There's a dry white carnation on the bunk" },
```

**leftBy**
- ebba: «Это кассирша, с подножки! Я с билетом, значит, имею право! Откройте!» / “Ticket office here, on the step! I've got a ticket, so I've got a right! Open up!”
- lightman: «Маяк на подножке. Считаю до девяти, потом рука отпустит.» / “Lighthouse, on the step. I'm counting to nine, then my hand lets go.”
- doctorR: «Врач. У вас один лишний дышит.» / “Doctor. One too many of you is breathing.”
- groom, groomR: «Извините, это я. Я подумал, может, она уже у вас.» / “Sorry, it's me. I thought she might be on board already.”

### Нора в пути, ночь 5 (ход от Стилле)
Сначала `final.mirror[0]`, затем:
- «Тепло у вас. А я всё думала, как там внутри.» / “It's warm in here. I always wondered what it was like inside.”
- «Ты садись. Нет? Ну стой. Я тоже первое время не могла сесть.» / “Sit down. No? Stand, then. I couldn't sit either, at first.”

### Нора, ночь 6
- **О себе:** «Варежку сниму, ты не смотри. Пальцы сами гнутся, будто лопату держат.» / “I'm taking my mitten off, don't look. They bend by themselves, as if the shovel's still there.”
- **О себе:** «Я в поезде семь лет не сидела. Всё у дверей стояла.» / “I haven't sat in a train for seven years. I only ever stood at the doors.”
- **О Робине:** «Ты фуражку поправляешь. Дома ты её поправляешь, когда врёшь.» / “You're straightening your cap. At home you do that when you're fibbing.”
- **О Робине:** «Тебе говорят «не лижи поручень». И кто потом полдня стоит на морозе с языком?» / “You get told, don't lick the rail. And who's stood there half the day, stuck by the tongue?”
- **О дороге:** «Рыбой пахнет. Мама говорила: чуешь рыбу, застёгивай пальто.» / “I can smell fish. Mum used to say, if you smell fish, do your coat up.”
- **О попутчиках:** «Я одного откопала, а он спрашивает, не опоздал ли. Сказала, что успел.» / “I dug one out once and he asked if he was late. I told him he'd made it.”

### События ночи 6
| Время | Что происходит |
|---|---|
| 23:20 | Нора: `final.mirror[1]`, если комендант уже проверил |
| 00:10 | Эбба (ниже) |
| 01:40 | Обход доктора, если Брем в вагоне. Если отказали, он стучит два раза |
| 03:00 | Один удар в дверь: портовый патруль. «Патруль. У вас на крыше шестеро сидят. Это ваши?» / “Port patrol. There's six people sat on your roof. They with you?” Отдаёт батарейку и уходит, глядя вверх |
| 05:00 | обычная охота под утро |
| 05:45 | Эмиль у окна: «Рассвет. Дневной скоро. Извините, я выйду встречу.» / “It's getting light. The afternoon one's due. Sorry, I'll go and meet her.” |

**Эбба, Тим довезён.** Утром он стоит на перроне у саней, она показывает ему два билета.
- Тим: «Мам, ты долго.» / “You took ages, Mum.” Эбба: «Очередь была.» / “There was a queue.”

**Эбба, Тим не довезён.** Она зовёт в купе: «Вы на меня не смотрите. Значит, видели его?» / “You're not looking at me. So you did see him?”
- «Сказать правду» / “Tell her”: «Билет его возьмите. Мне два не нужно.» / “Take his ticket. I don't need two.” Помощь +1. Утром она уходит, ночью 7 её нет.
- «Не видел{|а} такого» сразу выдаёт пол, поэтому кнопка «Сказать: не было» / “Say he never came”: «Значит, следующим едет. Ну и хорошо.» / “He'll be on the next one, then. Good.” Ночью 7 она помогает, а в «Море» остаётся у рельсов с двумя билетами и на воду не смотрит.

**Обход доктора.** Из купе слышно: «Дышите. Не дышите. Не дышите.» / “Breathe in. Hold it. Hold it.” Брем стоит над соседом, рука на его запястье, у соседа пропал пар.
- «Посветить в лицо» / “Shine the light”: стоит заряд, Брем садится до утра.
- «Послушайте лучше меня» / “Listen to me instead”: крупно его пальцы на твоём запястье. «Тишина. Какая хорошая тишина. Не вставайте.» / “Silence. Lovely silence. Don't get up.” Сосед жив, заряд цел, но печка за это время теряет одно деление.
- Ничего не сделал за 20 секунд: сосед погибает.

---

# B. НОЧЬ 7. ПЕРЕГОН К МОРЮ (18.01.58)

**Место.** Вечер, причальная ветка Зюдпорта: тот же перрон, но темнее, без лавки. Стоянка 90 секунд, документы не проверяют. Довезённые подходят сами и садятся.
- Первый из них: «Сани дальше не идут, у моря снега нет. Возьмёте обратно?» / “The sleighs won't go any further, there's no snow by the sea. Take us back?”

### nights[6]
**radio**
1. «Седьмой, станций больше не будет. Все, кого вы не пустили, идут за поездом. Я их слышу.» / “Car seven, no more stations. Everyone you turned away is walking behind the train. I can hear them.”
2. «Дверь, печка, свет. В одиночку не успеть. Зовите тех, кого довезли.» / “The door, the stove, the light. You can't do it alone. Call the ones you brought through.”
3. «Рассвет в шесть. Если ночью услышите меня и я скажу «выходите», это не я. Наверное. Конец связи.» / “Dawn's at six. If you hear me tonight and I say get off, it isn't me. I think. Over and out.”

**news**
- «Попутчики ломятся по очереди: в дверь, к печке, к лампам, к людям.» / “The riders come in turns: at the door, the stove, the lamps, the passengers.”
- «Кого довёз, тот поможет. Каждый один раз за ночь.» / “Anyone you brought through will help. Once each.”
- «Нет помощника — справляйся сам: замок, уголь или заряд.» / “No helper? Then it costs you a lock, some coal or a charge.”
- «Радио может врать.» / “The radio may lie.”

**tasks**
- p6: «Забери своих с причала. Поезд уходит через полторы минуты.» / “Pick up your people from the quay. The train leaves in a minute and a half.”
- wait6: «Держись до шести. Зови на помощь тех, кто едет с тобой.» / “Hold on till six. Call on the people riding with you.”

### Как играется
Восемь волн, у каждой свой пост: ДВЕРЬ, ПЕЧКА, СВЕТ, ЛЮДИ. На экране кнопка «Позвать: Гуннар», если человек с этого поста есть. Нет его, платишь сам: замок (дверь), уголь (печка), заряд (свет), 15 секунд рядом с людьми (люди). Нечем платить за дверь: концовка knock. За остальное: минус пассажир. Густав топит печку при любом раскладе, один раз.

| Время | Пост | Кто пришёл и что говорит |
|---|---|---|
| 23:40 | ДВЕРЬ | Второй Густав: «Ты, что ль, новый проводник? Открывай. Вот это красная печка.» / “So you're the new conductor? Open up. This here's the red stove.” Настоящий Густав от печки: «Громче меня орёт, паршивец.» / “Cheeky sod's louder than me.” |
| 00:30 | ПЕЧКА | Сельма открывает окно в коридоре: «Окошко я не закрою. Мне не дует.» / “I'll leave the window open. I don't feel the draught.” |
| 01:20 | СВЕТ | Освальд выкручивает лампы: «Экономия. По третьему пункту свет вам не положен.» / “Economy. Under clause three, you're not entitled to light.” |
| 02:10 | ДВЕРЬ | Марта, стук идёт из-под пола: «Муж уже под вагоном. Спрашивает, какое купе ваше.» / “My husband's under the car already. He's asking which compartment is yours.” |
| 03:00 | ЛЮДИ | Радио голосом Робин: «Говорит проводник седьмого. Приехали. Выходите по одному, вещи оставьте.» / “This is the conductor of car seven. We're here. Get off one by one, leave your things.” Люди встают |
| 03:50 | СВЕТ | Во всех окнах одно лицо в твоей фуражке. Без слов, стёкла дрожат |
| 04:40 | ПЕЧКА | Доктор Брем (если был отказ или высадка, иначе любой высаженный): «Больным вредно тепло. Я убавлю.» / “Heat is bad for the patients. I'll turn it down.” |
| 05:20 | ДВЕРЬ | Молодая Нора: «Робин, холодно. Ты же одну меня уже пускаешь. Пусти и вторую.» / “Robin, I'm cold. You've already let one of me in. Let the other one in too.” Нора из купе: «Это мне отвечать? Нет. Это тебе.» / “Do I answer that? No. That's yours.” |

**Последний выбор, 05:40.** Стук прекратился. Попутчики стоят у подножки в снегу, никто не ломится. Берта (или незнакомый старик, если её нет): «Они погреться, деточка. Их всего-то погреться.» / “They only want a warm, dear. That's all it ever was.”
- «Отдать уголь в восьмой вагон» / “Give the coal to car eight”: уходит весь уголь, печка в седьмом остаётся на одном делении, все живые садятся в два купе. Помощь +2. В «Море» они сходят на песок следом за пятерыми.
- «Закрыть засов» / “Bolt the door”: уголь и тепло остаются. Помощь не меняется. В «Море» они стоят на насыпи за поездом и дальше не идут.

### Нора, ночь 7
- **О себе:** «Лопату у Стилле оставила. Теперь руку прислонить не к чему.» / “I left the shovel at Stille. Now I've nothing to lean on.”
- **О себе:** «Спать боюсь. Проснусь, а там опять январь.» / “I'm scared to sleep. I'll wake up and it'll be January again.”
- **О Робине:** «Санки помнишь? Кричишь мне «держись», а держаться там не за что. Вот и зуб.» / “Remember the sled? You yelled “hold on”, and there was nothing to hold on to. Hence the tooth.”
- **О Робине:** «Когда тебе страшно, ты считаешь вагоны. Вслух. Ты сейчас считаешь.» / “When you're scared, you count train cars. Out loud. You're doing it now.”
- **О дороге:** «Слышишь, стук мягче? Под шпалами песок пошёл.» / “Hear that? The wheels have gone soft. That's sand under the sleepers.”
- **О попутчиках:** «Вон тот, крайний, каждую зиму стоял у моей ямы. Один раз лопату подал.» / “That one on the end stood by my hole every winter. Passed me the shovel once.”

05:55, рассвет в щелях инея, стук стихает. Нора достаёт стекло: `final.mirror[2]`, «Вот твоё стекло. Дыхни.»

---

# C. ПОМОЩЬ В НОЧЬ 7

| Кто | Пост | Действие | Реплика |
|---|---|---|---|
| Гуннар | ДВЕРЬ | встаёт спиной к двери, дверь перестаёт дрожать | «Я постою. Вы проходите, я живот втяну.» / “I'll stand here. Squeeze past, I'll breathe in.” |
| Йонас | ДВЕРЬ | заклинивает ручку веслом | «Весло в засов, и пусть качает. Не такое течение держали.» / “Oar through the bolt, let it rock. I've held worse currents.” |
| Фальк | ДВЕРЬ | прикладывает к двери бланк | «Именем дороги: посадка окончена! И… отойдите от двери, прошу.» / “By order of the railway, boarding is closed! And… do step back, please.” |
| Ульрика | ДВЕРЬ | толкает дверь плечом | «Локти наружу, плечо вперёд! Я лёд так пробивала!» / “Elbows out, shoulder in! That's how I went through the ice!” |
| Бруно | ДВЕРЬ | подпирает дверь чемоданом с ведомостями | «Ведомости за семь лет. Сорок кило. Наконец-то пригодились.» / “Seven years of ledgers. Forty kilos. Useful at last.” |
| Стефан | ПЕЧКА | берёт ведро, сыплет уголь | «Сядь. Смена моя.» / “Sit down. My shift.” |
| Петтер | ПЕЧКА | лезет к трубе, тяга возвращается | «Тяга дохлая, там шапка застряла! Всё, тянет!» / “No draught, there's a hat stuck up there! Right, she's pulling!” |
| Тим | ПЕЧКА | суёт в топку книжку | «Это арифметика. Её не жалко, честно!” / “It's my sums book. I don't mind, honest!” |
| Эйнар | ПЕЧКА | распахивает шубу у печки, гул | «Девочки, погудите людям. Вот так, потеплело.» / “Hum for them, girls. There, that's warmer.” |
| Линнея | ПЕЧКА | рвёт подол, затыкает щель в окне | «Подола много, а дует тут! Он и без подола меня узнает.» / “Plenty of hem, and there's a draught! He'll know me without it.” |
| Густав | ПЕЧКА | кидает лопату угля | «Не жалей, не жалей. Сегодня можно.» / “Don't be stingy. Not tonight.” |
| Ханна | СВЕТ | вспышка в окно, лица отшатываются | «Все смотрим сюда! Ага, не любите.» / “Everyone look at me! Ha, don't like that, do you.” |
| Торстен | СВЕТ | поворачивает лампу к окну, мигает ею | «Семь, восемь, девять. Вот вам.» / “Seven, eight, nine. There you are.” |
| Тора | СВЕТ | поднимает фонарь стрелочницы | «Мой не гаснет, я проверяла. Прочь с путей!» / “Mine doesn't go out, I've checked. Get off the line!” |
| Ида | ЛЮДИ | поёт, люди садятся обратно | «Сядьте, милые, это ещё не антракт.» / “Sit down, darlings, it isn't the interval yet.” |
| Нина | ЛЮДИ | берёт ближайшего за запястье | «Сядьте. Считаем вместе: раз, два. У вас есть что считать.» / “Sit. Count with me: one, two. See, there's something to count.” |
| Отто | ЛЮДИ | показывает на динамик | «Коллеги, заметьте: этот голос не делает вдоха! Садимся.» / “Colleagues, observe: that voice never takes a breath! Do sit down.” |
| Доротея | ЛЮДИ | выдёргивает шнур радио | «Абонент ошибся номером. Разъединяю.» / “Caller has the wrong number. Disconnecting.” |
| Маркус | ЛЮДИ | раздаёт горячие полотенца | «Куда в мороз с мокрой головой? Сели. Полотенце на лицо.» / “Out in that frost with wet hair? Sit. Towel on your face.” |
| Берта | ЛЮДИ | натягивает нитку поперёк прохода | «Нитку мне не порвите, милые. Обойдёте? Вот и посидите.» / “Don't snap my wool, dears. Can't get round? Sit down, then.” |
| Эбба | ЛЮДИ | загораживает тамбур | «Касса закрыта. Никто никуда не едет, значит, сели.» / “Ticket office is shut. Nobody's going anywhere, right? Sit.” |
| Безымянный | любой | встаёт рядом с тобой | «Вы мне ночью чай приносили. Что держать?» / “You brought me tea that night. What do I hold?” |

Эмиль не помогает: он стоит у окна и ищет белое платье. Если Линнея в вагоне, она подходит и встаёт рядом. Освальд и Брем всегда среди нападающих.

---

# 2. КОНЦОВКИ СЦЕНАМИ

## SEA. «Море», около 80 секунд
**План 1. Стекло, 10 с.** Вагон 7, купе Норы. Крупно твои руки со стеклом. Выдох, `mirror1` → `mirror3`. Пар держится. Звук: выдох, колёса тише.
- Нора: «Не сходит. Робин, оно не сходит.» / “It's staying. Robin, it's staying.”

**План 2. Капель, 8 с.** Коридор, камера едет от печки к окну. Иней сползает со стекла вниз, с потолка капает в кружку. За окном серое, оно шевелится (`view = 2`). Густав закрывает дверцу печки, вытирает шею.
- Густав: «Хорош. Больше не подкидывай.» / “That'll do. No more coal.”

**План 3. Рельсы, 9 с.** Берег. Камера лежит на песке между рельсами: они уходят под песок в двух шагах от объектива. Из дюн выезжает паровоз, тормозит, пар накрывает кадр. Последний стык, потом только волны. Без слов.

**План 4. Сходят, 19 с.** Открывается дверь седьмого. Камера медленно едет вдоль вагона, на песке остаются следы. Мимо проходят до четырёх довезённых, каждый с жестом и строкой из списка судеб. Остальные выходят без слов. Первой, если есть, идёт Нина: берёт тебя за запястье.
- Никого из именных нет: пассажир снимает шапку. «Тут шапка не нужна, гляди-ка.» / “Look at that. Don't need a hat.”

**План 5. Восьмой, 10 с.**
- Стрелка переведена: дверь восьмого, сходят Берта, Густав и трое незнакомых. Камера внизу, у их ног: следов нет. Берта протягивает варежку в объектив, твоя рука берёт. Берта: «Довязала, деточка.» / “Finished it, dear.” Они идут к воде, волна проходит под ногами и не разбивается.
- Отдал уголь: за ними молча сходят остальные. Засов: те стоят на насыпи, у крайнего снята шапка.
- Стрелка не переведена: за поездом пустые рельсы. Варежки достаёт Нора: «Берта просила. Сказала, ты поймёшь.» / “From Berta. She said you'd know.”

**План 6. Письмо, 9 с.** Крупно твои руки: билет, карандаш, на обороте «Доехали. Р.» / “Got here. R.” Рука протягивает билет, Нора берёт, читает, складывает вчетверо, прячет в варежку.
- Нора: «Семь лет ни строчки. Ну вот.» / “Seven years, not a line. There we are.”

**План 7. Последний кадр, 15 с.** Со спины: Робин вешает фуражку на буфер и идёт к воде. За Робин на песке следы. Нора идёт рядом. Паровоз даёт гудок. Пауза. В дюнах воет собака. Обе головы поворачиваются.
- Нора: «Крендель?» / “Pretzel?”
- Камера опускается к песку. Две цепочки следов к воде, а между ними, от самых дюн, мелкие собачьи. Волна наливает в них воду. Собаку не показывать. Держать 5 секунд.

После кадра идут титры на фоне моря: имя довезённого и его строка. Их можно пропустить.

**Карточка:** «Проводник Робин Вейн сошёл» выдаёт пол, поэтому: «Вагон № 7 прибыл к морю девятнадцатого января 1958 года.» / “Car No. 7 reached the sea on the nineteenth of January, 1958.”
**Подсказка:** «Есть и другой проводник: тот, кто довёз слишком мало. Он в варежках.» / “There's another conductor, one who brought too few through. That one wears the mittens.”

### Судьбы (план 4 и титры)
| Кто | Жест | Строка |
|---|---|---|
| Тим | тащит санки, рядом Эбба | «Мам, я проводнику полбуханки должен. Осталась корка.» / “Mum, I owe the conductor half a loaf. There's only crust left.” |
| Ида | прижимает руку к горлу, пробует ноту | «Слышали? «Ля»! Оттаяла, голубушка.» / “Hear that? Top A! Thawed out, the darling.” |
| Нина | держит твоё запястье | «Шестьдесят восемь. Вот теперь похоже на пульс.» / “Sixty-eight. Now that's what I call a pulse.” |
| Отто | листает тетрадь | «Двадцать лет работы, коллега. Одну строчку придётся вычеркнуть.» / “Twenty years' work, colleague. I shall have to cross out one line.” |
| Бруно | ставит галочку | «Прибыло, сверено, расхождений нет. Впервые в моей практике.» / “Arrived, checked, no discrepancies. A first in my career.” |
| Фальк | закрывает папку | «Рельсы тут кончаются. Мой участок тоже. Кто-нибудь умеет отдыхать?» / “The rails end here. So does my district. Does anyone know how to rest?” |
| Йонас | мочит пальцы, пробует | «Солёная. Ну, поглядел. Ещё погляжу.» / “Salty. Well, I've seen it. I'll see a bit more.” |
| Стефан | стучит по рельсу два раза, слушает | «Никто не отвечает. Ну и слава богу.» / “Nobody knocking back. Thank God for that.” |
| Маркус | проводит рукой по волосам | «Ветер стрижёт. Криво, зато всех сразу.» / “The wind's cutting hair. Crooked, but it does everyone at once.” |
| Эйнар | распахивает шубу | «Ну, девочки, летите. Да куда ж вы… обратно за пазуху?» / “Off you go, girls. Where are you… back in the coat?” |
| Линнея | стоит у воды в белом, рядом Эмиль, если он сел | «Ой, подол! А, пусть мокнет.» / “Oh, my hem! Oh, let it.” |
| Доротея | прикладывает ракушку к уху | «Алло? Соединяю.» / “Hello? Putting you through.” |
| Ханна | поднимает аппарат на тебя и Нору | «Вы двое, у воды! Замрите. Всё, есть.» / “You two, by the water! Hold still. Got it.” Снимок «двое у моря» потом виден в меню |
| Петтер | умывается | «Мать честная, я рыжий!» / “Blimey, I'm ginger!” |
| Ульрика | уже по колено в воде | «Дрянь водичка, плюс два! Кто со мной?» / “Terrible, two above zero! Who's coming in?” |
| Гуннар | упирается в буфер | «Я его от воды отодвину. Вдруг кому обратно.» / “I'll just move it back from the water. Someone might want to go home.” |
| Тора | сидит на рельсе, фонарь рядом | «Дальше стрелок нет? Тогда посижу.» / “No more points after this? I'll sit down, then.” |
| Берта | садится на подножку, руки пустые | «Довязала, а руки всё петли ищут.» / “All finished, and my hands keep looking for the stitches.” |
| Густав | стоит спиной к остывшей печке | «Красная погасла. А мне тепло, вот ведь.» / “Red one's gone out. And I'm warm. Fancy that.” |
| Торстен | лицом к дальней башне, вспышка | «Восемь… девять. Есть. Кто-то зажёг.» / “Eight… nine. There. Somebody's lit it.” |
| Эбба (Тим погиб, ей солгали) | стоит у рельсов с двумя билетами | «Следующим приедет. Я подожду, значит.» / “He'll be on the next one. I'll wait, then.” |
| Эмиль | рукав в инее, Линнея держит его за рукав | «Извини, я опоздал. Воротничок зато чистый.» / “Sorry I'm late. The collar's clean, though.” |
| Освальд (только если отдал уголь) | листает договор, листы уносит в воду | «Море мы не страхуем. Оно всё время уходит.» / “We don't insure the sea. It keeps leaving.” |

## KEEPER. «Последний проводник», около 45 секунд
**План 1, 9 с.** Крупно стекло, `mirror0`. Нора протирает его рукавом и подаёт снова. Выдох. Чисто.
- Нора: «Ещё раз. Посильнее.» / “Again. Harder.”

**План 2, 8 с.** Крупно твои руки. Нора кладёт в них варежки с буквой «Р», ты надеваешь. Пауза, стук колёс.
- Нора: «Эти не теряй.» / “Don't lose these ones.”

**План 3, 11 с.** Берег. Люди сходят на песок, следы. Нора спрыгивает последней и оборачивается. Камера за спиной Робин, в дверях: фуражка, варежка на поручне. Порог подножки не переступаешь.
- Нора: «Двенадцатого буду в Винтерхольме. С чаем.» / “I'll be in Winterholm on the twelfth. With tea.”

**План 4, 6 с.** Поезд пятится в дюны, на стекло снова ложится снег. Нора одна у воды, за ней одна цепочка следов. Варежка закрывает дверь. Без слов.

**План 5, 12 с.** Винтерхольм, `perron0`. Часы над перроном идут. Двое у вагона, один не решается. Из двери протягивается рука в варежке.
- Пассажирка соседу: «В варежках. Значит, можно.” / “Mittens on. We're all right with this one.”
- В конце перрона Нора отвинчивает термос, из него идёт пар. Она поднимает кружку. Последний кадр: пар проплывает мимо стекла вагона, и стекло на секунду мутнеет.

**Карточка:** «Каждый год двенадцатого января в Винтерхольме кто-то приносит к поезду горячий чай.» / “Every twelfth of January, someone in Winterholm brings hot tea to the train.”
**Подсказка:** «Довези больше живых, никого не бросай и помогай по ночам: стекло запотеет.» / “Bring more people through, leave no one, help at night, and the glass will fog.”

## FAKE. «Попутчица», около 28 секунд
**План 1, 7 с.** Купе у Стилле, поезд трогается. Молодая Нора сидит и не моргает. За её плечом, снаружи, вровень с окном идёт женщина с лопатой и стучит по стеклу ладонью. Отстаёт.
- Молодая Нора, не оборачиваясь: «Не смотри. Там никого.» / “Don't look. There's nobody there.”

**План 2, 6 с.** Крупно руки. Её ладонь протянута, твоя рука отдаёт свисток.
- «Дай подержать.» / “Let me hold it.”

**План 3, 6 с.** Она подносит свисток к губам, щёки надуваются. Ни звука. По всему коридору сами открываются двери купе.

**План 4, 5 с.** Утро, чужой перрон. В дверях она в твоей фуражке, перед ней очередь.
- «Билетов не надо. Заходите все.» / “No tickets needed. Everyone come in.”

**План 5, 4 с.** Стилле, ставня ларька. Обмороженная рука мелом ставит рядом с семью зарубками восьмую. Снимает со стены лопату.

**Карточка:** «Нора Вейн вернётся к Стилле через год, как всегда.» / “Nora Vane will be back at Stille next year, as always.”
**Подсказка:** «Спроси обеих про собаку и посмотри, кто из них постарел.» / “Ask them both about the dog, and see which one has aged.”

## LOOP. «Круг», около 30 секунд
**План 1, 7 с.** Стилле. Твоя рука закрывает дверь. В окне перрон едет назад. В дальнем конце женщина втыкает лопату в снег и идёт за поездом. Перрон кончается, она останавливается на краю.
- Нора, еле слышно через стекло: «Седьмой! Стойте!» / “Car seven! Stop!”

**План 2, 7 с.** Пустой коридор, лампы мигают. Щелчок радио. Звучит **запись первой ночи** без переозвучки: «Седьмой, говорит начальник поезда. Кто замёрз насмерть и сам этого не знает, тот попутчик.»

**План 3, 6 с.** Печка. Густав оборачивается так, будто видит тебя впервые. Тоже **старая запись**: «Ты, что ль, новый проводник?»

**План 4, 10 с.** Винтерхольм, `perron0`. Часы на четырёх, календарь «12 января». На скамье фуражка, на ней свежий снег. Твоя рука берёт её, отряхивает и уходит вверх, за кадр. Козырёк опускается сверху в объектив. За ним сама открывается дверь седьмого вагона.

**Карточка:** «Требуется проводник в вагон № 7. Фуражка прилагается.» / “Conductor wanted, car No. 7. Cap provided.”
**Подсказка:** «У Стилле дойди до конца перрона, там кто-то копает снег. Уезжай только с ней.» / “At Stille, walk to the far end, where someone is digging. Don't leave without her.”

## FIRED. «Третий выговор», около 27 секунд
**План 1, 5 с.** Коридор, лампочка радио.
- Радио: «Три выговора, седьмой. Сдайте фуражку.» / “Three reprimands, car seven. Hand in your cap.”
- В Зюдпорте вместо радио Стааль: «Три выговора. Фуражку мне, сами за верёвку.» / “That's three. Cap to me, you behind the rope.”

**План 2, 5 с.** Перрон, крупно руки. Ты протягиваешь фуражку, её берут руки в твоих же манжетах с нашивкой «Вейн».

**План 3, 6 с.** Дверь закрывается. Твоя рука стучит столько раз, сколько стучат люди в эту ночь: в первые три ночи два, потом один.

**План 4, 6 с.** За стеклом проводник в фуражке, лицо в тени козырька. Прикладывает к окну зеркальце.
- «Дыхните.» / “Breathe.”
- `mirror0`, чисто. Щёлкает засов.

**План 5, 5 с.** Поезд уходит, свет окон пробегает по снегу. Робин со спины, без фуражки. На перроне стоят люди в снегу. Крайний делает шаг в сторону, освобождая место.
- «Вставайте к нам. Тут не дует.» / “Come and stand with us. It's out of the wind.”

**Карточка:** «Поезд ушёл по расписанию, которого нет.» / “The train left on schedule. There is no schedule.”
**Подсказка:** «Сверяй бумаги до посадки. Один выговор можно снять в лавке за двадцать пять лютов.» / “Check the papers before you let them on. A shop can clear one reprimand for twenty-five luts.”

## KNOCK. «Стук», около 26 секунд
**План 1, 6 с.** Конец коридора, дверь тамбура. Три удара (с ночи 4 может быть два). Твоя рука отодвигает засов.

**План 2, 5 с.** Дверь открыта. Снаружи пусто, метёт. Камера опускается: по полу внутрь идут мокрые следы. Одни, вторые, десятые. Людей нет.

**План 3, 6 с.** Лампы мигают. Коридор полон: стоят плечом к плечу и стряхивают снег с шапок.
- Ближний: «Мы тихонько. Вы и не заметите.» / “We'll be quiet. You won't know we're here.”

**План 4, 5 с.** Две руки снимают фуражку прямо с объектива. Поворот: в фуражке чужое лицо.
- «Добрый вечер. Ваш билет?» / “Good evening. Your ticket?”

**План 5, 4 с.** Снаружи поезд уходит в метель. В каждом окне одинаковая фуражка.

**Карточка:** «Утром в седьмом вагоне оказалось тридцать проводников.» / “By morning, car seven had thirty conductors.”
**Подсказка:** «Считай удары: сколько раз стучат люди, скажет радио.» / “Count the knocks. The radio tells you how many people make.”

### Вариант «Свет погас», около 24 секунд
**План 1, 5 с.** Коридор, луч фонаря дрожит. Щелчок, темно. Ещё щелчок. Ещё.
**План 2, 6 с.** Темнота. По краям кадра растёт иней. Рядом кто-то медленно втягивает воздух и не выдыхает.
**План 3, 6 с.** Лампа вспыхивает на миг: лицо вплотную. Рука берёт фуражку.
- «Отдохните. Я сам похожу.» / “Have a rest. I'll do the rounds.” У женского лица «Я сама похожу.»
**План 4, 7 с.** Коридор под утро, камера с пола. Фигура в фуражке идёт от купе к купе с погасшим фонарём и пробует ручки.
- Пассажир из-за двери: «Проводник, это вы?» / “Conductor, is that you?”
- Она: «Это я.» / “It's me.” Дверь открывается.

**Карточка:** «До рассвета оставалось меньше часа.» / “Dawn was less than an hour away.”
**Подсказка:** «Береги заряд к утру: луч отгоняет попутчика. Батарейки продают на станциях.» / “Save your charge for the hour before dawn: the beam drives riders off. Shops sell batteries.”

## EMPTY. «Пустой вагон», около 27 секунд
**План 1, 5 с.** Печка. Последний уголёк гаснет. Рядом пустое ведро.
**План 2, 7 с.** Камера идёт мимо купе. В первом кружка, чай застыл с ложкой. Во втором одна варежка. В третьем смятая постель, на подушке иней. Людей нет.
**План 3, 6 с.** Твоё купе, камера смотрит на дверь изнутри. В коридоре дёргают ручки: дальняя, ближе, ещё ближе. Твоя опускается. Замирает.
- Из-за двери: «Проводник? У вас ещё тепло?» / “Conductor? Is it still warm in there?”
**План 4, 9 с.** Рассвет, полустанок. У вагона возница (look m03), пар изо рта, стопка одеял на руках. Дверь вагона открывается. Никто не выходит.
- Возница: «Ну, скольких забирать?» / “Right, how many have you got?”
- Ждёт. Кладёт одеяла обратно в сани.
- В ночь 7 вместо саней берег: дверь открыта, на песке ни одного следа.

**Карточка:** «Сани ушли пустыми.» / “The sleigh went back empty.”
**Подсказка:** «Довези до утра хотя бы одного: сомнительных сажай отдельно и запирай купе.» / “Get even one through to morning. Put the doubtful ones on their own and lock the door.”

---

# D. ЛИЧНОЕ ДЕЛО ПРОВОДНИКА / CONDUCTOR'S RECORD

Экран после концовки: бланк с нашивкой «Вейн». Строки сверху вниз: ночей в пути, довезено, осталось на перронах, помощников в последнюю ночь, выговоры, концовка. Внизу штамп со званием, ниже отметки. Звание сверяют сверху вниз с пятого, ставят первое подходящее. Очки = `score()`.

| № | Звание | Условие | Строка |
|---|---|---|---|
| 1 | «Сменщик» / “Stand-in” | всё остальное | «Фуражку вернуть, свисток почистить.» / “Return the cap. Clean the whistle.” |
| 2 | «Проводник» / “Conductor” | довезено 6+ | «Печку топит, двери закрывает. Замечен за разноской чая.» / “Keeps the stove lit and the doors shut. Has been seen carrying tea.” |
| 3 | «Старший проводник» / “Senior Conductor” | пройдено Стилле с настоящей Норой, довезено 12+ | «Пассажиры спрашивают этот вагон по номеру.» / “Passengers ask for this car by number.” |
| 4 | «Хозяин седьмого вагона» выдаёт пол, поэтому «Седьмой вагон» / “Car Seven” | keeper или sea, очки 30+ | «Стааль просила передать: стекло можете не протирать.» / “Staal says you needn't wipe the glass.” |
| 5 | «Легенда шестьсот тринадцатого» / “Legend of the 613” | sea, очки 45+, высаженных живых 0 | «По бумагам такого поезда нет. Подпись: ревизор Фальк, лично.» / “On paper, no such train exists. Signed in person, Inspector Falk.” |

**Отметки**
1. **«Полбуханки» / “Half a Loaf”.** Купить Тиму билет и довезти его. «В кармане кителя крошки.» / “There are crumbs in your coat pocket.”
2. **«Без опозданий» / “Nobody Left”.** Ни одного живого не осталось на перроне. «Гудрун вымыла восемнадцатую миску.» / “Gudrun has washed an eighteenth bowl.”
3. **«Красная печка» / “The Red Stove”.** Печка ни разу не погасла. «Густав говорит: не жалко.» / “Gustav says you weren't stingy.”
4. **«Почерк» / “Handwriting”.** Все четыре страницы журнала. «Буква «Р» везде с одним и тем же хвостиком.» / “The R has the same tail on every page.”
5. **«Чистое стекло» / “Clear Glass”.** Честно дыхнуть у коменданта. «Стааль записала: насморка нет.» / “Staal's note: no sign of a cold.”
6. **«Стрелка» / “The Points”.** Повернуть рычаг в паровозе. «Тора просит смазать, раз уж взялись.» / “Tora says grease it, while you're at it.”
7. **«Полный вагон» / “Full Car”.** Десять помощников в ночь 7. «Сесть негде. Гуннар стоит.» / “Nowhere to sit. Gunnar is standing.”
8. **«Их бы погреть» / “A Warm for Everyone”.** Отдать последний уголь в восьмой вагон. «Утром ведро вернули. Вымытое.» / “The bucket came back in the morning. Washed.”

---

# ЧТО НУЖНО СДЕЛАТЬ ИЗ ГРАФИКИ И ЗВУКА

- Комната «берег моря» (одна новая). Перрон Зюдпорта: переделка `perron0` с верёвкой и лодкой Йорун.
- Крупные планы: фуражка (отдать, снять с объектива, взять со скамьи), варежки с «Р», билет с надписью «Доехали. Р.», мел и восьмая зарубка.
- Собачьи следы на песке. Санки как предмет.
- Звуки: волны, чайки, портовый гудок, капель, собачий вой, щелчок пустого фонаря.
- Флаги в сохранение: `home`, `glass` (честно или термос), `coal8`, `timTruth`, `coldEver` (печка гасла), `helpers`.
