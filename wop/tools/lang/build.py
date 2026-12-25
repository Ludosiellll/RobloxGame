#!/usr/bin/env python3
"""Собирает src/shared/data/LangEn, LangRu, LangKind: обычные слова, что из них можно слепить и перевод.

python3 -I tools/lang/build.py ПАПКА — в папке: wn/dict (WordNet 3.1), hen и hru (словари Hunspell en и ru),
wd_ids.csv и wd_labels.csv (Wikidata: предметы с номером WordNet и их русские и английские имена), coll.txt (tools/lang/clash.luau),
py (пакет wordfreq: только чтобы отсеять редкие слова),
od_nouns.csv (словарь OpenRussian: только сверка, какое из значений Wikidata верное). Откуда всё это и лицензии — docs/LICENSES.md.
"""
import collections, csv, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = sys.argv[1]
OUT = os.path.join(HERE, '..', '..', 'src', 'shared', 'data')
sys.path.insert(0, os.path.join(SRC, 'py'))
from wordfreq import zipf_frequency

freq = lambda w, l: zipf_frequency(w, l)
LEX = ['adj.all', 'adj.pert', 'adv.all', 'Tops', 'act', 'animal', 'artifact', 'attribute', 'body', 'cognition', 'communication', 'event', 'feeling', 'food', 'group', 'location', 'motive', 'object', 'person', 'phenomenon', 'plant', 'possession', 'process', 'quantity', 'relation', 'shape', 'state', 'substance', 'time']
SOLID = {'animal', 'artifact', 'body', 'food', 'object', 'person', 'plant', 'substance', 'phenomenon', 'shape'}

# слова, которые проверит clash.luau
with open(f'{SRC}/cand.txt', 'w') as f:
    for lang, letters, least in (('ru', '[а-яё]{3,}', 2.0), ('en', '[a-z]{3,}', 1.8)):
        ws = {l.strip().split('/')[0] for l in open(f'{SRC}/h{lang}/index.dic', encoding='utf-8', errors='replace')}
        f.write('\n'.join(sorted({w.replace('ё', 'е') for w in ws if re.fullmatch(letters, w) and freq(w, lang) >= least})) + '\n')

# --- WordNet
syn = {}
for l in open(f'{SRC}/wn/dict/data.noun'):
    if l[0] == ' ':
        continue
    head, gloss = l.split(' | ', 1)
    p = head.split()
    n = int(p[3], 16)
    k = 4 + 2 * n
    syn[p[0]] = dict(lex=LEX[int(p[1])], w=[p[4 + 2 * i] for i in range(n)], g=gloss, up=[p[k + 2 + 4 * i] for i in range(int(p[k])) if p[k + 1 + 4 * i] in ('@', '@i')])
index = {}
for l in open(f'{SRC}/wn/dict/index.noun'):
    if l[0] != ' ':
        p = l.split()
        index[p[0]] = p[-int(p[2]):]
used = collections.Counter()  # как часто слово — глагол и как часто — имя
for l in open(f'{SRC}/wn/dict/index.sense'):
    key, _, _, cnt = l.split()
    w, rest = key.split('%')
    used[w, rest[0]] += int(cnt)


def ups(o, seen):
    if o not in seen:
        seen.add(o)
        for u in syn[o]['up']:
            ups(u, seen)
    return seen


# Чего не лепим: наркотики, постельное, брань и клички народов
BAD_UP = {o for w in ('drug_of_abuse', 'controlled_substance', 'narcotic', 'reproductive_organ', 'genitalia', 'sexual_activity', 'prostitute', 'hallucinogen', 'opiate', 'cannabis', 'sex_offender', 'tobacco') for o in index.get(w, [])[:1]}
BAD_GLOSS = re.compile(r'offensive|obscene|slur|vulgar|sexual|genital|disparaging|prostitut|erotic|narcotic|pornograph|anus|nazi', re.I)
BAD = set('''ass arse asses butt butts buttock buttocks bum bra bras brassiere panty panties thong lingerie boob boobs breast breasts tit tits nipple nipples penis vagina anus rectum scrotum testicle condom dildo vibrator whore slut hooker stripper harem sex rape porn cock dick pussy
bitch bastard faggot dyke nigger negro spic kike coon wop paki gypsy cripple retard moron cretin weed joint marijuana hashish cocaine heroin opium meth crack crank morphine lsd ecstasy ketamine cannabis hemp pot cigarette cigar tobacco vape bong syringe swastika nazi terrorist jihad slave slavery corpse cadaver abortion fetus foetus
suicide noose lynch semen sperm urine feces faeces turd shit crap piss fuck wanker bugger sod prick knob john mike tom adam jack jerry harry barbie trump biden putin drake bob ken mario bond potter ash rick ford tesla obama elon musk jesus christ allah god lord prophet muhammad jew arab muslim christian gay lesbian homo queer tranny negroid mongoloid oriental squaw redskin
наркотик наркотика гашиш марихуана героин кокаин конопля опиум морфин сигарета сигара табак кальян член пенис вагина анус попа жопа попка грудь сиська бюстгальтер лифчик стринги проститутка шлюха секс порно изнасилование труп самоубийство свастика нацист террорист раб рабыня сперма моча кал дерьмо негр негритянка жид цыган хохол чурка фашист урод дебил кретин ублюдок гад писюн хер хрен порнография ислам коран библия иисус аллах христос церковь икона крест распятие еврей араб мусульманин'''.split())


