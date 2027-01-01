# Звуки игры: откуда взяты

Все звуки предметов, шагов, дверей, поезда, ветра и дыхания — живые записи, а не синтез. Лицензия у всех **CC0** (общественное достояние): можно в платной игре, указывать автора не обязательно.
Собирает их `art/sounds.py` (обрезка, громкость, смешивание) в `godot/snd/`; готовые файлы лежат в git, поэтому для сборки игры скачивать ничего не нужно.

```
IA=<папка с записями archive.org> OGA=<папка с наборами OpenGameArt> VSCO=<VSCO 2 CE> OUT=godot/snd python3 -I art/sounds.py [имена]
```

`art/bake.js snd` эти файлы не трогает. Речь тех, у кого нет озвучки, — `voice/babble.py` (см. `voice/README.md`).

## archive.org

Коллекции: USC Optical Sound Effects Library («Red Library», «Gold Tape») и «The Designer's Choice UCS Collection» (Nicholas Judy).

- [`Designers-Choice-Collection-Human`](https://archive.org/details/Designers-Choice-Collection-Human): HMNBrth-Blue Snowball Microphone, CU_Gasp, Long_Nicholas Judy_TDC; HMNBrth-Blue Snowball Microphone, CU_Sigh_Nicholas Judy_TDC; HMNBrth-Blue Snowball Microphone_Breathing, Deep, Inhale, Exhale_Nicholas Judy_TDC; HMNBrth-Blue Snowball Microphone, CU_Gasps, Short, Various_Nicholas Judy_TDC; HMNBrth-Blue Snowball Microphone, CU_Hyperventillating, Crazed Man_Nicholas Judy_TDC; HMNBrth-Blue Snowball Microphone_Panting, Slow_Nicholas Judy_TDC; HMNBrth-Blue Snowball Microphone_Panting, Medium_Nicholas Judy_TDC; HMNMisc-Blue Snowball Microphone_Swallow, Liquid_Nicholas Judy_TDC
- [`Red_Library_Voices_Men_1`](https://archive.org/details/Red_Library_Voices_Men_1): R15-33-Man Out of Breath; R15-52-Man Breathing In and Out; R15-30-Man Breathing Heavily; R21-08-Man Moans; R15-56-Man Groaning in Sleep; R15-46-Man Choking
- [`Red_Library_Voices_Women`](https://archive.org/details/Red_Library_Voices_Women): R15-54-Woman Out of Breath; R15-55-Woman Breathing; R21-31-Woman Moans
- [`GOLD_TAPE_24_Body_Falls`](https://archive.org/details/GOLD_TAPE_24_Body_Falls): G24-11-Single Body Fall on Wood; G24-06-Body Fall on Wooden Floor
- [`Designers-Choice-Collection-Water`](https://archive.org/details/Designers-Choice-Collection-Water): WATRPour_Water Pouring, Into Cup_Nicholas Judy_TDC
- [`Red_Library_Fights`](https://archive.org/details/Red_Library_Fights): R15-19-Muffled Body Fall
- [`Designers-Choice-Collection-Clocks`](https://archive.org/details/Designers-Choice-Collection-Clocks): CLOCKTick-Blue Snowball Microphone, MCU_Wall_Nicholas Judy_TDC; CLOCKTick-Blue Snowball Microphone_Antique, Looped_Nicholas Judy_TDC
- [`GOLD_TAPE_25_Clocks`](https://archive.org/details/GOLD_TAPE_25_Clocks): G25-03-Slow Tick Tock
- [`GOLD_TAPE_55_56_Weather-Wind`](https://archive.org/details/GOLD_TAPE_55_56_Weather-Wind): G55-07-Howling wind; G55-10-Slow Howling Wind; G55-02-Chill Wind
- [`Designers-Choice-Collection-Wood`](https://archive.org/details/Designers-Choice-Collection-Wood): WOODFric-Samsung Galaxy Smartphone, CU_Floorboard, Creak_Nicholas Judy_TDC
- [`Designers-Choice-Collection-Objects`](https://archive.org/details/Designers-Choice-Collection-Objects): OBJOffc-Samsung Galaxy Smartphone_Three Hole Paper Punch, Punch Holes in Paper_Nicholas Judy_TDC; OBJWrite-Blue Snowball Microphone, MCU_Quill, Pen, Writing_Nicholas Judy_TDC; OBJFash-Samsung Galaxy Smartphone, CU_Jacket, Put On, Zip, Unzip, Take Off_Nicholas Judy_TDC; OBJCoin-Samsung Galaxy Smartphone, CU_Nickel, Drop, Spin 01_Nicholas Judy_TDC; OBJCoin-Samsung Galaxy Smartphone, CU_Nickel, Drop, Spin 03_Nicholas Judy_TDC; OBJBag-Samsung Galaxy Smartphone, CU_Paper, Fold, Unfold_Nicholas Judy_TDC; OBJOffc-Blue Snowball Microphone, CU_Stapler, On Paper, No Staple_Nicholas Judy_TDC; OBJBook-Blue Snowball Microphone_Book, Page, Turn 03_Nicholas Judy_TDC; OBJBook-Blue Snowball Microphone_Book, Page, Turn 01_Nicholas Judy_TDC; OBJBook-Blue Snowball Microphone_Book, Page, Turn 05_Nicholas Judy_TDC
- [`GOLD_TAPE_27_Creaks`](https://archive.org/details/GOLD_TAPE_27_Creaks): G27-10-General Wooden Creak; G27-12-Quiet Wooden Creak
- [`GOLD_TAPE_32_Electricity`](https://archive.org/details/GOLD_TAPE_32_Electricity): G32-20-Tuning Radio; G32-19-Short Wave Radio; G32-12-Arc Welding; G32-03-Electrical Sparks
- [`Red_Library_Tools`](https://archive.org/details/Red_Library_Tools): R17-56-Metal Shovel
- [`GOLD_TAPE_39_Miscellaneous`](https://archive.org/details/GOLD_TAPE_39_Miscellaneous): G39-24-Steam Hiss; G39-23-Steam Hiss
- [`GOLD_TAPE_47_48_49_Trains`](https://archive.org/details/GOLD_TAPE_47_48_49_Trains): G48-05-Steam Train Whistle; G48-03-Steam Train Whistle; G48-07-Distant Steam Train Whistle; G47-03-Steam Train Whistle
- [`Red_Library_Trains`](https://archive.org/details/Red_Library_Trains): R20-47-Interior of Moving Train; R20-46-Train Wheels Clicking on Tracks; R17-32-Inside A Train; R16-20-Train Wheels Clacking; R20-33-Train Cars Coupling
- [`Red_Library_Footsteps_1`](https://archive.org/details/Red_Library_Footsteps_1): R10-21-Walking with Boots on Wooden Floor; R10-09-Heavy Boots on Wooden Floor; R10-24-Footsteps on Wooden Floor
- [`Red_Library_Doors`](https://archive.org/details/Red_Library_Doors): R09-25-Door Knocks; R09-41-Opening Shutting and Locking Door; R09-05-Sliding Door; R09-17-Sliding Door Slam; R09-43-Unlocking Door from Inside
- [`GOLD_TAPE_31_Doors`](https://archive.org/details/GOLD_TAPE_31_Doors): G31-11-Knocking on Wooden Door; G31-34-Heavy Sliding Door; G31-09-Light Metal Door; G31-15-Small Metal Door
- [`GOLD_TAPE_28_29_30_Crowds`](https://archive.org/details/GOLD_TAPE_28_29_30_Crowds): G28-05-Low Murmuring Crowd; G29-58-Woman Gasps in Surprise
- [`GOLD_TAPE_53_54_Water`](https://archive.org/details/GOLD_TAPE_53_54_Water): G53-16-Water Drip; G53-04-Wave Hits; G53-01-Quiet Surf
- [`Red_Library_Footsteps_4`](https://archive.org/details/Red_Library_Footsteps_4): R19-07-Footsteps on wood with Leather; R22-31-Footsteps Wood Floor with Creaks
- [`Red_Library_Animals_Dogs`](https://archive.org/details/Red_Library_Animals_Dogs): R01-12-Hound Dog Baying and Howling
- [`Red_Library_Animals_Birds`](https://archive.org/details/Red_Library_Animals_Birds): R04-46-Seagulls at Beach; R01-71-Close up Seagull
- [`Designers-Choice-Collection-Cloth`](https://archive.org/details/Designers-Choice-Collection-Cloth): CLOTHFlp-Blue Snowball Microphone, CU_Flag, Large, Flapping_Nicholas Judy_TDC
- [`GOLD_TAPE_12_Animals`](https://archive.org/details/GOLD_TAPE_12_Animals): G12-13-Dog Howling
- [`Designers-Choice-Collection-Doors`](https://archive.org/details/Designers-Choice-Collection-Doors): DOORHdwr-Samsung Galaxy Smartphone, CU_Door Lock, Locking, Unlocking_Nicholas Judy_TDC
- [`Red_Library_Voices_Men_2`](https://archive.org/details/Red_Library_Voices_Men_2): R19-16-Male Grunts
- [`designers-choice-collection-food-drink`](https://archive.org/details/designers-choice-collection-food-drink): FOODGware-Blue Snowball Microphone, CU_Ceramic Mug Ding 02_Nicholas Judy_TDC; FOODGware-Samsung Galaxy Smartphone, CU_Glass Ding 03_Nicholas Judy_TDC
- [`Red_Library_Foley_Props_2`](https://archive.org/details/Red_Library_Foley_Props_2): R19-11-Set Cup Down on Table
- [`Designers-Choice-Collection-Voices`](https://archive.org/details/Designers-Choice-Collection-Voices): VOXEfrt-Blue Snowball Microphone, CU_Grunts, Efforts_Nicholas Judy_TDC
- [`Designers-Choice-Collection-Gore`](https://archive.org/details/Designers-Choice-Collection-Gore): GOREBlood_Water Bottle Spilling Hard, Bloody, Splash, Splat_Nicholas Judy_TDC; GOREBone-Samsung Galaxy Smartphone, CU_Breaking Bones, Flesh Crunching_Nicholas Judy_TDC; GOREBlood-Blue Snowball Microphone, MCU_Vampire, Suck_Nicholas Judy_TDC
- [`Designers-Choice-Collection-Trains`](https://archive.org/details/Designers-Choice-Collection-Trains): TRNHorn-Samsung Galaxy Smartphone_Distant, In Rain_Nicholas Judy_TDC
- [`Designers-Choice-Collection-Whistles`](https://archive.org/details/Designers-Choice-Collection-Whistles): WHSTMech-Blue Snowball Microphone_Whistle, Pea, Blow, Distant_Nicholas Judy_TDC; WHSTMech-Blue Snowball Microphone, CU_Pea Whistle, Blowing_Nicholas Judy_TDC
- [`Red_Library_Bells_Horns_Whistles`](https://archive.org/details/Red_Library_Bells_Horns_Whistles): R20-36-Boat Steam Whistle; R24-21-Haunting Boat Whistles; R20-28-Steam Whistle; R21-50-Long Train Whistles; R21-49-High Train Whistle

## OpenGameArt

- [80-cc0-rpg-sfx](https://opengameart.org/content/80-cc0-rpg-sfx)
- [100-cc0-sfx](https://opengameart.org/content/100-cc0-sfx)
- [8-wet-squish-slurp-impacts](https://opengameart.org/content/8-wet-squish-slurp-impacts)
- [42-snow-and-gravel-footsteps](https://opengameart.org/content/42-snow-and-gravel-footsteps)
- [heartbeat-single-sound](https://opengameart.org/content/heartbeat-single-sound)
- [various-paper-sound-effects](https://opengameart.org/content/various-paper-sound-effects)
- [liquid-bottle-drink-set](https://opengameart.org/content/liquid-bottle-drink-set)
- [pencil-sounds](https://opengameart.org/content/pencil-sounds)
- [drawing-with-chalk](https://opengameart.org/content/drawing-with-chalk)
- [fire-crackling](https://opengameart.org/content/fire-crackling)

## Музыка

Инструменты: [VSCO 2 Community Edition](https://versilian-studios.com/vsco-community/) (CC0); партитура и сведение — `art/music.py`.
