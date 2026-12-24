// Большой словарь: слово → боец. Одни и те же данные идут в браузер и в Roblox (roblox-игра берёт их через tools/gen).
// Запись: основы слов через запятую | строение | цвета | hp сила скорость броня | приёмы | детали | прочее.
// Цвет 0, 1, 2 — цвет бойца. Деталь: форма x y z ширина высота глубина цвет [поворот x y z] [*светится].
export const KITS = {
  // на макушке: ноль по высоте — верх головы
  catears: ['top', 'cone -.3 .1 0 .32 .46 .18 0 0 0 12; cone .3 .1 0 .32 .46 .18 0 0 0 -12'], roundears: ['top', 'ball -.38 .02 0 .4 .4 .18 0; ball .38 .02 0 .4 .4 .18 0; ball -.38 .02 .07 .24 .24 .1 1; ball .38 .02 .07 .24 .24 .1 1'],
  bigears: ['top', 'ball -.62 -.25 -.05 .75 .85 .16 0 0 20 0; ball .62 -.25 -.05 .75 .85 .16 0 0 -20 0'], longears: ['top', 'ball -.22 .42 0 .24 1 .18 0 0 0 8; ball .22 .42 0 .24 1 .18 0 0 0 -8; ball -.22 .42 .07 .12 .76 .1 1 0 0 8; ball .22 .42 .07 .12 .76 .1 1 0 0 -8'],
  dogears: ['top', 'box -.52 -.28 0 .14 .58 .36 2 0 0 -10; box .52 -.28 0 .14 .58 .36 2 0 0 10'], horns: ['top', 'cone -.32 .14 0 .2 .55 .2 #fff1da 0 0 26; cone .32 .14 0 .2 .55 .2 #fff1da 0 0 -26'], bullhorns: ['top', 'cyl -.5 -.02 0 .18 .5 .18 #fff1da 0 0 70; cyl .5 -.02 0 .18 .5 .18 #fff1da 0 0 -70; cone -.76 .2 0 .18 .5 .18 #fff1da 0 0 8; cone .76 .2 0 .18 .5 .18 #fff1da 0 0 -8'],
  antlers: ['top', 'cyl -.3 .3 0 .09 .7 .09 #8a5a34 0 0 24; cyl .3 .3 0 .09 .7 .09 #8a5a34 0 0 -24; cyl -.56 .5 0 .08 .45 .08 #8a5a34 0 0 62; cyl .56 .5 0 .08 .45 .08 #8a5a34 0 0 -62; cyl -.36 .72 0 .08 .4 .08 #8a5a34 0 0 -14; cyl .36 .72 0 .08 .4 .08 #8a5a34 0 0 14'],
  unihorn: ['top', 'cone 0 .32 .2 .2 .9 .2 #ffcf33 18 0 0'], mohawk: ['top', 'box 0 .12 -.3 .16 .4 .3 1; box 0 .18 0 .16 .52 .3 1; box 0 .12 .28 .16 .4 .26 1'], comb: ['top', 'ball 0 .1 .15 .16 .34 .24 #e4492b; ball 0 .14 -.05 .16 .42 .24 #e4492b; ball 0 .08 -.25 .16 .32 .24 #e4492b'], tuft: ['top', 'cone 0 .24 -.1 .2 .6 .2 1 -20 0 0; cone .15 .18 -.2 .18 .5 .18 1 -34 0 -18; cone -.15 .18 -.2 .18 .5 .18 1 -34 0 18'],
  antenna: ['top', 'cyl 0 .2 0 .06 .45 .06 #2b2f36; ball 0 .48 0 .2 .2 .2 #ff4a2f *'], feelers: ['top', 'cyl -.2 .25 .1 .06 .55 .06 #2d241d 20 0 18; cyl .2 .25 .1 .06 .55 .06 #2d241d 20 0 -18; ball -.3 .52 .2 .15 .15 .15 #2d241d; ball .3 .52 .2 .15 .15 .15 #2d241d'], halo: ['top', 'ring 0 .42 0 .85 .85 1 #ffe37a 90 0 0 *'],
  crown: ['top', 'cyl 0 .12 0 .78 .24 .78 #ffcf33; cone -.3 .32 .12 .22 .3 .14 #ffcf33; cone .3 .32 .12 .22 .3 .14 #ffcf33; cone 0 .34 .32 .22 .34 .14 #ffcf33; cone 0 .32 -.3 .22 .3 .14 #ffcf33; ball 0 .13 .39 .16 .16 .1 #e4492b'], wizhat: ['top', 'cyl 0 .04 0 1.3 .08 1.3 0; cone 0 .52 0 .8 1 .8 0 -8 0 0; cyl 0 .14 0 .78 .12 .78 1'], witchhat: ['top', 'cyl 0 .04 0 1.35 .08 1.35 #2b2533; cone 0 .5 -.05 .78 1 .78 #2b2533 -12 0 0; cyl 0 .14 0 .76 .14 .76 #8fd52c'],
  chefhat: ['top', 'cyl 0 .2 0 .74 .42 .74 #ffffff; ball 0 .52 0 1 .5 1 #ffffff'], piratehat: ['top', 'box 0 .12 0 1.4 .22 .7 #2b2533; ball 0 .24 0 .9 .5 .6 #2b2533; ball 0 .26 .3 .24 .24 .1 #fff6e6'], cowboyhat: ['top', 'cyl 0 .04 0 1.5 .1 1.2 #8a5a34; cyl 0 .28 0 .68 .46 .6 #8a5a34; cyl 0 .14 0 .7 .1 .62 #2b2533'], tophat: ['top', 'cyl 0 .03 0 1.2 .08 1.2 #2b2533; cyl 0 .4 0 .74 .72 .74 #2b2533; cyl 0 .15 0 .77 .15 .77 #e4492b'],
  helmet: ['top', 'ball 0 -.06 0 1.12 .75 1.08 #9aa5ae; box 0 -.02 .5 .14 .5 .12 #7c878f'], vikinghelm: ['top', 'ball 0 -.04 0 1.12 .7 1.08 #9aa5ae; cone -.6 .2 0 .2 .6 .2 #fff1da 0 0 28; cone .6 .2 0 .2 .6 .2 #fff1da 0 0 -28'], hardhat: ['top', 'ball 0 .02 0 1.12 .7 1.08 #ffcf33; cyl 0 -.02 .12 1.25 .07 1.35 #ffcf33'], firehat: ['top', 'ball 0 .04 0 1.08 .7 1.04 #e4492b; cyl 0 0 -.1 1.3 .07 1.45 #e4492b; box 0 .2 .46 .3 .34 .08 #ffcf33'], cap: ['top', 'ball 0 -.02 0 1.08 .55 1.02 1; box 0 -.02 .66 .8 .08 .5 1'], policecap: ['top', 'cyl 0 .16 0 1.15 .2 1.1 #2f4a7d; cyl 0 .03 0 .95 .14 .92 #1e2c4a; ball 0 .16 .56 .2 .2 .08 #ffcf33'],
  santahat: ['top', 'cyl 0 .06 0 1.05 .18 1 #ffffff; cone 0 .46 -.08 .84 .85 .8 #d9342b -16 0 0; ball 0 .86 -.24 .26 .26 .26 #ffffff'], partyhat: ['top', 'cone 0 .4 0 .6 .85 .6 #ff6fae; ball 0 .84 0 .22 .22 .22 #ffcf33'], headband: ['skull', 'box 0 .2 0 1 .16 .92 #d23b3b; box -.5 .12 -.42 .1 .4 .1 #d23b3b 0 0 -20'], nurse: ['top', 'box 0 .12 .1 .6 .3 .5 #ffffff; box 0 .12 .37 .28 .1 .06 #e4492b; box 0 .12 .37 .1 .28 .06 #e4492b'],
  hair: ['top', 'ball 0 -.05 -.08 1.12 .6 1.05 2'], longhair: ['top', 'ball 0 -.05 -.08 1.14 .62 1.05 2; box 0 -.5 -.42 1.05 1.1 .24 2'], bun: ['top', 'ball 0 -.05 -.06 1.1 .6 1.02 #dfe3e6; ball 0 .3 -.15 .42 .42 .42 #dfe3e6'], clownhair: ['top', 'ball -.5 -.12 0 .6 .6 .6 #ff5b3a; ball .5 -.12 0 .6 .6 .6 #ff5b3a'], leaf: ['top', 'cyl 0 .1 0 .1 .3 .1 #6b4a2a; ball .2 .22 0 .42 .1 .24 #5fae3f 0 0 20'], leaves: ['top', 'cone -.2 .2 0 .2 .6 .12 #5fae3f 0 0 24; cone .2 .2 0 .2 .6 .12 #5fae3f 0 0 -24; cone 0 .28 0 .2 .7 .12 #6fc04a'], flower: ['top', 'ball 0 .1 0 .24 .16 .24 #ffcf33; ball .22 .08 0 .26 .12 .26 #ff7fb0; ball -.22 .08 0 .26 .12 .26 #ff7fb0; ball 0 .08 .22 .26 .12 .26 #ff7fb0; ball 0 .08 -.22 .26 .12 .26 #ff7fb0'], candle: ['top', 'cyl 0 .22 0 .14 .46 .14 #fff6e6; ball 0 .54 0 .16 .28 .16 #ffb02e *'],
  // стихии видно на бойце
  flames: ['back', 'cone 0 .35 .5 .4 .9 .4 #ff7a1f -20 0 0 *; cone -.25 .3 0 .36 .8 .36 #ffb02e -24 0 10 *; cone .25 .35 -.1 .36 .9 .36 #ff5a1f -24 0 -10 *; cone 0 .3 -.6 .34 .8 .34 #ffd23c -34 0 0 *'], icicles: ['back', 'cone -.3 .3 .4 .26 .8 .26 #cfeeff -10 0 22; cone .3 .35 .2 .26 .9 .26 #a5e8ff -14 0 -22; cone 0 .4 -.1 .3 1 .3 #e6f8ff -20 0 0; cone -.2 .25 -.6 .24 .7 .24 #a5e8ff -34 0 14'], sparks: ['back', 'box -.1 .3 .3 .14 .5 .14 #ffd62e 0 0 28 *; box .08 .68 .3 .14 .5 .14 #ffd62e 0 0 -28 *; box .2 .3 -.4 .14 .5 .14 #fff1a8 0 0 -28 *; box .02 .68 -.4 .14 .5 .14 #fff1a8 0 0 28 *'], bubbles: ['back', 'ball -.3 .3 .4 .4 .4 .4 #8fd0ff; ball .3 .45 .1 .3 .3 .3 #cfeaff; ball 0 .7 -.2 .5 .5 .5 #5fb0f0; ball -.2 .3 -.6 .3 .3 .3 #cfeaff'], sprouts: ['back', 'cyl 0 .2 .2 .1 .5 .1 #5a7a2a; ball .2 .5 .2 .5 .14 .3 #6fc04a 0 0 24; ball -.2 .42 .2 .5 .14 .3 #5fae3f 0 0 -24; ball 0 .2 -.5 .4 .4 .4 #6fc04a; ball 0 .42 -.5 .22 .14 .22 #ff7fb0'], plates: ['back', 'box -.32 .08 .2 .5 .14 .8 #aab4bd 0 0 14; box .32 .08 .2 .5 .14 .8 #aab4bd 0 0 -14; ball -.35 .2 .45 .14 .14 .14 #5a636b; ball .35 .2 .45 .14 .14 .14 #5a636b; ball -.35 .2 -.05 .14 .14 .14 #5a636b; ball .35 .2 -.05 .14 .14 .14 #5a636b'], shadow: ['back', 'cone -.3 .4 .2 .3 1 .3 #3a2a5a -16 0 20; cone .3 .4 .2 .3 1 .3 #3a2a5a -16 0 -20; ball 0 .5 -.1 .3 .3 .3 #b06aff *; cone 0 .4 -.5 .3 1 .3 #2a1c44 -30 0 0'], ooze: ['back', 'ball -.3 .15 .3 .5 .4 .5 #a4d11f *; ball .3 .2 0 .4 .4 .4 #7fb01a; ball 0 .2 -.5 .5 .4 .5 #a4d11f *; ball .1 .55 .2 .2 .2 .2 #d9ff8a *'], swirl: ['back', 'ring 0 .3 0 1.1 1.1 .8 #e9f2f1 80 0 0; ring .05 .6 0 .8 .8 .8 #b9cfd2 100 0 0; ring 0 .88 0 .5 .5 .8 #e9f2f1 84 0 0'],
  // на голове
  glasses: ['face', 'ring -.25 .06 .16 .5 .5 .6 #2b2533; ring .25 .06 .16 .5 .5 .6 #2b2533; box 0 .08 .16 .14 .05 .06 #2b2533'], shades: ['face', 'box -.25 .06 .16 .44 .28 .1 #17181c; box .25 .06 .16 .44 .28 .1 #17181c; box 0 .12 .16 .24 .08 .08 #17181c'], eyepatch: ['face', 'ball .25 .06 .12 .44 .46 .24 #17181c; box 0 .2 .06 1.02 .08 .08 #17181c 0 0 -10'], beard: ['face', 'ball 0 -.42 .02 .78 .6 .34 #f4f1ea; ball 0 -.7 .02 .46 .5 .26 #f4f1ea'], mustache: ['face', 'ball -.18 -.14 .16 .4 .18 .14 #3a2418 0 0 14; ball .18 -.14 .16 .4 .18 .14 #3a2418 0 0 -14'], rednose: ['face', 'ball 0 -.08 .2 .32 .32 .3 #ff3b2f'], carrotnose: ['face', 'cone 0 -.06 .4 .2 .7 .2 #ff8a24 90 0 0'], trunk: ['face', 'cyl 0 -.3 .2 .3 .5 .3 0 -20 0 0; cyl 0 -.68 .34 .25 .5 .25 0 -10 0 0; cyl 0 -1 .44 .2 .36 .2 0 -36 0 0'], tusks: ['face', 'cone -.32 -.44 .24 .13 .6 .13 #fff6e6 -112 0 0; cone .32 -.44 .24 .13 .6 .13 #fff6e6 -112 0 0'], rhinohorn: ['face', 'cone 0 -.1 .4 .28 .8 .28 #e8ddc8 40 0 0'], pignose: ['face', 'cyl 0 -.1 .24 .46 .24 .36 1 90 0 0; ball -.1 -.1 .37 .1 .14 .06 2; ball .1 -.1 .37 .1 .14 .06 2'], whiskers: ['face', 'box -.5 -.16 .14 .5 .03 .03 #ffffff 0 0 8; box .5 -.16 .14 .5 .03 .03 #ffffff 0 0 -8; box -.5 -.28 .14 .5 .03 .03 #ffffff 0 0 -8; box .5 -.28 .14 .5 .03 .03 #ffffff 0 0 8'], mask: ['face', 'box 0 .06 .02 1 .4 .12 #2b2533'], visor: ['face', 'box 0 .06 .06 .9 .5 .2 #6fd0ff *'], bigteeth: ['face', 'box -.09 -.36 .22 .16 .28 .08 #fffdf4; box .09 -.36 .22 .16 .28 .08 #fffdf4'],
  mane: ['skull', 'ball 0 .5 -.12 .7 .5 .5 1; ball -.5 .3 -.12 .6 .6 .5 1; ball .5 .3 -.12 .6 .6 .5 1; ball -.58 -.18 -.12 .6 .6 .5 1; ball .58 -.18 -.12 .6 .6 .5 1; ball 0 -.55 -.12 .8 .5 .5 1'], horsemane: ['skull', 'box 0 .5 -.1 .18 .5 .5 1; box 0 .2 -.5 .18 .8 .2 1; box 0 -.3 -.62 .18 .7 .2 1'],
  // в руках
  sword: ['hand', 'box 0 .7 .3 .12 1.5 .24 #e8eef2 30 0 0; box 0 .06 -.06 .16 .12 .56 #ffcf33 30 0 0'], axe: ['hand', 'cyl 0 .4 .1 .1 1.5 .1 #8a5a34 14 0 0; box 0 1 .46 .1 .6 .5 #cfd6d8 14 0 0'], hammer: ['hand', 'cyl 0 .4 .1 .12 1.5 .12 #8a5a34 14 0 0; box 0 1.15 .3 .5 .5 .95 #8d979d 14 0 0'], gun: ['hand', 'box 0 .12 .4 .2 .26 1.1 #3b4148; cyl 0 .14 1.05 .12 .4 .12 #17181c 90 0 0; box 0 -.1 .2 .16 .34 .2 #3b4148'], blaster: ['hand', 'box 0 .12 .3 .26 .32 .9 #d8dde0; cyl 0 .14 .85 .24 .34 .24 #62e0ff 90 0 0 *'], staff: ['hand', 'cyl 0 .4 0 .1 2 .1 #8a5a34; ball 0 1.5 0 .36 .36 .36 #8fe8ff *'], trident: ['hand', 'cyl 0 .4 0 .09 1.9 .09 #ffcf33; cone -.2 1.5 0 .12 .5 .12 #ffcf33; cone 0 1.6 0 .12 .6 .12 #ffcf33; cone .2 1.5 0 .12 .5 .12 #ffcf33; box 0 1.28 0 .5 .1 .1 #ffcf33'], pickaxe: ['hand', 'cyl 0 .4 .1 .1 1.5 .1 #8a5a34 14 0 0; box 0 1.12 .28 .14 .2 1.3 #8d979d 14 0 0'], pan: ['hand', 'cyl 0 .3 .1 .1 .7 .1 #2b2533 20 0 0; cyl 0 .95 .34 .95 .14 .95 #3b4148 110 0 0'], broom: ['hand', 'cyl 0 .4 0 .09 1.9 .09 #8a5a34; cone 0 1.4 0 .5 .7 .5 #e0b04a'], guitar: ['hand', 'ball 0 .1 .2 .7 .8 .2 #c4512f; ball 0 .55 .2 .5 .55 .18 #c4512f; box 0 1.25 .2 .14 1.1 .1 #5a2a14'], bow: ['hand', 'cyl 0 .45 .3 .1 .7 .1 #8a5a34 28 0 0; cyl 0 -.15 .3 .1 .7 .1 #8a5a34 -28 0 0; box 0 .15 .12 .03 1.15 .03 #ffffff'], phone: ['hand', 'box 0 .2 .14 .44 .8 .09 #17181c; box 0 .2 .2 .38 .7 .02 #6fd0ff *'], money: ['hand', 'box 0 .1 .14 .7 .36 .22 #6fae5a; box 0 .1 .27 .24 .24 .02 #e4f2d4'], rod: ['hand', 'cyl 0 .7 .3 .07 2.2 .07 #8a5a34 24 0 0; cyl 0 1.05 1 .02 1.3 .02 #ffffff; ball 0 .35 1 .16 .16 .16 #e4492b'], lightsaber: ['hand', 'cyl 0 .05 0 .14 .4 .14 #3b4148; cyl 0 1 0 .13 1.6 .13 #5cff7a *'], shield: ['hand2', 'cyl 0 .2 .22 1.05 .14 1.05 1 90 0 0; ball 0 .2 .3 .36 .36 .2 #ffcf33'], book: ['hand2', 'box 0 .1 .2 .6 .8 .18 #a8412f; box 0 .1 .22 .52 .72 .19 #fff6e6'], balloon: ['hand2', 'cyl 0 .9 0 .02 1.5 .02 #ffffff; ball 0 1.9 0 .8 .95 .8 #ff5b7f'], boxgloves: ['hands', 'ball 0 0 .1 .68 .62 .72 #d9342b'], claws: ['hands', 'cone -.12 0 .3 .09 .4 .09 #fffaf0 115 0 0; cone 0 0 .32 .09 .4 .09 #fffaf0 115 0 0; cone .12 0 .3 .09 .4 .09 #fffaf0 115 0 0'],
  // на спине и на туловище
  cape: ['behind', 'box 0 -.35 -.12 1.15 1.5 .08 #d23b3b 12 0 0'], jetpack: ['behind', 'cyl -.25 0 -.2 .38 .9 .38 #cfd6d8; cyl .25 0 -.2 .38 .9 .38 #cfd6d8; cone -.25 -.65 -.2 .3 .5 .3 #ff9a2e 180 0 0 *; cone .25 -.65 -.2 .3 .5 .3 #ff9a2e 180 0 0 *'], backpack: ['behind', 'box 0 -.05 -.24 .9 1 .5 #3f7fd1; box 0 -.2 -.5 .6 .5 .14 #ffcf33'], shell: ['back', 'ball 0 .05 0 1.7 1.3 1.9 #7a5a34; ball 0 .42 .1 .5 .3 .5 #a67c48; ball .45 .3 -.3 .4 .3 .4 #a67c48; ball -.45 .3 -.3 .4 .3 .4 #a67c48'], quills: ['back', 'cone -.35 .3 .2 .16 .8 .16 #5a4632 -30 0 24; cone 0 .4 .2 .16 .9 .16 #5a4632 -30 0 0; cone .35 .3 .2 .16 .8 .16 #5a4632 -30 0 -24; cone -.35 .25 -.3 .16 .8 .16 #7a6248 -50 0 24; cone 0 .35 -.3 .16 .9 .16 #7a6248 -50 0 0; cone .35 .25 -.3 .16 .8 .16 #7a6248 -50 0 -24'], hump: ['back', 'ball 0 .15 0 .9 .9 1 0'], fin: ['back', 'cone 0 .45 0 .16 .9 .7 0 -18 0 0'], cannon: ['mount', 'cyl 0 .35 .5 .4 1.4 .4 #3b4148 90 0 0; cyl 0 .35 1.2 .5 .2 .5 #17181c 90 0 0; box 0 .1 0 .5 .4 .6 #5a636b'], rockets: ['mount', 'cyl -.62 .3 .3 .28 1 .28 #f4f1ea 90 0 0; cyl .62 .3 .3 .28 1 .28 #f4f1ea 90 0 0; cone -.62 .3 .95 .28 .4 .28 #e4492b 90 0 0; cone .62 .3 .95 .28 .4 .28 #e4492b 90 0 0'], propeller: ['top', 'cyl 0 .2 0 .1 .4 .1 #3b4148; box 0 .42 0 2.4 .06 .26 #3b4148; box 0 .42 0 .26 .06 2.4 #3b4148'],
  spots: ['body', 'ball .5 1.35 .2 .3 .4 .4 2; ball -.5 1.25 -.2 .3 .5 .5 2; ball .5 1.1 -.5 .3 .36 .3 2; ball -.48 1.4 .5 .3 .3 .3 2; ball .1 1.5 -.3 .5 .2 .5 2'], stripes: ['body', 'box 0 1.12 .5 1.14 1.04 .12 2; box 0 1.12 .1 1.14 1.04 .12 2; box 0 1.12 -.3 1.14 1.04 .12 2; box 0 1.12 -.7 1.14 1.04 .12 2'], wool: ['body', 'ball 0 1.35 .3 1.5 1 1 0; ball 0 1.35 -.4 1.5 1.1 1 0; ball .45 1.15 0 .8 .9 1.2 0; ball -.45 1.15 0 .8 .9 1.2 0'], tie: ['chest', 'cone 0 1.3 .44 .26 .7 .1 #d23b3b; box 0 1.68 .44 .2 .16 .12 #d23b3b'], cross: ['chest', 'box 0 1.35 .42 .5 .16 .08 #e4492b; box 0 1.35 .42 .16 .5 .08 #e4492b'], core: ['chest', 'ball 0 1.35 .42 .4 .4 .2 #62e0ff *'], ribs: ['chest', 'box 0 1.6 .41 .7 .1 .06 #2b2533; box 0 1.38 .41 .7 .1 .06 #2b2533; box 0 1.16 .41 .6 .1 .06 #2b2533'], bandage: ['body', 'box 0 1.65 0 1.2 .1 .86 #d8cba8 0 0 6; box 0 1.35 0 1.2 .1 .86 #d8cba8 0 0 -6; box 0 1.05 0 1.2 .1 .86 #d8cba8 0 0 5'], bigbelly: ['body', 'ball 0 1.25 .2 1.5 1.3 1.2 1'], shoulders: ['body', 'box .72 1.95 0 .8 .5 .85 1; box -.72 1.95 0 .8 .5 .85 1'], fishtail: ['body', 'cone 0 1.55 -1.5 .2 1 .7 1 -50 0 0; cone 0 .75 -1.5 .2 1 .7 1 -130 0 0; cone 1.05 .9 .25 .6 .8 .14 1 0 0 112; cone -1.05 .9 .25 .6 .8 .14 1 0 0 -112; cone 0 2.05 -.15 .16 .8 .9 1 -20 0 0'], spiderlegs: ['body', 'cyl 1.15 .75 .6 .14 1.2 .14 2 0 -30 50; cyl 1.25 .75 .1 .14 1.2 .14 2 0 0 50; cyl 1.15 .75 -.5 .14 1.2 .14 2 0 30 50; cyl -1.15 .75 .6 .14 1.2 .14 2 0 30 -50; cyl -1.25 .75 .1 .14 1.2 .14 2 0 0 -50; cyl -1.15 .75 -.5 .14 1.2 .14 2 0 -30 -50'], pincers: ['body', 'ball 1 .95 .7 .5 .5 .5 0; ball 1.25 1.1 1.1 .75 .6 .8 0; cone 1.12 1.25 1.6 .3 .6 .24 1 70 0 0; cone 1.42 1.2 1.55 .24 .5 .22 1 70 0 0; ball -1 .95 .7 .5 .5 .5 0; ball -1.25 1.1 1.1 .75 .6 .8 0; cone -1.12 1.25 1.6 .3 .6 .24 1 70 0 0; cone -1.42 1.2 1.55 .24 .5 .22 1 70 0 0'], tentacles: ['body', 'cone 1.0 .3 0.0 .62 1.5 .5 0 0 0 -100; cone 0.5 .3 0.85 .62 1.5 .5 0 85 0 -45; cone -0.5 .3 0.85 .62 1.5 .5 0 85 0 45; cone -1.0 .3 0.0 .62 1.5 .5 0 0 0 100; cone -0.5 .3 -0.85 .62 1.5 .5 0 -85 0 45; cone 0.5 .3 -0.85 .62 1.5 .5 0 -85 0 -45'], rays: ['body', 'cone 0 2.4 0 .4 .7 .3 #ffb02e; cone 1.25 1.3 0 .4 .7 .3 #ffb02e 0 0 -90; cone -1.25 1.3 0 .4 .7 .3 #ffb02e 0 0 90; cone .9 2.1 0 .4 .7 .3 #ffb02e 0 0 -45; cone -.9 2.1 0 .4 .7 .3 #ffb02e 0 0 45'], craters: ['body', 'ball .5 1.7 .65 .4 .4 .2 1; ball -.6 1.5 .6 .3 .3 .2 1; ball .1 1.95 .35 .3 .2 .3 1; ball -.75 .8 .4 .4 .4 .3 1; ball .85 .9 .3 .3 .4 .3 1'], virusspikes: ['body', 'cyl 0 2.2 0 .12 .5 .12 1; ball 0 2.5 0 .3 .3 .3 1; cyl 1.15 1.2 0 .12 .5 .12 1 0 0 90; ball 1.45 1.2 0 .3 .3 .3 1; cyl -1.15 1.2 0 .12 .5 .12 1 0 0 90; ball -1.45 1.2 0 .3 .3 .3 1; cyl .8 1.95 0 .12 .5 .12 1 0 0 -45; ball 1 2.15 0 .3 .3 .3 1; cyl -.8 1.95 0 .12 .5 .12 1 0 0 45; ball -1 2.15 0 .3 .3 .3 1'], fuse: ['top', 'cyl 0 .1 0 .44 .24 .44 #5a636b; cyl .06 .4 0 .08 .5 .08 #e0c08a 0 0 -14; ball .13 .68 0 .28 .28 .28 #ffb02e *'], cabin: ['body', 'box 0 1.45 -.08 1.56 1 2.1 0; box .79 1.55 .55 .04 .5 .5 #cfe6f2; box .79 1.55 -.08 .04 .5 .5 #cfe6f2; box .79 1.55 -.7 .04 .5 .5 #cfe6f2; box -.79 1.55 .55 .04 .5 .5 #cfe6f2; box -.79 1.55 -.08 .04 .5 .5 #cfe6f2; box -.79 1.55 -.7 .04 .5 .5 #cfe6f2; box 0 1.62 .98 1.3 .42 .04 #cfe6f2'], spoiler: ['body', 'box 0 1.55 -1 1.6 .1 .4 1; box .5 1.35 -1 .1 .4 .2 2; box -.5 1.35 -1 .1 .4 .2 2'], siren: ['top', 'box 0 .1 0 .8 .16 .3 #ffffff; box -.22 .22 0 .32 .22 .28 #ff3b2f *; box .22 .22 0 .32 .22 .28 #3b7dff *'], chimney: ['body', 'cyl 0 1.75 .55 .34 .7 .34 2; cyl 0 2.1 .55 .48 .16 .48 2; ball .1 2.45 .4 .5 .4 .5 #ffffff; ball .2 2.8 .1 .7 .5 .6 #ffffff'], sail: ['body', 'cyl 0 2.2 0 .1 2 .1 #8a5a34; box .02 2.35 .1 1.5 1.2 .08 #fff6e6; box 0 2.6 .15 1.5 .2 .06 #e4492b'], scoop: ['body', 'box 0 .6 1.5 1.7 .5 .3 #ffcf33 -20 0 0; box .6 .9 1.2 .16 .2 .8 #ffcf33 20 0 0; box -.6 .9 1.2 .16 .2 .8 #ffcf33 20 0 0'], ladder: ['body', 'box .22 1.75 0 .08 .08 2 #d6dadb 12 0 0; box -.22 1.75 0 .08 .08 2 #d6dadb 12 0 0; box 0 1.75 .5 .44 .07 .07 #d6dadb; box 0 1.75 0 .44 .07 .07 #d6dadb; box 0 1.75 -.5 .44 .07 .07 #d6dadb'], dome: ['body', 'ball 0 1.4 -.1 1.2 1.1 1.2 #9fe4ff; cyl 0 1 0 2.9 .16 2.9 0; ball 1.1 .98 .6 .2 .2 .2 #ffd62e *; ball -1.1 .98 .6 .2 .2 .2 #ffd62e *; ball 0 .98 1.3 .2 .2 .2 #ffd62e *'], planewings: ['body', 'box 0 .95 0 3.6 .12 .8 1; box 0 1.4 -1.05 1.3 .1 .4 1; box 0 1.6 -1.05 .1 .6 .5 0'],
}
const TXT = `
кот,котик,кошк,кош,котён,котят,киск,cat,kitten,kitty|beast|#f29a3f #fff1dc #3a2a20|4 6 9 3|когти/claws:melee, прыжок со шкафа/closet jump:slam, клубок/yarn ball:shot|catears whiskers
собак,собач,пёс,пес,псин,щен,щенок,щеноч,dog,doge,puppy|beast|#a86b3c #f6e3c5 #6f4224|6 6 7 4|укус/bite:melee, громкий лай/loud bark:beam|dogears
такс,корги,corgi|beast|#d98a3c #fff6e6 #8a5a34|5 5 8 3|укус за пятку/heel bite:melee, лай/bark:beam|catears
волк,волч,оборот,wolf,werewolf|beast|#7d8790 #d8dde0 #2b2f36|6 8 8 3|рывок/lunge:melee, вой/howl:beam, стая/pack:swarm|catears|sc1.1
лис,лисиц,fox|beast|#ee7a2c #fff6e6 #3a2418|4 6 9 3|хитрый укус/sly bite:melee, хвост/tail whip:slam|catears
медвед,медвеж,мишк,гризл,bear|beast|#7a5136 #c79a6d #2a1a12|8 8 4 6|лапа/paw:melee, рёв/roar:beam, упасть сверху/body slam:slam|roundears|sc1.25
панд,panda|beast|#f7f4ee #2b2b33 #1c1c22|8 6 3 6|объятия/hug:melee, перекат/roll:slam, бамбук/bamboo:shot|roundears|sc1.1
лев,льв,львён,lion|beast|#e3a53c #a8551f #2a1a12|7 8 7 4|рёв/roar:beam, прыжок/pounce:slam|mane|sc1.15
тигр,tiger|beast|#f08a2a #fff1dc #2b2118|6 9 8 3|когти/claws:melee, прыжок/pounce:slam|roundears stripes|sc1.1
коров,cow|beast|#fbf7ef #ffb6b0 #2b2b33|8 5 3 6|молоко/milk:shot:water, бодание/headbutt:melee, колокольчик/bell:beam|horns spots|sc1.1
бык,быч,буйвол,bull,buffalo|beast|#6b4230 #a8795a #1f1512|8 8 6 5|таран/charge:melee, топот/stomp:slam|bullhorns|sc1.2
свин,свинь,поросён,порося,хрюш,pig,piggy|beast|#ffa9b4 #ffc9cf #c4687a|7 5 5 5|хрюк/oink:beam, пятачок/snout bash:melee, грязь/mud:shot|pignose dogears
овц,овеч,баран,барашк,sheep,lamb|beast|#fbf7ef #fbf7ef #3a332c|6 5 5 6|бе-е-е/baa:beam, лбом/headbutt:melee|wool horns
коз,козёл,козл,goat|beast|#e9e2d4 #c9bba2 #3a332c|5 7 7 4|рога/horns:melee, крик/scream:beam|horns
лошад,конь,кон,кобыл,пони,horse,pony|beast|#9a5f38 #3a2418 #2a1a12|6 6 9 4|копыто/hoof:melee, галоп/gallop:slam|catears horsemane|sc1.15 neck.35
единорог,unicorn|beast|#ffffff #ff8fd0 #7d5bb0|6 8 8 4|радуга/rainbow:beam:light, рог/horn:melee:light, блёстки/glitter:swarm:light|unihorn horsemane|elight sc1.1 neck.3
зебр,zebra|beast|#ffffff #2b2b33 #1c1c22|6 6 9 4|копыто/hoof:melee, галоп/gallop:slam|catears stripes horsemane|neck.25
олен,лос,deer,moose,reindeer|beast|#9a6a42 #ead9bd #2a1a12|6 7 8 4|рога/antlers:melee, прыжок/leap:slam|antlers dogears|sc1.15 neck.3
кролик,кролич,заяц,зайц,зайк,зайч,rabbit,bunny,hare|beast|#f4f1ea #ffc9cf #6b5f55|4 5 10 2|прыжок/hop:slam, морковка/carrot:shot, зубы/teeth:melee|longears bigteeth|sc.85
мыш,мышк,мышон,mouse|beast|#a9b0b5 #ffc0c8 #3a3f44|2 5 10 2|укус/bite:melee, сыр/cheese:shot, братья/brothers:swarm|roundears whiskers|sc.75
крыс,rat|beast|#7b746c #e7a9a2 #2b2622|4 7 9 2|укус/bite:melee, чума/plague:shot:poison, стая/swarm:swarm|roundears whiskers|sc.9
хомяк,хомяч,hamster|beast|#e8a85a #fff6e6 #4a3018|5 4 7 4|щёки/cheeks:shot, колесо/wheel:slam|roundears bigteeth|sc.75
белк,squirrel|beast|#c8602c #fff1dc #3a2418|3 6 10 2|орех/nut:shot, хвост/tail:slam|catears bigteeth|sc.8
ёж,еж,ёжик,ежик,hedgehog,sonic|beast|#c9a477 #f1dfc2 #2b221a|5 6 7 6|иголки/quills:shot, клубок/spin:slam|quills|sc.85
слон,слонён,elephant|beast|#8f9aa6 #c3ccd4 #2b2f36|10 7 2 7|хобот/trunk:melee, топот/stomp:slam, душ/shower:beam:water|bigears trunk tusks|sc1.35
мамонт,mammoth|beast|#7a4a2c #a87448 #2a1a12|10 8 2 7|бивни/tusks:melee, топот/stomp:slam, метель/blizzard:beam:ice|bigears trunk tusks hump|sc1.4 eice
носорог,rhino|beast|#8b8f93 #b9bdc0 #2b2f36|9 8 5 8|таран/charge:melee, топот/stomp:slam|rhinohorn dogears|sc1.25
бегемот,гиппопотам,hippo|beast|#8d7f95 #e0a9b2 #2f2833|10 7 2 7|пасть/chomp:melee, плюх/splash:slam:water|roundears bigteeth|sc1.25
капибар,capybara|beast|#a8784a #c99b6d #3a2618|9 4 3 6|спокойствие/chill:heal, мандарин/orange:shot, лечь сверху/sit on you:slam|roundears
крокодил,аллигатор,crocodile,alligator|beast|#4f8a3c #d9e6a0 #1f3318|7 9 5 7|пасть/chomp:melee, хвост/tail:slam|bigteeth quills|ewater
черепах,черепаш,turtle,tortoise|beast|#7fb04a #e9e0a8 #2f4020|8 5 1 10|панцирь/shell:shield, клюв/snap:melee, вертушка/spin:slam|shell
жираф,giraffe|beast|#f0b64a #fff1dc #a8642c|7 7 5 4|шеей/neck swing:melee, копыто/hoof:slam|horns spots|neck1.3 sc1.1
верблюд,camel|beast|#d3a565 #ecd3a6 #4a3018|8 5 5 5|плевок/spit:shot:water, копыто/hoof:melee|dogears hump|neck.6
лам,альпак,llama,alpaca|beast|#f5ead6 #f5ead6 #4a3a2c|6 6 6 5|плевок/spit:shot:water, обида/drama:beam|longears wool|neck.8
енот,raccoon|beast|#8d9296 #e4e7e8 #26282c|5 6 8 4|мусорка/trash can:shot, лапки/tiny hands:melee|roundears mask|sc.95
лягуш,лягух,жаб,frog,toad|beast|#5fb84a #e6f0a0 #1f3318|5 6 8 3|язык/tongue:beam, прыжок/leap:slam|roundears|ewater sc.95
коал,koala|beast|#9aa3ab #e6ebee #26282c|6 5 3 5|объятия/hug:melee, эвкалипт/eucalyptus:shot:nature|bigears|sc.9
скунс,skunk|beast|#2b2b33 #ffffff #1c1c22|5 7 6 3|вонь/stink:beam:poison, хвост/tail:melee|catears|epoison sc.9
зверь,зверюг,звер,beast|beast|#8c7a68 #e9dcc7 #2a221c|7 7 7 4|рывок/lunge:melee, рёв/roar:beam|catears|sc1.15
монстр,чудищ,чудовищ,monster|beast|#6a4fa0 #c9a4ff #1f1533|8 8 4 5|зубы/teeth:melee, рёв/roar:beam, топот/stomp:slam|horns quills|sc1.2 edark
цербер,cerberus|beast|#3a3440 #a8322c #17131c|8 8 6 4|три пасти/three jaws:melee:fire, адский лай/hell bark:beam:fire|catears quills|sc1.2 efire eyes3
дракон,дракош,dragon|dragon|#c8402c #ffc36b #4a1a1a|6 8 5 5|огненный выдох/fire breath:beam:fire, когти/claws:melee, удар с неба/sky dive:slam|horns|efire fly
виверн,wyvern|dragon|#3f7fa8 #bfe6f2 #14303f|5 8 8 4|ледяной выдох/frost breath:beam:ice, пике/dive:slam|horns|eice fly
динозавр,тираннозавр,тирекс,рекс,dinosaur,dino,trex,rex|dragon|#5f9a3f #e6e6a0 #24401a|8 9 4 6|пасть/chomp:melee, рёв/roar:beam, топот/stomp:slam||nowings sc1.15
годзилл,godzilla,kaiju|dragon|#3c5a50 #7fd0c0 #16241f|9 10 2 8|атомный луч/atomic beam:beam:electric, хвост/tail:slam, топот/stomp:melee|quills|nowings sc1.4 eelectric
ящериц,ящер,геккон,хамелеон,lizard,gecko|dragon|#7cc04a #f0f0a8 #24401a|4 6 9 4|язык/tongue:beam, хвост/tail:melee||nowings sc.85 enature
утк,уток,утён,утят,duck,duckling|bird|#ffd23c #ff8a24 #2b2b33|5 5 6 4|кря/quack:beam, клюв/peck:melee, утята/ducklings:swarm||ewater
гус,гусь,goose|bird|#fbfaf5 #ff8a24 #2b2b33|6 7 7 3|шипение/hiss:beam, щипок/pinch:melee, украсть ключи/steal keys:shot||sc1.1
кур,куриц,курочк,цыпл,цыплён,петух,петуш,chicken,rooster,hen,chick|bird|#fff6e6 #e4492b #ffb02e|5 5 7 3|ко-ко/cluck:beam, яйцо/egg:shot, цыплята/chicks:swarm|comb
пингвин,penguin|bird|#2f3642 #ffffff #ffb02e|7 5 4 5|скольжение/slide:slam:ice, рыба/fish:shot:water||eice
орёл,орл,сокол,ястреб,eagle,hawk,falcon|bird|#7a4f33 #fff3da #ffb02e|4 7 9 2|пике/dive:slam, перья/feathers:shot||ewind fly
птиц,птич,птен,bird|bird|#4d9ad1 #e6f4ff #ffb02e|4 6 9 3|пике/dive:slam, перья/feathers:shot, чириканье/chirp:beam|tuft|ewind fly
сов,совун,филин,owl|bird|#8a6a48 #f1e2c6 #ffb02e|5 7 6 4|бесшумный удар/silent strike:melee:dark, угу/hoot:beam|catears glasses|fly edark
попуга,parrot|bird|#2fa862 #ffd23c #e4492b|4 6 8 3|повторить/repeat:beam, клюв/peck:melee|tuft|fly
голуб,pigeon,dove|bird|#8f9bab #cfd8e2 #7d5bb0|5 5 7 3|подарок сверху/gift from above:shot, стая/flock:swarm||fly
ворон,ворона,crow,raven|bird|#2b2b38 #4a4a66 #17181c|4 7 8 3|проклятие/curse:beam:dark, клюв/peck:melee||fly edark
чайк,seagull,gull|bird|#ffffff #cfd8e2 #ffb02e|4 6 8 3|моё!/mine!:beam, украсть чипсы/steal chips:melee, стая/flock:swarm||fly ewater
феникс,phoenix|bird|#ff6a2a #ffd23c #7a1f14|5 9 7 3|пламя/flame:beam:fire, возрождение/rebirth:heal, пике/dive:slam:fire|tuft|fly efire
фламинго,flamingo|bird|#ff8fb5 #ffd0e0 #2b2b33|4 6 8 3|нога/leg kick:melee, клюв/peck:shot||neck.7
страус,ostrich|bird|#3a332c #f4e8dc #ffb6a0|5 7 10 3|пинок/kick:melee, разбег/sprint:slam||neck.9 sc1.1
павлин,peacock|bird|#1f7fa8 #3fc08a #ffcf33|5 6 6 4|хвост/tail show:beam:light, перья/feathers:shot|crown
летуч-мыш,вампирчик,bat|bird|#4a3a5a #8f6fb0 #17131c|3 7 10 2|ультразвук/screech:beam:dark, укус/bite:melee|bigears|fly edark sc.85
змея,змей,зме,змий,кобр,питон,удав,snake,cobra,python|serpent|#5aa53a #e6f29a #20301a|5 7 7 3|ядовитый плевок/venom spit:shot:poison, бросок/strike:melee||epoison
черв,червь,червяк,гусениц,worm,caterpillar|serpent|#e08f8f #ffd0c8 #6b3a3a|7 5 4 4|из-под земли/from below:slam, слизь/slime:shot:poison|feelers
угор,eel|serpent|#3a5f7a #ffe14a #14242f|5 8 8 3|разряд/shock:beam:electric, бросок/strike:melee||eelectric
улитк,улит,snail|serpent|#d9a86c #f5dfb8 #6b4a2a|7 4 1 9|домик/shell:shield, слизь/slime:shot:poison, очень медленный удар/very slow hit:slam|feelers shell
сосиск,сардельк,sausage|serpent|#d9604a #f0a08a #7a2f22|6 6 6 4|горчица/mustard:shot:fire, хлыст/whip:melee
гидр,hydra|serpent|#3f8f7a #c0f0d8 #123028|8 8 4 5|новая голова/new head:heal, укус/bite:melee, яд/venom:beam:poison|horns|sc1.25 epoison eyes3
слиз,слизень,слизн,слайм,желе,slime,jelly|blob|#8fd52c #d9ff8a #26380c|9 4 4 4|липкий прыжок/sticky jump:slam, брызги/splash:shot, деление/split:swarm||epoison b=puddle
кракен,осьминог,кальмар,спрут,kraken,octopus,squid|blob|#7b3fa0 #f7a8c4 #241233|8 6 3 4|щупальца/tentacles:melee:water, чернила/ink:shot:dark, волна/wave:slam:water|tentacles|ewater
медуз,jellyfish|blob|#ff9fd6 #ffe0f2 #7a2f5a|6 7 4 2|жалить/sting:melee:electric, разряд/zap:beam:electric|tentacles|eelectric fly b=puddle
призрак,привиден,дух,ghost,spirit|blob|#e8ecff #ffffff #4a4f7a|4 7 8 3|бу!/boo!:beam:dark, пройти насквозь/phase through:melee:dark||edark fly b=puddle
облак,туч,cloud|blob|#eef4fa #ffffff #8fa3b8|7 5 6 4|молния/lightning:beam:electric, дождь/rain:swarm:water||ewind fly
солнц,солнышк,sun|blob|#ffcf33 #fff1a8 #c8602c|6 9 4 4|вспышка/flare:beam:light, ожог/burn:shot:fire|rays shades|elight fly
лун,moon|blob|#d8d8cc #b5b5a8 #5a5a66|8 6 4 7|прилив/tide:slam:water, лунный свет/moonlight:beam:light|craters|elight fly
планет,земл,марс,юпитер,сатурн,planet,earth,mars|blob|#3f8fd1 #5fb84a #14304a|10 7 2 7|притяжение/gravity:slam, спутник/satellite:shot:metal|craters|fly sc1.2
метеорит,метеор,астероид,комет,meteor,asteroid,comet|blob|#7a4a38 #ff8a2e #2a1612|7 10 4 7|падение/impact:slam:fire, осколки/shards:swarm:fire|craters|efire fly
бомб,динамит,гранат,bomb,grenade,tnt|blob|#2f333b #5a636b #17181c|4 10 5 4|взрыв/explosion:slam:fire, искры/sparks:swarm:fire|fuse|efire sc.9
мяч,мячик,ball|blob|#ffffff #2b2b33 #2b2b33|6 6 9 4|отскок/bounce:slam, гол/goal:shot|spots
смайл,эмодзи,emoji,smile|blob|#ffd23c #fff1a8 #6b4a1a|5 6 7 5|смех/laugh:beam, лайк/like:shot
вирус,микроб,бактери,virus,germ|blob|#6fc04a #d9342b #24401a|5 7 7 3|заражение/infect:shot:poison, копии/copies:swarm:poison|virusspikes|epoison
рыб,рыбк,карас,щук,fish|blob|#ff9a3c #ffd9a0 #5a2a14|5 5 7 4|пузыри/bubbles:swarm:water, хвост/tail slap:melee|fishtail|ewater b=fish
акул,shark|blob|#6f8799 #eef4f7 #24303a|6 9 7 4|пасть/chomp:melee, рывок/lunge:slam:water|fishtail bigteeth|ewater sc1.15 b=fish
кит,китов,кашалот,whale|blob|#3f6f9a #dbe8f2 #16293a|10 7 2 7|фонтан/spout:beam:water, волна/wave:slam:water|fishtail|ewater sc1.35 b=fish
дельфин,dolphin|blob|#7fa8c4 #eef6fa #2a4254|5 6 9 3|ультразвук/sonar:beam, прыжок/leap:slam:water|fishtail|ewater b=fish
краб,рак,омар,лобстер,crab,lobster|blob|#e2492f #ffb08a #4a1a12|6 7 4 8|клешня/pincer:melee, боком/sideways rush:slam|pincers|ewater
паук,паучок,паучих,тарантул,spider|blob|#3a3440 #a8322c #17131c|5 7 8 3|паутина/web:shot, укус/bite:melee:poison, паучки/spiderlings:swarm|spiderlegs|epoison
жук,жуч,таракан,bug,beetle,cockroach|blob|#6b3f2a #a8683c #1f1512|6 5 7 7|панцирь/shell:shield, рога/horns:melee, толпа/crowd:swarm|spiderlegs feelers
мурав,ant|blob|#8a3a24 #c46a48 #2a120c|4 7 7 5|укус/bite:melee, колония/colony:swarm, кислота/acid:shot:poison|spiderlegs feelers|sc.8
пчел,пчёл,ос,шмел,шершен,bee,wasp,hornet|blob|#ffcf33 #2b2b33 #2b2b33|3 8 10 2|жало/sting:melee:poison, рой/swarm:swarm, мёд/honey:heal|feelers|fly epoison sc.85
муха,мух,комар,fly,mosquito|blob|#4a5a4a #cfe0e6 #1c241c|2 6 10 2|з-з-з/bzzz:beam, укус/bite:melee|feelers|fly sc.7
бабочк,butterfly|blob|#b55fd1 #ffd23c #2b2033|3 6 9 3|пыльца/pollen:swarm:nature, вихрь/whirl:beam:wind|feelers|fly enature sc.85
скорпион,scorpion|blob|#b5702c #e8b06a #3a2010|5 8 6 6|жало/sting:shot:poison, клешни/pincers:melee|pincers spiderlegs|epoison
картошк,картофел,potato|blob|#c99a5a #e6c48a #5a3a1a|8 5 4 6|фри/fries:swarm:fire, бросок/roll:slam|spots
пельмен,вареник,dumpling|blob|#f6ead2 #fffaf0 #b59a6a|7 6 5 4|кипяток/boiling water:beam:water, бульон/broth:heal, сметана/sour cream:shot
пузыр,bubble|blob|#bfe8ff #ffffff #5f9ac0|2 5 9 2|лопнуть/pop:slam:water, пена/foam:swarm:water||fly ewater
рыцар,knight|biped|#aab4bd #6c7781 #c43a35|5 6 4 6|меч/sword:melee:metal, щит/shield up:shield|helmet sword shield|emetal role
ниндз,ninja|biped|#2c3140 #d23b3b #f0c9a0|4 7 10 2|сюрикен/shuriken:shot:metal, удар из тени/shadow strike:melee:dark|headband sword|edark role
самура,samurai|biped|#a8322c #2b2b33 #f0c9a0|5 8 7 4|катана/katana:melee:metal, рывок/dash:slam|bullhorns sword|emetal role
солдат,воин,боец,спецназ,soldier,warrior,army|biped|#5f7a3a #3e4d28 #f0c9a0|6 7 6 5|очередь/burst:shot:metal, граната/grenade:slam:fire|helmet gun backpack|emetal role
маг,волшебн,колдун,чародей,гарри,wizard,mage,sorcerer|biped|#3f56b5 #f2c230 #f0c9a0|4 9 5 2|шар света/light orb:shot:light, луч/ray:beam:electric, исцеление/heal:heal|wizhat staff beard|elight role
ведьм,баб-яга,яга,witch|biped|#5a3a7a #8fd52c #a8d08a|4 8 6 2|зелье/potion:shot:poison, проклятие/curse:beam:dark, коты/cats:swarm|witchhat broom|edark role
робот,терминатор,киборг,андроид,дроид,трансформер,robot,cyborg,mech,android|biped|#d8dde0 #ff7a2f #2b2f36|6 7 4 7|лазер из глаз/eye laser:beam:electric, кулак-ракета/rocket fist:shot:metal, перезагрузка с прыжком/reboot jump:slam:metal|antenna core|emetal role mon
голем,golem|biped|#8b8273 #6b6255 #ffb347|9 8 2 7|каменный кулак/stone fist:melee, землетрясение/quake:slam|shoulders|sc1.3
тролл,огр,шрек,великан,гигант,титан,циклоп,ogre,troll,giant,titan|biped|#7fa04a #6b4a2a #3a2a1a|9 8 2 5|дубина/club:melee, топот/stomp:slam, болото/swamp:beam:poison|shoulders bigbelly|sc1.35
горилл,кингконг,gorilla,kong|biped|#3a3a42 #6b6b75 #22222a|8 9 5 5|кулаки/fists:melee, бочка/barrel:shot, рёв/roar:beam|shoulders|sc1.25
обезьян,макак,шимпанз,мартыш,monkey,ape,chimp|biped|#8a5a34 #e6c09a #3a2418|5 6 9 3|банан/banana:shot, прыжок/jump:slam, лапы/paws:melee|roundears
кенгуру,kangaroo|biped|#c48a54 #f0d8b8 #3a2418|6 8 9 3|хук/hook:melee, прыжок/leap:slam|longears boxgloves
йети,снежн-человек,снежный-человек,бигфут,yeti,bigfoot|biped|#eef6fa #9fd0ea #3a5a70|8 8 4 6|снежок/snowball:shot:ice, метель/blizzard:beam:ice, обвал/avalanche:slam:ice|horns shoulders|eice sc1.3
зомби,мертвец,zombie,undead|biped|#7fa870 #5a6b8a #4a3a3a|8 6 2 4|укус/bite:melee:poison, орда/horde:swarm:dark, мозги/brains:heal|hair|edark role mon
скелет,кощей,skeleton|biped|#f2eee2 #d8d2c0 #2b2b33|4 7 7 3|кость/bone:shot, хруст/crunch:melee:dark|ribs bow|edark role mon
вампир,дракул,vampire,dracula|biped|#2b2533 #a8322c #f1e6e0|5 8 8 3|укус/bite:melee:dark, мыши/bats:swarm:dark, выпить кровь/drain:heal|hair cape|edark role
муми,фараон,mummy,pharaoh|biped|#e8dcc0 #c9a24a #8a7a5a|7 6 3 5|бинты/bandages:shot, проклятие/curse:beam:dark|bandage|edark role mon
демон,дьявол,чёрт,черт,бес,сатан,demon,devil|biped|#b5281e #2b1418 #4a0f0c|6 9 6 4|адское пламя/hellfire:beam:fire, вилы/pitchfork:melee:fire|horns trident|efire role mon
ангел,angel|biped|#ffffff #ffe37a #f0c9a0|5 7 7 4|свет/holy light:beam:light, исцеление/heal:heal, меч света/light sword:melee:light|halo lightsaber|elight fly role
корол,царь,царев,император,king,emperor|biped|#7a2f8a #ffcf33 #f0c9a0|7 7 3 5|указ/decree:beam, стража/guards:swarm, скипетр/scepter:melee|crown cape beard|elight role
королев,принцесс,царевн,queen,princess|biped|#ff8fc0 #ffcf33 #a8642c|5 7 6 4|реверанс/curtsy:slam, туфля/shoe:shot, фрейлины/maids:swarm|longhair crown|elight role
пират,корсар,pirate|biped|#8a3a2c #2b2533 #f0c9a0|6 7 5 4|сабля/saber:melee:metal, пушка/cannon:shot:fire, попугай/parrot:swarm|piratehat eyepatch sword|ewater role
ковбо,cowboy|biped|#b5702c #3f56b5 #f0c9a0|5 8 7 3|выстрел/quick draw:shot:metal, лассо/lasso:beam|cowboyhat gun|role
викинг,viking|biped|#6b4a2a #9aa5ae #f0c9a0|7 8 4 5|топор/axe:melee:metal, клич/war cry:beam|vikinghelm axe shield beard|eice role
космонавт,астронавт,astronaut,spaceman|biped|#f4f6f8 #ff8a2e #6b7682|6 6 5 6|реактивный удар/jet punch:slam:fire, лазер/laser:beam:electric|helmet visor jetpack|role
пришелец,инопланет,марсиан,alien|biped|#7fd86a #b5f0a0 #24401a|4 9 6 3|бластер/blaster:shot:electric, похитить/abduct:beam:light|feelers blaster|eelectric role mon eyes3
полиц,полицейск,мент,шериф,police,cop,sheriff|biped|#2f4a7d #1e2c4a #f0c9a0|6 7 6 5|стоять!/freeze!:beam, дубинка/baton:melee, подмога/backup:swarm|policecap gun|role
пожарн,firefighter,fireman|biped|#e4492b #ffcf33 #f0c9a0|7 6 5 5|шланг/hose:beam:water, топор/axe:melee:metal|firehat axe|ewater role
врач,доктор,медсестр,хирург,стоматолог,doctor,nurse,dentist|biped|#ffffff #7fd0c0 #f0c9a0|5 6 6 4|укол/injection:melee:poison, лечение/healing:heal, таблетки/pills:shot|nurse cross glasses|role
повар,шеф,chef,cook|biped|#ffffff #e4492b #f0c9a0|6 7 5 4|сковородка/frying pan:melee:metal, горячий суп/hot soup:beam:fire, котлеты/meatballs:swarm|chefhat pan mustache|efire role
клоун,джокер,clown,joker|biped|#ff5b7f #3f8fd1 #ffffff|5 7 7 3|торт в лицо/pie:shot, шутка/joke:beam, шарики/balloons:swarm|clownhair rednose balloon|role
учител,препод,директор,teacher,professor|biped|#6b5a8a #c9b08a #f0c9a0|5 7 4 5|двойка/bad grade:shot, контрольная/pop quiz:beam, указка/pointer:melee|glasses book tie|role
школьник,ученик,студент,student,schoolboy|biped|#3f7fd1 #ffffff #a8642c|5 5 8 3|рюкзак/backpack swing:melee, самолётик/paper plane:shot, перемена/recess:swarm|hair backpack|role
программист,вайбкодер,кодер,айтишник,хакер,programmer,coder,hacker,developer|biped|#2f3a36 #5cff7a #f0c9a0|4 8 5 4|баг/bug:swarm:electric, взлом/hack:beam:electric, кофе/coffee:heal|hair glasses phone|eelectric role
блогер,стример,ютубер,тиктокер,streamer,youtuber,blogger|biped|#8a4fd1 #ff5b7f #a8642c|4 7 7 3|подписчики/followers:swarm, хайп/hype:beam:light, лайк/like:shot|cap phone|role
бабушк,бабк,бабул,grandma,granny,grandmother|biped|#c2557a #f3c6d3 #f0c9a0|6 8 3 5|тапок/slipper:shot, пирожки/pies:heal, клюка/cane:melee|bun glasses broom|role
дедушк,дед,старик,grandpa,grandfather|biped|#6b7a5a #c9b08a #f0c9a0|7 7 2 5|клюка/cane:melee, история из жизни/long story:beam|beard glasses cap|role
мам,мать,mom,mother|biped|#e07a9a #fff1dc #6b3a1f|7 9 5 5|тапок/slipper:shot, а я говорила/told you so:beam|longhair pan|role
пап,отец,батя,dad,father|biped|#4d86d1 #c9b08a #3a2418|7 8 4 6|шутка/dad joke:beam, молоток/hammer:melee:metal|hair mustache hammer|role
малыш,младен,ребён,реб,baby,kid|biped|#ffd9a0 #7fc0e8 #ffd9c0|4 6 8 2|плач/cry:beam:water, погремушка/rattle:shot|tuft|sc.75 role
человек,человеч,мужик,мужчин,парен,чувак,man,guy,dude,human|biped|#4d86d1 #2f3a4a #f0c9a0|6 6 6 5|кулак/punch:melee, стул/chair:shot|hair|role
девушк,девочк,женщин,girl,woman,lady|biped|#ff9f5a #4a6fb0 #a8642c|5 7 7 4|сумка/handbag:melee, каблук/heel:shot, подруги/friends:swarm|longhair|role
мальчик,пацан,boy|biped|#5fb84a #3f56b5 #f0c9a0|5 6 8 4|рогатка/slingshot:shot, пинок/kick:melee|hair cap|role
боксёр,боксер,boxer|biped|#f0c9a0 #d9342b #f0c9a0|7 9 6 4|апперкот/uppercut:slam, серия/combo:melee|boxgloves|role mon
сумоист,сумо,sumo|biped|#f0c9a0 #e4492b #2b2b33|10 7 1 7|живот/belly bump:melee, прыжок/jump:slam|hair bigbelly|sc1.25 role mon
качок,силач,культурист,bodybuilder,strongman|biped|#e0a878 #d9342b #3a2418|8 9 4 5|гиря/kettlebell:shot:metal, бицепс/biceps:melee|shoulders headband|sc1.15 role mon
футболист,спортсмен,footballer,athlete|biped|#3f8fd1 #ffffff #f0c9a0|6 7 9 3|удар/kick:shot, подкат/tackle:slam|hair|role
супергеро,супермен,герой,superhero,superman,hero|biped|#2f56c0 #d9342b #f0c9a0|7 8 7 5|кулак/super punch:melee, лазер из глаз/laser eyes:beam:fire, полёт/flying hit:slam|hair cape|fly role
шахтёр,шахтер,стив,майнер,miner,steve|biped|#3f9ac0 #4a4f9a #f0c9a0|7 7 4 6|кирка/pickaxe:melee:metal, динамит/dynamite:slam:fire|hardhat pickaxe|role
строител,прораб,builder,worker|biped|#ff8a2e #3f56b5 #f0c9a0|7 7 4 6|молоток/hammer:melee:metal, кирпич/brick:shot|hardhat hammer|role
фермер,farmer|biped|#a8412f #4a6fb0 #f0c9a0|7 6 5 5|вилы/pitchfork:melee, куры/chickens:swarm, тыква/pumpkin:shot:nature|cowboyhat trident|enature role
рыбак,fisherman|biped|#ffcf33 #3f6f9a #f0c9a0|6 6 5 5|крючок/hook:beam, рыба/fish:shot:water|hardhat rod|ewater role
санта,дед-мороз,мороз,santa,claus|biped|#d9342b #ffffff #f0c9a0|8 7 4 5|подарок/gift:shot, метель/blizzard:beam:ice, эльфы/elves:swarm|santahat beard bigbelly|eice sc1.1 role
снеговик,снегов,snowman|biped|#ffffff #cfe6f2 #ffffff|7 6 3 5|снежок/snowball:shot:ice, метель/blizzard:beam:ice|tophat carrotnose bigbelly|eice
эльф,elf|biped|#4f9a45 #ffcf33 #f0c9a0|4 7 9 3|стрела/arrow:shot:nature, рывок/dash:melee|longears bow longhair|enature role
гном,дворф,dwarf,gnome|biped|#a8412f #6b4a2a #f0c9a0|7 8 3 7|топор/axe:melee:metal, молот/hammer:slam:metal|vikinghelm axe beard|sc.8 emetal role
гоблин,goblin|biped|#7fb04a #6b4a2a #24401a|4 7 9 3|кинжал/dagger:melee, украсть/steal:beam, банда/gang:swarm|bigears|sc.85 role mon
орк,orc|biped|#5f8a3c #6b4a2a #24401a|8 8 4 5|топор/axe:melee:metal, клич/war cry:beam|shoulders tusks axe|sc1.15 role mon
минотавр,minotaur|biped|#7a4a2c #c9a24a #2a1a12|8 9 5 5|топор/axe:melee:metal, таран/charge:slam|bullhorns shoulders axe|sc1.25
русалк,mermaid|biped|#3fb0a8 #ff9fb2 #d9604a|5 7 6 4|песня/song:beam:water, волна/wave:slam:water|longhair crown trident|ewater role
бог,зевс,тор,посейдон,god,zeus,thor|biped|#f4f1ea #ffcf33 #f0c9a0|7 10 5 5|молния/thunderbolt:beam:electric, молот/hammer:slam:metal|crown beard hammer|eelectric sc1.15 role
нуб,noob,bacon|biped|#ffd23c #3f8fd1 #ffd23c|6 5 5 4|ой/oof:beam, случайный удар/lucky hit:slam|cap|role
курьер,доставщик,courier|biped|#ffcf33 #2b2b33 #f0c9a0|5 6 10 4|пакет/package:shot, опоздал/late again:slam|cap backpack|role
пугал,scarecrow|biped|#d1a54a #6b4a2a #e6c48a|5 6 5 4|вороны/crows:swarm:dark, вилы/pitchfork:melee|cowboyhat trident|enature role
спанчбоб,губк,sponge|biped|#ffe04a #a8683c #ffe04a|7 5 6 4|пузыри/bubbles:swarm:water, лопатка/spatula:melee|tie|ewater
шпион,агент,spy,agent|biped|#2b2f36 #ffffff #f0c9a0|5 8 8 4|тихий выстрел/silent shot:shot:metal, ручка-лазер/laser pen:beam|hair shades tie gun|role
рэпер,рокер,музыкант,rapper,rockstar,musician|biped|#2b2533 #ffcf33 #a8642c|5 8 6 3|басы/bass drop:beam, соло/solo:slam:electric, фанаты/fans:swarm|mohawk shades guitar|role
танк,tank|machine|#5f7a3a #8fa85c #2a2f24|7 8 3 8|пушка/cannon:shot:fire, таран/ram:melee:metal|cannon|emetal
машин,автомобил,тачк,жигул,car,auto|machine|#d9342b #cfe6f2 #2b2b33|6 6 8 6|таран/ram:melee:metal, гудок/honk:beam, дрифт/drift:slam|spoiler|emetal
гоночн,болид,спорткар,ferrari,racecar|machine|#e4492b #ffcf33 #2b2b33|4 7 10 4|нитро/nitro:slam:fire, таран/ram:melee:metal|spoiler rockets|efire
грузовик,фур,камаз,truck,lorry|machine|#3f7fd1 #e8eef2 #2b2b33|9 7 3 7|таран/ram:melee:metal, груз/cargo:shot|chimney|emetal sc1.2
автобус,маршрутк,троллейбус,bus|machine|#ffb02e #ffffff #2b2b33|10 6 3 7|таран/ram:melee:metal, пассажиры/passengers:swarm|cabin|emetal sc1.25
поезд,паровоз,электричк,трамва,train,tram|machine|#2f6f4a #ffcf33 #2b2b33|9 9 4 8|гудок/whistle:beam, под рельсы/full speed:melee:metal|cabin chimney|emetal sc1.2
трактор,комбайн,tractor|machine|#4f9a45 #ffcf33 #2b2b33|8 7 3 7|ковш/bucket:melee:metal, дым/smoke:beam:dark|chimney scoop|enature sc1.1
экскаватор,бульдозер,excavator,bulldozer|machine|#ffb02e #5a636b #2b2b33|9 8 2 8|ковш/bucket:slam:metal, груда камней/rocks:swarm|scoop chimney|emetal sc1.2
такси,taxi|machine|#ffd23c #2b2b33 #2b2b33|6 6 7 6|счётчик/meter:beam, таран/ram:melee|siren|emetal
скор,ambulance|machine|#ffffff #e4492b #2b2b33|7 5 8 6|сирена/siren:beam, лечение/healing:heal, таран/ram:melee|cabin siren|elight
мотоцикл,байк,мопед,motorcycle,bike|machine|#2b2b33 #ff7a2f #17181c|4 8 10 3|рёв мотора/engine roar:beam, наезд/run over:slam|spoiler|efire sc.85
корабл,лодк,яхт,крейсер,ship,boat|machine|#8a5a34 #fff6e6 #3a2418|8 7 3 6|ядра/cannonballs:shot:fire, волна/wave:slam:water|sail|ewater sc1.15
подлодк,субмарин,submarine|machine|#ffcf33 #5a636b #2b2b33|8 7 3 8|торпеда/torpedo:shot:metal, сонар/sonar:beam:water|propeller|ewater
самолёт,самолет,истребител,plane,airplane,jet|machine|#e8eef2 #3f7fd1 #2b2b33|5 8 9 5|ракеты/missiles:swarm:fire, пике/dive:slam|planewings rockets|ewind fly
вертолёт,вертолет,helicopter,chopper|machine|#5f7a3a #cfe6f2 #2b2b33|6 7 7 5|пулемёт/minigun:shot:metal, винт/rotor:beam:wind|propeller rockets|ewind fly
нло,летающ-тарелк,ufo|machine|#b8c4cc #62e0ff #5a636b|5 9 7 5|луч похищения/abduction ray:beam:light, лазер/laser:shot:electric|dome|eelectric fly
дрон,квадрокоптер,drone|machine|#3b4148 #ff7a2f #17181c|3 7 9 4|лазер/laser:beam:electric, груз/payload:shot|propeller|eelectric fly sc.8
холодильник,морозилк,fridge,refrigerator,freezer|thing|#eef3f2 #cfd8d8 #3b4a50|8 6 2 7|мороз из дверцы/freezer blast:beam:ice, упасть сверху/fall over:slam, замороженные пельмени/frozen dumplings:swarm:ice||eice|box 0 1.65 0 1.5 2.2 1.1 0; box 0 1.95 .57 1.46 .05 .04 #9fb0b2; box .58 1.35 .62 .08 .7 .1 #7c8a8d; box .58 2.3 .62 .08 .4 .1 #7c8a8d
тостер,toaster|thing|#e2533a #d9dfe0 #2b2b33|5 7 5 7|горячий тост/hot toast:shot:fire, короткое замыкание/short circuit:beam:electric, крошки/crumbs:swarm||efire|box 0 1.15 0 1.8 1.2 1 0; box 0 1.72 0 1.4 .1 .5 #33383b; box -.25 1.95 .1 .7 .7 .12 #d79a52; box .3 1.85 -.12 .7 .7 .12 #c98a44; box .98 1.2 0 .18 .14 .34 2
чайник,самовар,teapot,kettle|thing|#3e8fb0 #f7f0e0 #20333c|6 6 5 5|кипяток/boiling water:beam:water, крышка/lid:shot, чаепитие/tea time:heal||ewater|ball 0 1.4 0 1.8 1.6 1.6 0; cone 1.05 1.6 0 .4 1 .4 0 0 0 -50; ring -1 1.4 0 .9 1 .6 1; cyl 0 2.2 0 .9 .14 .9 1; ball 0 2.38 0 .24 .24 .24 1
кружк,чашк,стакан,mug,cup,coffee,кофе|thing|#e8e2d4 #4a2513 #3a2418|5 6 7 5|кипяток/hot coffee:beam:fire, бодрость/caffeine:heal, бросок/toss:slam||efire|cyl 0 1.4 0 1.4 1.5 1.4 0; cyl 0 2.13 0 1.2 .06 1.2 1; ring -.85 1.4 0 .8 .9 .7 0
кактус,cactus|thing|#4f9a45 #f47fa5 #1d3a1e|7 6 3 6|иголки/needles:shot:nature, объятия/hug:melee:nature|flower|enature|cyl 0 1.5 0 1 2.1 1 0; ball 0 2.5 0 1 .7 1 0; cyl .85 1.5 0 .35 .8 .35 0 0 0 -50; cyl 1.1 2 0 .35 .8 .35 0; cyl -.85 1.7 0 .35 .8 .35 0 0 0 50; cyl -1.1 2.2 0 .35 .7 .35 0
пицц,pizza|thing|#f2b84b #d8452f #5a2a14|6 6 7 3|горячий сыр/hot cheese:beam:fire, колбаса/pepperoni:shot, шлепок тестом/dough slap:slam||efire|cyl 0 1.7 0 2.3 .24 2.3 #d99a4a 90 0 0; cyl 0 1.7 .08 2 .2 2 #f7cf5e 90 0 0; cyl .5 2.2 .2 .42 .08 .42 #c93a28 90 0 0; cyl -.5 2.1 .2 .42 .08 .42 #c93a28 90 0 0; cyl -.6 1.3 .2 .42 .08 .42 #c93a28 90 0 0; cyl .6 1.25 .2 .42 .08 .42 #c93a28 90 0 0
банан,banana|thing|#ffd93b #8a6a1f #3a2c10|5 6 9 3|кожура/peel:shot, бумеранг/boomerang:melee, скольжение/slip:slam|||cyl 0 1.3 0 .8 1.1 .8 0; cone .15 2.2 0 .75 .9 .75 0 0 0 -14; cyl .3 2.7 0 .18 .3 .18 1 0 0 -14
торнадо,ураган,смерч,tornado,hurricane|thing|#b9cfd2 #e9f2f1 #4a5a5e|6 7 8 3|закрутить/spin:slam:wind, летящая корова/flying cow:shot||ewind fly|ring 0 .5 0 .8 .8 1.2 0 90 0 0; ring .12 .95 0 1.16 1.16 1.2 1 90 0 0; ring -.05 1.4 0 1.52 1.52 1.2 0 90 0 0; ring .1 1.85 0 1.88 1.88 1.2 1 90 0 0; ring -.08 2.3 0 2.24 2.24 1.2 0 90 0 0; cone 0 1.35 0 1.5 2 1.5 #a9c1c5 180 0 0
арбуз,watermelon|thing|#3f8f3a #8fd06a #1f4a1c|8 6 5 5|косточки/seeds:swarm, укатиться/roll:slam, сок/juice:beam:water||enature|ball 0 1.5 0 2.1 1.8 1.8 0; ball 0 1.5 0 .5 1.84 1.84 1; ball 0 1.5 0 2.12 .4 1.5 #2f6f2c; cyl 0 2.4 0 .12 .3 .12 #8a6a34
яблок,apple|thing|#e4392b #ffb0a0 #4a1a12|5 6 7 5|укус/bite back:melee, семечки/seeds:shot|leaf|enature|ball -.25 1.5 0 1.5 1.7 1.6 0; ball .25 1.5 0 1.5 1.7 1.6 0
апельсин,мандарин,orange,tangerine|thing|#ff9a2e #ffd08a #a8501a|6 6 6 5|сок в глаз/juice in the eye:beam:poison, долька/slice:shot|leaf|enature|ball 0 1.5 0 1.9 1.8 1.8 0
клубник,ягод,вишн,малин,strawberry,cherry,berry|thing|#e4324b #ffd23c #4a1220|4 7 8 3|варенье/jam:shot, ягодный дождь/berry rain:swarm|leaves|enature|cone 0 1.25 0 1.7 1.6 1.5 0 180 0 0; ball 0 1.9 0 1.7 .7 1.5 0; ball -.35 1.6 .66 .1 .14 .08 1; ball .4 1.7 .66 .1 .14 .08 1; ball 0 1.1 .5 .1 .14 .08 1
ананас,pineapple|thing|#e8b03a #a87420 #4a3010|6 7 5 6|колючки/spikes:shot, с дерева/drop:slam|leaves|enature|ball 0 1.45 0 1.5 1.9 1.5 0; ring 0 1.1 0 1.7 1.7 .6 1 90 0 0; ring 0 1.5 0 1.76 1.76 .6 1 90 0 0; ring 0 1.9 0 1.6 1.6 .6 1 90 0 0
тыкв,pumpkin|thing|#f0842a #c8601a #5a2a0c|8 6 4 6|семечки/seeds:swarm, свет изнутри/inner glow:beam:fire|leaf|edark|ball -.5 1.35 0 1.3 1.6 1.6 0; ball .5 1.35 0 1.3 1.6 1.6 0; ball 0 1.35 0 1.2 1.7 1.8 0
гриб,мухомор,mushroom,toadstool|thing|#d9342b #fff6e6 #6b4a3a|6 6 5 5|споры/spores:swarm:poison, шляпой/cap bash:melee||epoison|cyl 0 1.2 0 1.05 1.3 .95 1; ball 0 2 0 2.2 1.3 2 0; ball .6 2.4 .5 .4 .24 .4 1; ball -.5 2.45 .5 .45 .24 .4 1; ball 0 2.6 -.1 .5 .2 .5 1
бургер,гамбургер,чизбургер,burger,hamburger|thing|#d9903c #5fae3f #5a2a14|7 7 4 5|котлета/patty:shot, соус/sauce:beam, сплющить/squash:slam||efire|cyl 0 .85 0 2 .45 1.8 0; cyl 0 1.15 0 2.15 .2 1.95 #5fae3f; cyl 0 1.35 0 2.05 .3 1.85 #6b3a1f; box 0 1.55 0 1.9 .08 1.7 #ffcf33 0 20 0; ball 0 1.8 0 2.1 1.2 1.9 0; ball .4 2.32 .4 .12 .1 .16 #fff1dc; ball -.4 2.34 .3 .12 .1 .16 #fff1dc; ball 0 2.4 0 .12 .1 .16 #fff1dc
хот-дог,хотдог,hotdog|thing|#e0a050 #d9502f #6b3a1a|6 6 8 4|горчица/mustard:beam:fire, сосиска/sausage:melee||efire|cyl -.32 1.5 0 .7 2 .9 0; cyl .32 1.5 0 .7 2 .9 0; cyl 0 1.6 .2 .5 2.4 .6 1; box 0 1.9 .52 .1 .7 .06 #ffcf33 0 0 20
шаурм,шаверм,донер,буррито,kebab,burrito,shawarma|thing|#e6c08a #5fae3f #6b3a1a|7 8 5 4|чесночный соус/garlic sauce:beam:poison, мясо/meat:shot, сытость/full belly:heal|||cyl 0 1.4 0 1.1 1.7 1 0 0 0 4; ball .2 2.3 0 .6 .4 .6 #5fae3f; ball -.2 2.3 .1 .5 .4 .5 #d9342b; ball 0 2.35 -.2 .5 .4 .5 #a8683c; cyl 0 .95 0 1.14 .8 1.04 #e8eef2
суши,ролл,sushi|thing|#fffaf0 #ff8a5a #1f3a2a|5 6 7 4|васаби/wasabi:beam:fire, соевый соус/soy sauce:shot:dark||ewater|box 0 1.2 0 1.9 .9 1.2 0; box 0 1.75 0 2 .4 1.25 1; box 0 1.4 0 .5 1.36 1.3 2
торт,кекс,пирожн,cake,cupcake|thing|#ffc0d4 #fff6e6 #8a4a2c|7 6 4 4|крем/cream:beam, вишенка/cherry:shot, сладкий сон/sugar rest:heal|candle||cyl 0 1 0 2 .8 1.8 0; cyl 0 1.4 0 2.05 .14 1.85 1; cyl 0 1.75 0 1.4 .6 1.3 1; ball .5 2.1 .2 .22 .22 .22 #e4324b; ball -.5 2.1 .2 .22 .22 .22 #e4324b
пончик,donut,doughnut|thing|#ff8fc0 #d9a05a #7a4a2a|6 6 8 4|глазурь/glaze:shot, катиться/roll:slam, посыпка/sprinkles:swarm|||ring 0 1.6 -.05 2.5 2.5 4 1; ring 0 1.6 .1 2.45 2.45 3.4 0; box .7 2.1 .52 .22 .08 .06 #62e0ff 0 0 30; box -.75 1.9 .52 .22 .08 .06 #ffcf33 0 0 -40; box .8 1.2 .52 .22 .08 .06 #5cff7a 0 0 80; ball 0 1.55 0 .9 .9 .5 1
морожен,пломбир,ice-cream,icecream|thing|#ffd0e0 #e0a050 #8a4a2c|5 7 6 3|мороз/brain freeze:beam:ice, шарик/scoop:shot:ice||eice|cone 0 1.05 0 1.3 1.6 1.2 1 180 0 0; ball 0 1.95 0 1.6 1.4 1.4 0; ball 0 2.7 0 1 .9 .9 #fff6e6; ball 0 3.15 0 .26 .26 .26 #e4324b
яйц,яичн,egg|thing|#fff1dc #ffcf33 #a87a4a|3 7 8 4|желток/yolk:shot, разбиться/crack:slam, цыплёнок/chick:swarm|||ball 0 1.5 0 1.6 2 1.6 0
хлеб,батон,булк,багет,bread,baguette,loaf|thing|#d9963c #f6dfae #7a4a1c|7 5 5 5|крошки/crumbs:swarm, батоном/loaf bash:melee, сытость/full belly:heal|||box 0 1.3 0 1.5 1.5 1 0; ball -.4 2.05 0 .95 .8 1 0; ball .4 2.05 0 .95 .8 1 0; box 0 1.4 .05 1.25 1.4 1 1
сыр,cheese|thing|#ffcf33 #e8a820 #8a6010|6 6 6 5|дырка/hole:beam, запах/smell:shot:poison, мыши/mice:swarm|||box 0 1.35 0 1.9 1.5 1.1 0; ball .5 1.9 .5 .4 .4 .2 1; ball -.6 1.1 .5 .3 .3 .2 1; ball .65 .95 .5 .3 .3 .2 1; ball -.5 2 .5 .24 .24 .2 1
морков,морковк,carrot|thing|#ff8a24 #5fae3f #a84a0c|5 7 8 4|тычок/poke:melee:nature, витамины/vitamins:heal, дротик/dart:shot|leaves|enature|cone 0 1.4 0 1.3 2.3 1.2 0 180 0 0; ball 0 2.45 0 1.3 .5 1.2 0
огур,огурец,cucumber,pickle|thing|#5fae3f #a8d87a #24501c|6 6 7 4|рассол/brine:beam:water, прыщики/bumps:shot||enature|cyl 0 1.5 0 1.1 1.6 1 0; ball 0 2.3 0 1.1 .9 1 0; ball 0 .75 0 1.1 .9 1 0; ball .3 1.9 .46 .14 .14 .1 1; ball -.3 1 .46 .14 .14 .1 1
помидор,томат,tomato|thing|#e4392b #5fae3f #5a1410|5 7 6 4|кетчуп/ketchup:beam, шлёп/splat:slam|leaves|enature|ball 0 1.45 0 2 1.7 1.8 0
лук,чеснок,onion,garlic|thing|#d9a0b0 #f6e6d0 #6b3a4a|6 7 4 4|слёзы/tears:beam:water, кольца/rings:shot:poison|leaves|epoison|ball 0 1.35 0 1.8 1.6 1.7 0; cone 0 2.15 0 .7 .7 .7 1
кукуруз,попкорн,corn,popcorn|thing|#ffd23c #5fae3f #8a6010|6 7 6 4|попкорн/popcorn:swarm:fire, початок/cob:melee||enature|ball 0 1.65 0 1.2 2.3 1.1 0; cone -.5 1.1 0 .6 1.5 .8 1 0 0 14; cone .5 1.1 0 .6 1.5 .8 1 0 0 -14
борщ,суп,щи,лапш,рамен,soup,ramen,noodle|thing|#c8322f #fff6e6 #3f6f9a|7 7 4 4|кипяток/hot broth:beam:fire, сметана/sour cream:heal, лапша/noodles:shot||efire|ball 0 1.2 0 2.3 1.25 2 2; cyl 0 1.72 0 2.34 .22 2.04 1; cyl 0 1.8 0 2 .12 1.75 0; ball .3 1.9 .3 .6 .2 .5 #ffffff; cone -.4 2 .1 .2 .4 .2 #5fae3f
блин,олад,pancake|thing|#e6a84a #ffcf33 #7a4a1c|6 5 6 4|комом/lumpy first one:slam, масло/butter:shot, сироп/syrup:beam|||cyl 0 .9 0 2.1 .3 1.9 0; cyl .06 1.2 0 2 .3 1.8 #d9963c; cyl -.05 1.5 0 2.1 .3 1.9 0; cyl 0 1.8 0 2 .3 1.8 #d9963c; box 0 2.02 .1 .5 .2 .5 1
шоколад,шоколадк,chocolate|thing|#5a2f1a #8a4f2c #2a140a|7 6 5 5|плитка/bar:melee, сладость/sweetness:heal, орехи/nuts:swarm|||box 0 1.5 0 1.6 2 .5 0; box -.38 2 .28 .66 .55 .12 1; box .38 2 .28 .66 .55 .12 1; box -.38 1 .28 .66 .55 .12 1; box .38 1 .28 .66 .55 .12 1
конфет,леденец,candy,lollipop|thing|#ff5b7f #ffffff #7a1f3a|4 6 9 4|кариес/cavity:shot:poison, фантик/wrapper:beam|||ball 0 1.5 0 1.6 1.5 1.5 0; ring 0 1.5 0 1.66 1.66 1.2 1 0 90 0; cone 1.15 1.5 0 .9 .7 .3 0 0 0 90; cone -1.15 1.5 0 .9 .7 .3 0 0 0 -90
кол,газировк,лимонад,энергетик,банк,cola,soda,coke,can|thing|#d9342b #e8eef2 #5a1410|4 7 9 4|газы/fizz:beam, открывашка/tab:shot:metal, заряд сахара/sugar rush:heal||ewater|cyl 0 1.5 0 1.3 1.9 1.3 0; cyl 0 2.46 0 1.15 .1 1.15 1; cyl 0 .54 0 1.15 .1 1.15 1; box 0 1.5 .02 1.31 .3 1.3 1 0 0 14
молок,кефир,milk|thing|#f6f9fb #3f8fd1 #2f5a8a|7 5 5 5|кальций/calcium:heal, брызги/splash:beam:water, пакетом/carton bash:slam||ewater|box 0 1.4 0 1.3 1.7 1.2 0; box 0 1.1 0 1.32 .5 1.22 1; box 0 2.4 0 1.3 .4 .2 0; cone 0 2.3 0 1.5 .6 1.4 0
дерев,дуб,берёз,берез,пальм,tree,oak,palm|thing|#4f9a3a #7a4f2c #2f4a1c|9 5 2 7|корни/roots:slam:nature, жёлуди/acorns:swarm:nature, ветка/branch:melee||enature sc1.15|cyl 0 1.2 0 .9 1.6 .8 1; ball 0 2.4 0 2.2 1.5 1.8 0; ball -.7 2.1 .1 1.2 1 1.2 #5fae45; ball .75 2.2 0 1.2 1 1.2 #5fae45
ёлк,елк,ель,сосн,christmas-tree,pine|thing|#2f7a45 #ffcf33 #5a3a1c|8 6 3 6|иголки/needles:swarm:nature, шарик/ornament:shot, гирлянда/lights:beam:electric||enature|cyl 0 .7 0 .5 .5 .5 2; cone 0 1.4 0 2.2 1.4 2 0; cone 0 2.1 0 1.7 1.2 1.5 0; cone 0 2.75 0 1.2 1 1.1 0; ball 0 3.35 0 .36 .36 .2 1 *; ball .6 1.2 .7 .24 .24 .24 #e4324b; ball -.6 1.3 .65 .24 .24 .24 #3f8fd1; ball .1 2.4 .5 .22 .22 .22 #ffcf33
цвет,цветок,цветоч,роз,ромашк,тюльпан,подсолнух,flower,rose,daisy,sunflower|thing|#ff7fb0 #ffcf33 #3f8f3a|4 7 6 4|пыльца/pollen:swarm:nature, шипы/thorns:shot:nature, запах/scent:heal||enature|cyl 0 .9 0 .3 1 .3 2; ball 0 1.9 .05 1.1 1.1 .7 1; ball 0 2.7 0 .8 .8 .3 0; ball .72 2.3 0 .8 .8 .3 0; ball -.72 2.3 0 .8 .8 .3 0; ball .72 1.5 0 .8 .8 .3 0; ball -.72 1.5 0 .8 .8 .3 0; ball 0 1.1 0 .8 .8 .3 0
камен,булыжник,кирпич,скал,stone,rock,brick|thing|#8d8a84 #a8a49c #4a4844|8 7 1 10|упасть/drop:slam, осколок/shard:shot|||ball 0 1.3 0 2.1 1.7 1.7 0; box .5 1.6 .1 1 .9 1 1 20 30 10; box -.55 1.1 .1 1 .8 1.1 1 -10 20 -14
гор,эверест,айсберг,mountain,iceberg|thing|#7f8a94 #ffffff #4a5058|10 7 1 8|лавина/avalanche:slam:ice, камнепад/rockfall:swarm||eice sc1.3|cone 0 1.7 0 2.6 2.6 2 0; cone 0 2.6 0 1.1 1.1 .9 1; cone -.8 1.2 .1 1.4 1.6 1.4 0; cone .85 1.1 .1 1.3 1.4 1.3 0
вулкан,volcano|thing|#5a3f38 #ff6a1f #2a1a16|8 9 1 7|извержение/eruption:beam:fire, лавовые бомбы/lava bombs:swarm:fire, дрожь земли/tremor:slam||efire sc1.2|cone 0 1.55 0 2.7 2.2 2.1 0; cyl 0 2.3 0 1.05 .5 1 0; cyl 0 2.55 0 .84 .1 .8 1 *; cone .55 1.9 .5 .3 1.1 .2 1 -14 0 14 *; cone -.5 1.8 .52 .26 1.2 .2 1 -14 0 -12 *; ball 0 2.75 0 .3 .3 .3 1 *
дом,домик,изб,хрущёвк,небоскрёб,house,home,building|thing|#e8c48a #b5432f #6b4a2a|9 6 1 8|дверью/door slam:melee, кирпичи/bricks:swarm, соседи/neighbours:beam|||box 0 1.4 0 1.9 1.6 1.4 0; cone 0 2.65 0 2.7 1.1 2.1 1 0 45 0; box .6 2.8 -.2 .3 .7 .3 #8a3a2c; box -.6 1.9 .71 .4 .4 .06 #9fe4ff; box .6 1.9 .71 .4 .4 .06 #9fe4ff
замок,крепост,башн,castle,tower,fortress|thing|#a8a49c #d9342b #5a5650|10 6 1 9|катапульта/catapult:shot, ворота/gate:shield, стража/guards:swarm||emetal sc1.15|box 0 1.4 0 1.7 1.7 1.3 0; cyl -.95 1.6 0 .7 2.3 .7 0; cyl .95 1.6 0 .7 2.3 .7 0; cone -.95 3.1 0 .9 .9 .9 1; cone .95 3.1 0 .9 .9 .9 1; box -.4 2.35 .4 .3 .3 .3 0; box .4 2.35 .4 .3 .3 .3 0
собор,храм,церк,cathedral,church,temple|thing|#e8d9b0 #3c8f6a #5a3a2a|9 7 2 7|колокол/bell:beam:light, витраж/stained glass:shot:light||elight sc1.15|box 0 1.4 0 1.7 1.7 1.2 0; cone 0 2.8 0 1.2 1.1 1.2 1; box -.8 1.8 0 .55 2.4 .7 #d9c696; box .8 1.8 0 .55 2.4 .7 #d9c696; cone -.8 3.3 0 .7 .8 .8 #c23b2e; cone .8 3.3 0 .7 .8 .8 #c23b2e
телевизор,телик,tv,television|thing|#2f3338 #6fd0ff #17181c|6 7 4 5|реклама/commercials:beam, помехи/static:swarm:electric, пульт/remote:shot|antenna|eelectric|box 0 1.5 0 2.2 1.6 .8 0; box 0 1.5 .4 1.9 1.3 .08 #3f8fb8
телефон,айфон,смартфон,phone,iphone,smartphone|thing|#2b2b33 #6fd0ff #17181c|4 8 8 4|уведомления/notifications:swarm:electric, вспышка/flash:beam:light, звонок мамы/mom calling:slam||eelectric|box 0 1.6 0 1.3 2.3 .4 0; box 0 1.6 .2 1.12 2.05 .06 #3f8fb8
компьютер,ноутбук,комп,пк,монитор,computer,laptop,pc,monitor|thing|#d8dde0 #3f8fb8 #3b4148|6 8 4 5|синий экран/blue screen:beam:electric, вирус/virus:swarm:poison, обновление/update:heal||eelectric|box 0 1.75 0 2.1 1.4 .3 0; box 0 1.75 .16 1.85 1.15 .06 1; box 0 .95 .2 .4 .4 .3 0; box 0 .75 .3 1.7 .14 .9 0
видеокарт,gpu,graphics-card|thing|#2b2f36 #5cff7a #17181c|5 10 6 4|перегрев/overheat:beam:fire, кадры/frames:swarm:electric, вентилятор/fan:slam:wind||eelectric|box 0 1.5 0 2.4 1.3 .6 0; ring -.6 1.5 .32 1 1 .8 1; ring .6 1.5 .32 1 1 .8 1; box 0 .82 0 1.8 .12 .3 #ffcf33
клавиатур,keyboard|thing|#f4efe4 #ef5b3a #7fbfae|5 7 7 5|клавиши/keys:swarm, caps lock/caps lock:beam, enter/enter:slam||eelectric|box 0 1.5 0 2.5 1.2 .3 0; box -.8 1.8 .2 .4 .32 .16 2; box -.3 1.8 .2 .4 .32 .16 #ffffff; box .8 1.8 .2 .4 .32 .16 1; box -.8 1.2 .2 .4 .32 .16 #ffffff; box .8 1.2 .2 .4 .32 .16 #ffffff; box 0 1.05 .2 1 .26 .16 #ffffff
утюг,iron|thing|#3f8fd1 #e8eef2 #24303a|5 8 6 7|пар/steam:beam:water, раскалённый/red hot:melee:fire||emetal|box 0 .95 0 1.7 .3 1.1 1; ball 0 1.35 0 1.6 1.1 1 0; cyl 0 2.1 0 .28 1.3 .28 2 0 0 90; cyl -.6 1.8 0 .24 .7 .24 2; cyl .6 1.8 0 .24 .7 .24 2
стиральн,стиралк,washing,washer|thing|#f4f6f8 #6fb8e0 #5a636b|8 6 3 7|отжим/spin cycle:slam:water, пена/foam:beam:water, носок/lost sock:shot||ewater|box 0 1.5 0 1.7 1.9 1.3 0; cyl 0 1.35 .62 1.2 .12 1.2 2 90 0 0; cyl 0 1.35 .68 1 .1 1 1 90 0 0; box 0 2.25 .64 1.5 .24 .06 2
микроволновк,печк,духовк,плит,microwave,oven,stove|thing|#e8eef2 #ff8a2e #2b2f36|6 8 4 7|дзынь/ding:beam:fire, вилка внутри/fork inside:slam:electric||efire|box 0 1.4 0 2.1 1.4 1.1 0; box -.25 1.4 .55 1.3 1 .06 2; box .8 1.4 .56 .3 .9 .04 #9fb0b2; box .8 1.7 .59 .2 .12 .04 1 *
пылесос,vacuum|thing|#d9342b #3b4148 #17181c|6 7 5 6|засосать/suck in:beam:wind, пыль/dust:swarm:dark||ewind|ball 0 1.2 0 2 1.4 1.8 0; cyl .7 1.9 .3 .22 1.3 .22 2 0 0 -30; box 1.05 2.5 .4 .8 .2 .4 2; cyl 0 1.2 0 2.05 .2 1.85 1
унитаз,туалет,toilet,skibidi|thing|#f6f9fb #9fd8f0 #8a979f|7 7 3 7|смыв/flush:beam:water, крышка/lid:melee, ёршик/brush:shot||ewater|cyl 0 .95 .1 1.3 .9 1.4 0; ball 0 1.35 .15 1.9 .8 1.9 0; cyl 0 1.6 .15 1.7 .1 1.7 1; box 0 2.1 -.65 1.7 1.3 .5 0; box .5 2.8 -.65 .3 .12 .3 #cfd8d8
кроват,диван,кресл,bed,sofa,couch,chair,стул|thing|#a8412f #ffcf9a #5a3a1c|9 5 2 6|подушка/pillow:shot, сон/sleep:heal, пружина/spring:slam|||box 0 1 .1 2.2 .7 1.3 0; box 0 1.75 -.45 2.2 1.2 .4 0; box -1.1 1.35 .1 .35 .9 1.3 0; box 1.1 1.35 .1 .35 .9 1.3 0; box 0 1.4 .2 1.6 .2 1 1
шкаф,комод,wardrobe,closet|thing|#9a6a3c #c99a5a #4a2f18|9 6 1 8|упасть/fall over:slam, вешалки/hangers:swarm, скелет в шкафу/skeleton inside:shot:dark|||box 0 1.6 0 1.8 2.1 1 0; box -.42 1.6 .5 .78 1.9 .06 1; box .42 1.6 .5 .78 1.9 .06 1; ball -.1 1.4 .56 .12 .12 .1 #ffcf33; ball .1 1.4 .56 .12 .12 .1 #ffcf33
ламп,лампочк,фонар,торшер,lamp,lantern,bulb|thing|#ffe37a #5a636b #3b4148|4 8 6 4|вспышка/flash:beam:light, ток/current:melee:electric||elight|ball 0 1.8 0 1.6 1.6 1.5 0 *; cyl 0 .9 0 .8 .5 .8 1; cyl 0 .65 0 .6 .2 .6 2
час,часы,будильник,clock,alarm|thing|#d9342b #fff6e6 #2b2b33|5 7 7 5|дзы-ы-ынь/riiing:beam, стрелка/clock hand:melee:metal, назад на минуту/rewind:heal||emetal|cyl 0 1.5 0 2 .6 2 0 90 0 0; cyl 0 1.5 .1 1.75 .5 1.75 1 90 0 0; ball -.7 2.5 0 .7 .5 .5 0; ball .7 2.5 0 .7 .5 .5 0; box .75 1.6 .36 .1 .5 .05 2
книг,учебник,словар,book|thing|#3f56b5 #fff6e6 #ffcf33|6 7 4 6|скучная глава/boring chapter:beam, том второй/volume two:slam, закладка/bookmark:shot||elight|box 0 1.5 0 1.7 2.1 .7 0; box .06 1.5 0 1.66 1.95 .55 1; box -.8 1.5 0 .12 2.1 .72 0; box 0 2 .36 1 .3 .04 2
карандаш,ручк,маркер,pencil,pen|thing|#ffcf33 #ff8fa0 #2b2b33|4 7 9 4|укол/stab:melee, каракули/scribble:beam, ластик/eraser:heal|||cyl 0 1.35 0 .95 1.6 .95 0; cone 0 2.6 0 .95 1 .95 #f0d0a0; cone 0 2.97 0 .3 .32 .3 2; cyl 0 .6 0 1 .2 1 1
сундук,чемодан,chest,suitcase|thing|#8a5a2c #ffcf33 #4a2f18|8 6 3 7|монеты/coins:swarm:metal, крышка/lid chomp:melee, проклятое золото/cursed gold:beam:dark||emetal|box 0 1.1 0 2 1 1.3 0; cyl 0 1.65 0 1.3 2 1.3 0 0 0 90; box -.7 1.4 0 .2 1.6 1.36 1; box .7 1.4 0 .2 1.6 1.36 1
мусор,мусорк,помойк,ведр,бочк,trash,garbage,bucket,barrel|thing|#6b8a7a #4a5f54 #2a3a32|7 6 3 7|вонь/stink:beam:poison, крышка/lid:shot:metal, крысы/rats:swarm||epoison|cyl 0 1.3 0 1.6 1.7 1.5 0; cyl 0 2.2 0 1.75 .16 1.65 1; ball 0 2.34 0 .5 .24 .5 1; cyl 0 .9 0 1.64 .1 1.54 1; cyl 0 1.7 0 1.64 .1 1.54 1
носок,носк,sock|thing|#f4f1ea #d9342b #8a8278|4 7 7 3|запах/smell:beam:poison, пара/lost twin:swarm||epoison|cyl 0 1.8 0 1 1.7 .9 0; box 0 .95 .3 1 .7 1.5 0; cyl 0 2.4 0 1.06 .2 .96 1; cyl 0 2.05 0 1.06 .16 .96 1
тапок,тапк,ботинок,ботин,кроссовк,сапог,slipper,shoe,boot,sneaker|thing|#e4492b #fff1da #1f7d74|5 8 7 4|шлёп/slap:melee, полёт/throw:shot, топот/stomp:slam|||box 0 .9 .1 1.4 .35 1.9 1; box 0 1.3 -.3 1.35 .8 1 0; ball 0 1.25 .5 1.4 .9 1.3 0; box 0 1.9 -.5 1.3 .6 .6 0
штан,трус,джинс,pants,jeans,underwear|thing|#3f6fb0 #ffcf33 #24406a|6 6 7 4|пинок/kick:melee, ремень/belt:beam|||box 0 2 0 1.6 .7 .9 0; box -.45 1.2 0 .7 1.3 .85 0; box .45 1.2 0 .7 1.3 .85 0; box 0 2.3 0 1.64 .16 .94 #6b4a2a; box 0 2.3 .48 .26 .24 .06 1
зонт,зонтик,umbrella|thing|#d9342b #fff6e6 #6b4a2a|4 6 8 6|открыться/pop open:shield, тычок/poke:melee, ветер/gust:beam:wind||ewater|cyl 0 1.45 0 .5 2 .5 #f0d8b0; ball 0 2.75 0 2.6 1.1 2.6 0; cone 0 3.4 0 .16 .5 .16 2
подушк,одеял,pillow,blanket|thing|#f4f1ea #9fc8e8 #8a9aa8|8 4 5 5|перья/feathers:swarm, удушить сном/lullaby:beam, сон/nap:heal|||ball 0 1.4 0 2.3 1.6 1 0; box 0 1.4 0 2 1.3 .7 0; cone .95 2.05 0 .3 .4 .3 0 0 0 -45; cone -.95 2.05 0 .3 .4 .3 0 0 0 45
гитар,скрипк,guitar,violin|thing|#c4512f #ffcf9a #5a2a14|4 8 7 3|рифф/riff:beam:electric, об пол/smash:slam, струна/string:melee||eelectric|ball 0 1.1 0 1.8 1.4 .7 0; ball 0 1.85 0 1.3 1.1 .7 0; box 0 2.75 0 .34 1.5 .2 2; box 0 3.5 0 .5 .4 .2 2
барабан,рояль,пианин,drum,piano|thing|#d9342b #fff6e6 #2b2b33|7 7 3 7|бум/boom:beam, ритм/rhythm:swarm, упасть с крыши/drop from roof:slam|||cyl 0 1.4 0 2 1.4 1.8 0; cyl 0 2.12 0 2.06 .12 1.86 1; cyl 0 .7 0 2.06 .12 1.86 1; cyl .5 2.5 .2 .1 1 .1 #d9a05a 40 0 -40; cyl -.5 2.5 .2 .1 1 .1 #d9a05a 40 0 40
кубик,куб,игрушк,лего,cube,dice,lego,toy|thing|#3f8fd1 #ffffff #1f4a7a|6 6 6 6|шесть!/six!:shot, босой ногой/barefoot step:slam, детали/pieces:swarm|||box 0 1.4 0 1.7 1.7 1.5 0; cyl -.4 2.3 .35 .5 .2 .5 0; cyl .4 2.3 .35 .5 .2 .5 0; cyl -.4 2.3 -.35 .5 .2 .5 0; cyl .4 2.3 -.35 .5 .2 .5 0
звезд,звёзд,star|thing|#ffcf33 #fff1a8 #a87a10|5 8 7 4|падение/falling star:slam:light, сияние/shine:beam:light||elight fly|ball 0 1.6 0 1.4 1.4 .8 0; cone 0 2.6 0 .9 1.1 .6 0; cone 1 1.95 0 .9 1.1 .6 0 0 0 -72; cone -1 1.95 0 .9 1.1 .6 0 0 0 72; cone .62 .75 0 .9 1.1 .6 0 0 0 -144; cone -.62 .75 0 .9 1.1 .6 0 0 0 144
сердц,сердеч,любов,heart,love|thing|#ff3b5f #ffb0c0 #7a1428|7 6 6 4|любовь/love:heal, разбить/heartbreak:slam, стрела/arrow:shot||elight|ball -.45 1.85 0 1.2 1.2 .8 0; ball .45 1.85 0 1.2 1.2 .8 0; cone 0 1.15 0 1.85 1.5 .8 0 180 0 0
монет,деньг,денег,доллар,рубл,биткоин,coin,money,dollar,bitcoin,robux|thing|#ffcf33 #fff1a8 #a87a10|5 7 7 6|купить победу/buy a win:beam:metal, мелочь/small change:swarm:metal, орёл или решка/coin flip:slam||emetal|cyl 0 1.6 0 2 .4 2 0 90 0 0; cyl 0 1.6 .06 1.7 .36 1.7 1 90 0 0; box .72 1.6 .26 .1 .9 .06 0; box -.72 1.6 .26 .1 .9 .06 0
алмаз,бриллиант,кристал,изумруд,рубин,diamond,crystal,gem,ruby,emerald|thing|#6fe0ff #ffffff #2f7a9a|6 8 4 9|блеск/shine:beam:light, грань/sharp edge:melee, осколки/shards:swarm||elight|cone 0 1.2 0 1.9 1.6 1.7 0 180 0 0; cyl 0 2.15 0 1.9 .4 1.7 0; cone 0 2.4 0 1.5 .5 1.3 1
подар,подарок,коробк,gift,present,box|thing|#d9342b #ffcf33 #7a1f18|6 6 6 5|сюрприз/surprise:swarm, лента/ribbon:beam, внутри носки/socks inside:shot|||box 0 1.35 0 1.8 1.5 1.5 0; box 0 2.15 0 1.95 .3 1.65 0; box 0 1.4 0 .3 1.6 1.54 1; box 0 2.16 0 .32 .32 1.7 1; ring -.25 2.5 0 .5 .5 .8 1 0 0 30; ring .25 2.5 0 .5 .5 .8 1 0 0 -30
ракет,rocket,missile,spaceship|thing|#f4f6f8 #e4492b #5a636b|5 9 8 4|старт/lift-off:slam:fire, пламя/exhaust:beam:fire, ступень/booster:shot||efire fly|cyl 0 1.6 0 1.1 1.9 1.1 0; cone 0 3 0 1.1 1 1.1 1; cone .7 .9 0 .6 1 .2 1; cone -.7 .9 0 .6 1 .2 1; cone 0 .35 0 .8 .8 .8 #ff9a2e 180 0 0 *
свеч,свечк,candle|thing|#fff1dc #ffb02e #c9b08a|4 7 6 3|огонёк/little flame:beam:fire, воск/hot wax:shot:fire|candle|efire|cyl 0 1.5 0 1.1 1.9 1.1 0; ball .4 2.3 .3 .4 .6 .4 0; ball -.45 2.1 .3 .3 .7 .3 0
снежинк,снег,snowflake,snow|thing|#cfeaff #ffffff #6fa8d0|3 7 9 3|метель/blizzard:beam:ice, сосулька/icicle:shot:ice||eice fly|ball 0 1.6 0 1.1 1.1 .5 0; box 0 1.6 0 .22 2.8 .2 0; box 0 1.6 0 .22 2.8 .2 0 0 0 60; box 0 1.6 0 .22 2.8 .2 0 0 0 -60
огон,огонь,пламя,костёр,костер,fire,flame,campfire|thing|#ff7a1f #ffd23c #7a1f0c|4 9 7 2|ожог/burn:beam:fire, искры/sparks:swarm:fire||efire|cone 0 1.6 0 1.7 2.2 1.5 0 *; cone -.5 1.2 .1 1 1.5 1 0 0 0 12 *; cone .5 1.25 .1 1 1.6 1 0 0 0 -12 *; cone 0 1.3 .35 1 1.5 .9 1 *
вода,вод,капл,волн,цунам,water,drop,wave,tsunami|thing|#3f9ae0 #bfe8ff #1f4f7a|8 6 6 3|волна/wave:slam:water, струя/jet:beam:water||ewater|ball 0 1.25 0 1.9 1.6 1.7 0; cone 0 2.2 0 1.4 1.6 1.3 0; ball .4 1.7 .6 .3 .4 .2 1
меч,кинжал,sword,blade|thing|#dfe8ee #ffcf33 #6b4a2a|3 10 8 4|разрез/slash:melee:metal, вихрь/blade storm:slam:metal||emetal|box 0 2.2 0 .7 2.4 .24 0; cone 0 3.6 0 .7 .5 .24 0; box 0 1 0 1.8 .26 .4 1; cyl 0 .7 0 .4 .5 .4 2
молот,молоток,hammer|thing|#8d979d #8a5a34 #4a5258|6 10 3 7|удар/smash:slam:metal, гром/thunder:beam:electric||emetal|cyl 0 1.3 0 .6 1.7 .6 1; box 0 2.6 0 2.2 1 1.1 0; cyl 1.12 2.6 0 1.1 .1 1.2 2 0 0 90; cyl -1.12 2.6 0 1.1 .1 1.2 2 0 0 90
нейросет,ии,чатгпт,гпт,клод,ai,chatgpt,gpt,claude,llm|thing|#2f8f86 #8fffe0 #14302c|5 9 6 5|галлюцинация/hallucination:beam:electric, умный ответ/smart answer:shot:light, копии/instances:swarm||eelectric|ball 0 1.6 0 1.7 1.6 1.5 0; ring 0 2.35 0 1.5 1.5 .5 1 90 0 0 *; ring 0 .98 0 1.7 1.7 .5 1 90 0 0 *; ball .75 2.35 0 .22 .22 .22 #ffffff *; ball -.85 .98 0 .22 .22 .22 #ffffff *
`
export const ENDS = ['', ...'а я о е ё ы и у ю ь й ом ем ём ой ей ою ею ам ям ах ях ов ев ый ий ая яя ое ее ые ие ого его ому ему ым им ами ями ых их ую юю ик ек ок ка ко ки ку кой ке чик чика ик ика очка очки ушка ушки ица ицы ицу иц ицей ья ье ьи ью ьев ьям ьями ьях ьей ца цы цу ень ня ни ень ок ка ки s es y ies'.split(' ')]
const parseParts = s => (s || '').split(';').map(x => x.trim()).filter(Boolean).map(x => { const glow = x.endsWith('*'), t = x.replace('*', '').trim().split(/\s+/), n = t.slice(1, 7).map(Number); return { s: t[0], at: n.slice(0, 3), size: n.slice(3, 6), c: t[7], rot: t.length > 8 ? t.slice(8, 11).map(Number) : [0, 0, 0], ...(glow ? { glow: true } : {}) } })
export const parseAttacks = s => s.split(',').map(a => { const [n, kind, element] = a.trim().split(':'), [ru, en] = n.split('/'); return { name: ru, en: en || ru, kind, ...(element ? { element } : {}) } })
export const WORDS = TXT.trim().split('\n').map(line => {
  const [k, plan, c, st, at, kit = '', opt = '', parts = ''] = line.split('|'), [hp, power, speed, armor] = st.split(' ').map(Number), w = { stems: k.split(','), plan, colors: c.split(' '), stats: { hp, power, speed, armor }, attacks: parseAttacks(at), kit: kit.split(' ').filter(Boolean), extra: parseParts(parts) }
  for (const o of opt.split(' ').filter(Boolean)) { if (o === 'fly' || o === 'role' || o === 'mon' || o === 'nowings') w[o] = true; else if (o.startsWith('eyes')) w.eyes = +o.slice(4); else if (o.startsWith('sc')) w.scale = +o.slice(2); else if (o.startsWith('neck')) w.neck = +o.slice(4); else if (o.startsWith('b=')) w.body = o.slice(2); else if (o[0] === 'e') w.element = o.slice(1) } return w
})
export const KIT = Object.fromEntries(Object.entries(KITS).map(([k, [on, s]]) => [k, { on, parts: parseParts(s).map(p => on === 'chest' ? { ...p, at: [p.at[0], p.at[1] - 1.35, p.at[2] - .42] } : p) }]))
// признаки: основа → что меняет
export const TRAITS = `
красн,алый,алая,бордов,red|c#d9342b
син,синий,синяя,blue|c#2f62d1
голубой,голубая,голубое,голубого,cyan|c#5fc0ee
зелён,зелен,green|c#4fae3f
жёлт,желт,yellow|c#ffcf33
оранжев,рыж,orange|c#ff8a24
розов,pink|c#ff8fc0
фиолетов,сиренев,purple,violet|c#8a4fd1
чёрн,черн,black|c#2b2b33
бел,белый,белая,белое,white|c#f7f4ee
сер,серый,серая,gray,grey|c#8d9296
коричнев,brown|c#8a5a34
золот,golden,gold|c#ffc52e +3armor m
серебр,серебрян,silver|c#cfd8de +3armor m
радужн,разноцветн,rainbow|c#ff5b7f d#62e0ff elight
прозрачн,невидим,invisible|c#dff2ff +3speed
гигантск,огромн,больш,громадн,мега,супер,гига,giant,huge,big,mega,giga|z1.4 +3hp -1speed
маленьк,мини,крошечн,крохотн,мелк,карликов,tiny,small,little,mini,micro|z.72 +3speed
толст,жирн,пухл,fat,chubby|+3hp -1speed w1.28
злой,злая,злое,злые,злоб,бешен,сумасшедш,безумн,angry,mad,crazy,evil|+2power
добр,мил,милый,милая,ласков,kind,cute,nice|+2hp @обнимашки/hug attack:heal
быстр,шустр,турбо,скоростн,fast,quick,turbo|+3speed
сильн,мощн,могуч,накачан,strong,powerful,buff|+3power
медлен,ленив,сонн,slow,lazy,sleepy|+3hp -2speed @храп/snore:beam
брон,бронирован,armored,armoured,armor|+3armor khelmet kshield m
голодн,hungry|+2power @сожрать/devour:melee
древн,стар,ancient,old|+2armor kbeard
умн,гениальн,smart,genius|+2power kglasses
крут,кул,стильн,cool,epic|+1power +1speed kshades
богат,rich|kmoney kcrown
кибер,механическ,cyber,mechanical|m +2armor kantenna kcore eelectric
косм,космическ,space,cosmic,galactic|elight kjetpack @звёздный дождь/star rain:swarm:light
адск,hell,infernal|c#a8281e efire khorns
волшебн,магическ,magic,magical|elight kstaff @заклинание/spell:shot:light
колюч,шипаст,spiky|kquills +1armor
летающ,летуч,крылат,flying,winged|f +1speed
реактивн,rocket-powered,jet|f kjetpack efire
лысый,лыс,bald|
бессмертн,immortal,invincible|+3hp @воскреснуть/revive:heal
двойн,double|@двойник/twin:swarm
взрывн,explosive|efire kfuse @взрыв/explosion:slam:fire
вонюч,stinky,smelly|epoison @вонь/stink:beam:poison
пьян,танцующ,dancing|+2speed @танец/dance move:slam
стреля,пуля,shoot|@залп/volley:shot
плю,spit|@плевок/spit:shot:water
кида,броса,швыря,throw|@бросок/throw:shot
взрыва,explod|@взрыв/explosion:slam:fire
пою,поёт,поет,sing|@песня/song:beam
танцу,танцев,dance,breakdance|+1speed @танец/dance move:slam
куса,bite|+1power @укус/bite:melee
лета,летит,fly|f
боев,военн,battle,war,combat|+1power +1armor khelmet
королевск,royal|kcrown kcape
`.trim().split('\n').map(l => { const [k, o] = l.split('|'), t = { stems: k.split(','), kit: [], add: {}, attacks: [] }; const at = o.indexOf('@'); if (at >= 0) t.attacks = parseAttacks(o.slice(at + 1)); for (const x of (at >= 0 ? o.slice(0, at) : o).split(' ').filter(Boolean)) { if (x[0] === 'c') t.color = x.slice(1); else if (x[0] === 'd') t.color2 = x.slice(1); else if (/^w\d/.test(x)) t.wide = +x.slice(1); else if (x[0] === 'z') t.scale = +x.slice(1); else if (x[0] === 'k') t.kit.push(x.slice(1)); else if (x[0] === 'e') t.element = x.slice(1); else if (x === 'f') t.fly = true; else if (x === 'm') t.metal = true; else { const m = x.match(/^([+-]\d+)(\w+)$/); t.add[m[2]] = +m[1] } } return t })
// вещи после «с», «в», «со»: что надеть или взять, чем ударить
export const ITEMS = `
меч,мечом,саблей,катан,sword,blade|sword|рубящий удар/slash:melee:metal
топор,axe|axe|топор/axe:melee:metal
молот,молотк,hammer|hammer|молот/hammer:slam:metal
щит,shield|shield|щит/shield up:shield
пистолет,пушк,автомат,ружь,пулемёт,пулемет,gun,rifle|gun|выстрел/shot:shot:metal
бластер,blaster|blaster|бластер/blaster:shot:electric
лазер,laser|blaster|лазер/laser:beam:electric
световым,lightsaber,saber|lightsaber|световой меч/lightsaber:melee:light
посох,палочк,жезл,staff,wand|staff|заклинание/spell:shot:light
вил,трезуб,trident,fork|trident|трезубец/trident:melee
лук,луком,стрел,bow,arrow|bow|стрела/arrow:shot
гитар,guitar|guitar|рифф/riff:beam:electric
сковород,pan|pan|сковородка/frying pan:melee:metal
кирк,pickaxe|pickaxe|кирка/pickaxe:melee
метл,швабр,broom|broom|метла/broom:melee
телефон,phone|phone|вспышка/flash:beam:light
деньг,money,cash|money|пачка денег/cash stack:shot
шарик,balloon|balloon|шарики/balloons:swarm
книг,book|book|тяжёлая книга/heavy book:shot
корон,crown|crown
шляп,hat|tophat
цилиндр|tophat
шлем,каск,helmet|helmet
кепк,cap|cap
колпак|partyhat
очк,glasses,sunglasses|shades
бород,beard|beard
ус,усы,усам,mustache|mustache
плащ,накидк,cape|cape
рюкзак,backpack|backpack
джетпак,ранец,jetpack|jetpack
ракет,rocket,missile|rockets|ракета/missile:shot:fire
пушкой,cannon|cannon|пушка/cannon:shot:fire
крыл,wings|WINGS
рог,horns|horns
хобот,trunk|trunk
шип,колюч,spikes|quills
перчатк,gloves|boxgloves|хук/hook:melee
антенн,antenna|antenna
нимб,halo|halo
галстук,tie|tie
цветоч,цветк,flower|flower|пыльца/pollen:swarm:nature
зонт,umbrella|shield
бомб,bomb,grenade|fuse|бомба/bomb:slam:fire
огн,fire|candle|огонь/fire:beam:fire
молни,lightning|core|молния/lightning:beam:electric
`.trim().split('\n').map(l => { const [k, kit, at] = l.split('|'); return { stems: k.split(','), kit, attacks: at ? parseAttacks(at) : [] } })