def clean(w):
    if w in BAD or w.replace('_', ' ').split(' ')[-1] in BAD:
        return False
    for o in index.get(w, [])[:3]:
        if ups(o, set()) & BAD_UP or BAD_GLOSS.search(syn[o]['g']):
            return False
    return True


def solid(w):
    return any(syn[o]['lex'] in SOLID for o in index[w][:2])


def common(w):  # есть смысл со строчной буквы: «kitchen», а не «Kansas»
    return any(x == w for o in index[w] for x in syn[o]['w'])


# --- свои списки
own = collections.defaultdict(list)
for file in ('own.txt', 'more.txt'):
    part = ''
    for l in open(f'{HERE}/{file}'):
        if l[0] == '@':
            part = l[1:].strip()
        elif l[0] != '#':
            own[part] += l.split()
pairs = lambda k: [p.split('=') for p in own[k]]
yo = lambda s: s.lower().replace('ё', 'е')

# --- английский
GERUND = {'wedding', 'feeling', 'meaning', 'evening', 'morning', 'homecoming'}
adj = {w for w in own['adjen'] if w.isalpha() and w.isascii()}
thing, idea = set(own['en']), set()
thing = {w for w in thing if w.isascii() and w.isalpha()}
for w in index:
    if not re.fullmatch('[a-z]{3,}', w) or not common(w) or not clean(w) or w in BAD:
        continue
    z = freq(w, 'en')
    if used[w, '2'] > used[w, '1'] * 1.5 and used[w, '2'] > 4 and w not in thing:
        continue
    if w.endswith('ing') and not solid(w) and w not in GERUND and max(used[w[:-3], '2'], used[w[:-3] + 'e', '2'], used[w[:-4], '2']) > 5:
        continue
    if solid(w) and z >= 2.1:
        thing.add(w)
    elif z >= 3.0:
        idea.add(w)
for k in ('noun', 'pair', 'abstract'):
    for _, e in pairs(k):
        w = e.split('_')[-1]
        if w.isalpha() and w not in thing:
            (idea if k == 'abstract' else thing).add(w)
idea -= thing
drop = {yo(w) for w in own['drop']}
clash = collections.defaultdict(set)
for l in open(f'{SRC}/coll.txt'):
    how, w, _ = l.rstrip('\n').split('\t')
    clash[how].add(w)
other = set()
for l in open(f'{SRC}/hen/index.dic', encoding='utf-8', errors='replace'):
    w = l.strip().split('/')[0]
    if re.fullmatch('[a-z]{3,}', w) and w not in thing | idea and w not in BAD and (freq(w, 'en') >= 3.3 or any(w in clash[h] for h in clash)):
        if all(clean(w) for _ in (0,)):
            other.add(w)

# --- русский: Wikidata, потом свои
OK_RU = re.compile('[а-я]{2,}')
syns = collections.defaultdict(list)
for i, s in csv.reader(open(f'{SRC}/wd_ids.csv')):
    syns[i.rsplit('/', 1)[1]].append(s)
names = collections.defaultdict(lambda: dict(ru=[], alt=[], en=None))
for r in csv.reader(open(f'{SRC}/wd_labels.csv')):
    if len(r) < 4:
        continue
    d = names[r[0].rsplit('/', 1)[1]]
    if r[3] == 'en':
        d['en'] = r[2].lower()
    else:
        d['alt' if 'altLabel' in r[1] else 'ru'].append(r[2])
ru, ru2 = {}, {}
for i, d in names.items():
    for s in syns[i]:
        o = s[:-2]
        if not s.endswith('-n') or o not in syn or syn[o]['w'][0][0].isupper():
            continue
        ws = [w for w in syn[o]['w'] if clean(w.lower())]
        if not ws:
            continue
        e = max(ws, key=lambda w: freq(w.replace('_', ' '), 'en'))
        if d['en'] and d['en'].replace(' ', '_') in ws:
            e = d['en']
        e = re.sub("[^a-z ]", ' ', e.replace('_', ' ').lower()).strip()
        body = syn[o]['lex'] in SOLID
        for k, group in enumerate((d['ru'], d['alt'])):
            for name in group:
                w = yo(name)
                z = freq(w, 'ru')
                two = re.fullmatch('[а-я]{4,} [а-я]{3,}', w)
                if two and (not body or z < 2.95 or k == 1 and z < 3.4) or not two and (not OK_RU.fullmatch(w) or z < (2.35 if body else 3.1)):
                    continue
                if w.split(' ')[-1] in BAD or w in BAD:
                    continue
                into = ru2 if two else ru
                score = (k, 0 if body else 1, -freq(e, 'en'))
                into.setdefault(w, []).append((score, e))
# у слова несколько значений: берём то, что называет и второй словарь (только сверка, его переводов в файлах нет)
check = collections.defaultdict(set)
for r in csv.DictReader(open(f'{SRC}/od_nouns.csv'), delimiter='\t'):
    check[yo(r['bare'])] |= set(re.findall('[a-z]+', r['translations_en'].lower()))


def best(w, found):
    ok = lambda e: any(x in check[w] or x + 's' in check[w] for x in e.split())
    return min(found, key=lambda f: (not ok(f[1]), f[0]))[1]


ru = {w: best(w, f) for w, f in ru.items()}
ru2 = {w: best(w, f) for w, f in ru2.items()}
if len(sys.argv) > 2:  # список на проверку глазами
    with open(sys.argv[2], 'w') as f:
        for w in sorted(ru, key=lambda w: -freq(w, 'ru')):
            if not any(x in check[w] or x + 's' in check[w] for x in ru[w].split()) and w not in {yo(a) for k in own for a, _ in (p.split('=') for p in own[k] if '=' in p)}:
                f.write(f'{w}={ru[w]}{"" if check[w] else "?"}\n')
many = {}  # «якоря», «якори»: множественное число само найдётся по основе
for k in ('abstract', 'noun'):
    for w, e in pairs(k):
        ru[yo(w)] = e.replace('_', ' ')

ENDS = 'иями ями ами ией иям ием иях ого его ому ему ыми ими ая яя ое ее ые ие ый ий ой ей ем ом ам ям ах ях ов ев ью ую юю ым им ых их ия ья а я ы и о е у ю ь й'.split()


def key(w):  # то же правило, что в core/Lang.luau
    return w[:-1] if len(w) > 2 and w[-1] in 'аяоеыиьйую' else w


known = {}
mine = {yo(p.split('=')[0]) for k in ('noun', 'abstract') for p in own[k]}
for w in sorted(ru, key=lambda w: (w not in mine, -freq(w, 'ru'))):
    if w not in mine and (w in drop or len(w) < 3 or not ru[w] or not check[w] and (len(w) < 4 or w.endswith(('ый', 'ий', 'ой', 'ая', 'ть')))):
        continue
    k = key(w)
    if k in known and ru[known[k]] == ru[w]:
        continue
    known.setdefault(k, w)
    many[w] = ru[w]
def key2(w):
    a, b = w.split(' ')
    a = re.sub('(ый|ий|ой|ая|яя|ое|ее|ые|ие)$', '', a)
    return a + '_' + key(b)
two = {}
for w, e in ru2.items():
    a, b = w.split(' ')
    if a.endswith(('ый', 'ий', 'ой', 'ая', 'яя', 'ое', 'ее', 'ые', 'ие')):
        two[key2(w)] = e
for w, e in pairs('pair'):
    two[w] = e.replace('_', ' ')
adjru = {yo(w): e.replace('_', ' ') for w, e in pairs('adj')}
# обычные слова, похожие на наши только буквами: «кошелка» — не «кош» и «елка»
odd = {w for h in ('mend', 'typo') for w in clash[h] if OK_RU.fullmatch(w)}
odd |= {w for w in clash['pre'] if OK_RU.fullmatch(w) and w.endswith(('ство', 'ние', 'дие', 'лепие', 'ация', 'ость', 'анец'))}
odd = {w for w in odd if w not in many and w not in BAD}


# --- запись
def rows(words):
    by = collections.defaultdict(list)
    for w in sorted(words):
        by[w[0]].append(w)
    return by


def table(name, items):
    out = [f'\t{name} = {{']
    for c, ws in sorted(rows(items).items()):
        out.append(f'\t\t["{c}"] = "{" ".join(ws)}",')
    return out + ['\t},']


def write(file, note, tables):
    text = ['--!strict', f'-- {note}', '-- Собрано tools/lang/build.py, руками не править. Источники и лицензии — docs/LICENSES.md.', 'return {']
    for name, items in tables:
        text += table(name, items)
    open(os.path.join(OUT, file), 'w').write('\n'.join(text + ['}', '']))
    print(file, os.path.getsize(os.path.join(OUT, file)) // 1024, 'КБ', {n: len(i) for n, i in tables})


# --- к какому роду относится предмет: по нему решают, как боец ходит и что делать с вещью
KIND = {
    'person': 'person spiritual_being mythical_being imaginary_being doll automaton snowman scarecrow puppet robot',
    'winged': 'bird bat pterosaur mythical_monster:dragon',
    'fish': 'fish whale dolphin seal cetacean mollusk crustacean snake worm jellyfish sea_cow aquatic_mammal echinoderm larva',
    'bug': 'arthropod insect arachnid spider',
    'beast': 'animal mythical_monster',
    'car': 'motor_vehicle wheeled_vehicle:cart locomotive tractor truck',
    'ride': 'vehicle board:skateboard scooter bicycle skateboard surfboard sled roller_skate ski craft',
    'wear': 'clothing footwear headdress jewelry adornment armor mask garment eyeglasses spectacles uniform hosiery',
    'body': 'body_part external_body_part hair feather body_covering animal_skin',
    'food': 'food foodstuff beverage edible_fruit fruit vegetable',
    'arm': 'weapon weaponry tool edge_tool arm:gun ammunition explosive_device',
    'play': 'musical_instrument',
    'tech': 'machine electronic_equipment computer electronic_device home_appliance',
    'place': 'location region building structure:bridge geological_formation body_of_water room',
    'plant': 'plant plant_organ',
}
roots = []
for kind, ws in KIND.items():
    for w in ws.split():
        w = w.split(':')[-1]
        for o in index.get(w, [])[:1 if w not in ('robot', 'board') else 1]:
            roots.append((kind, o))
order = list(KIND)


def family(w):
    found = [o for o in index.get(w, []) if syn[o]['lex'] in SOLID | {'location', 'group'}][:1]
    for o in found:
        line, up = [o], syn[o]['up']
        above = ups(o, set())
        for kind in order:
            if any(k == kind and r in above for k, r in roots):
                return kind
    return None


mine_kind = {}
for l in open(f'{HERE}/kinds.txt'):
    if l[0] != '#':
        k, ws = l.split(':', 1)
        for w in ws.split():
            mine_kind[w] = k.strip()
kinds = collections.defaultdict(set)
for w in thing | set(mine_kind):
    k = mine_kind.get(w) or family(w)
    if k and k != '-':
        kinds[k].add(w)
# обычные свойства, которых нет в списке видимых: «important», «hollow»
more = set()
for l in open(f'{SRC}/wn/dict/index.adj'):
    w = l.split(' ', 1)[0]
    if l[0] != ' ' and re.fullmatch('[a-z]{3,}', w) and w not in thing | adj and w not in BAD and freq(w, 'en') >= 2.9 and clean(w) and not re.search(r'sex|nud|nake|drug|racis|erotic', w):
        more.add(w)
more -= set("dread epidemic pandemic melancholy romance narrative quality surplus instinct game fleet content statute testimonial documentary color prize gross pedigree ritual proof tutorial hybrid".split())  # чаще понятие, чем свойство
other -= more

us = lambda e: e.replace(' ', '_')
write('LangEn.luau', 'Обычные английские слова: thing — можно слепить, idea — отвлечённое, other — остальные, look — видимые свойства, trait — прочие прилагательные.', [('thing', thing), ('idea', idea), ('other', other), ('look', adj), ('trait', more)])
write('LangKind.luau', 'Род предмета по-английски: по нему Passport решает, из каких частей боец и как показать вещь. Собран по WordNet, поправки — tools/lang/kinds.txt.', [(k, kinds[k]) for k in order])
write('LangRu.luau', 'Обычные русские слова с переводом. noun — слово=перевод, pair — основы двух слов, look — основы видимых свойств, other — слова без перевода, похожие на наши только буквами.', [('noun', {f'{w}={us(e)}' for w, e in many.items()}), ('pair', {f'{w}={us(e)}' for w, e in two.items()}), ('look', {f'{w}={us(e)}' for w, e in adjru.items()}), ('other', odd)])
rough = [w for l in open(f'{HERE}/approx.txt') if l[0] != '#' for w in l.split()]
write('LangRough.luau', 'Записи словаря, которые ведут на похожее тело, а не на своё: саксофон — барабан. Список — tools/lang/approx.txt.', [('rough', rough)])
