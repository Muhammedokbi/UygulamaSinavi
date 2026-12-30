"""Uygulamadaki her hareket kalıbı için 3D karakterin hareketini seçer.

Karakter, iskelet ve hareketlerin çoğu soups-sudo/hareket-rehberi deposundandır
(src/ ve data/). Orada olmayan kalıplar aşağıda aynı biçimde yazılıdır.
Çalıştırınca assets/hareket/ altındaki sayfa ve bilgi dosyası yenilenir;
resimler için ardından `node resim.js` çalışır.
"""
import copy, json, pathlib

K = pathlib.Path(__file__).parent
oku = lambda n: json.loads((K / 'data' / n).read_text('utf8'))
ESKI = {e['id']: e for n in ('exercises.json', 'mobility.json') for e in oku(n)['exercises']}
HATA = oku('mistakes.json')
KAS = {m['id']: m['name'] for m in oku('muscles.json')['muscles']}

AYAKTA = dict(pelvis=[0, .915, 0], foot=[.12, 0, .11], footYaw=6, knee=[.1, 0, 1])
SEHPADA = dict(pelvis=[0, .555, .1], pitch=-90, head=-88, foot=[.2, 0, .56], footYaw=10, knee=[.25, 1, .4])
OTURAN = dict(pelvis=[0, .525, 0], foot=[.15, 0, .44], footYaw=8, knee=[.12, .6, 1])
SIRTBAR = {k: v for k, v in ESKI['barbell-squat']['motion']['base'].items()
           if k in ('handSpace', 'hand', 'elbow', 'fingers', 'palm', 'curl')}
SARK = dict(armMode='fk', aim=[.16, -1, 0], flex=12, palm=[-1, 0, 0], curl=25)
GRI, SARI, KOYU = 0, 1, 2
YENI = {}


def yaz(ad, kaslar, sure, yaw, props, base, a=None, b=None, keys=None, **ek):
    if keys is None:
        a, b = a or {}, b or {}
        keys = [dict(t=0, effort=.35, **a), dict(t=.42, effort=1, **b), dict(t=.5, effort=1, **b), dict(t=.93, effort=.35, **a)]
    YENI[ad] = dict(muscles=kaslar, motion=dict(duration=sure, camera=dict(yaw=yaw), props=props, base=base, keys=keys, **ek))


yaz('chestpress', dict(chest=1, shoulders=.6, triceps=.6), 3, 40, ['cable'],
    dict(AYAKTA, foot=[.12, 0, .3], footR=[.12, 0, -.18], elbow=[1, -.1, -.4], fingers=[0, 0, 1], palm=[0, -1, 0], curl=88),
    dict(hand=[.27, 1.3, .16]), dict(hand=[.15, 1.33, .52]), anchor=[.7, 1.3, -1.1])
yaz('cablefly', dict(chest=1, shoulders=.5), 3.4, 30, ['cable'],
    dict(AYAKTA, armMode='fk', palm=[-.3, 0, 1], curl=88, flex=18),
    dict(aim=[1, .02, .1], bend=[0, 0, 1]), dict(aim=[.02, -.1, 1], bend=[-1, 0, 0], palm=[-1, 0, 0]), anchor=[1.2, 1.7, -.5])
yaz('pulldown', dict(lats=1, biceps=.6, rear_shoulders=.4, traps=.4), 3.2, 145, ['bench', 'bar', 'cable'],
    dict(OTURAN, elbow=[.7, -1, 0], palm=[0, 0, 1], fingers=[0, 1, 0], curl=88),
    dict(hand=[.32, 1.5, .1]), dict(hand=[.32, 1.12, .17], pitch=-10), anchor=[0, 2.25, .15])
yaz('seatedrow', dict(lats=1, traps=.7, biceps=.6, rear_shoulders=.5), 3.2, 60, ['mat', 'cable'],
    dict(pelvis=[0, .125, -.4], legMode='fk', legAim=[.1, .12, 1], legFlex=18, knee=[0, 1, 0], ankle=8, elbow=[.3, -.4, -1],
         fingers=[0, 0, 1], palm=[-1, 0, 0], curl=88),
    dict(pitch=14, head=8, hand=[.08, .5, .2]), dict(pitch=-6, hand=[.13, .4, -.2]), anchor=[0, .35, .95])
yaz('pushdown', dict(triceps=1, forearms=.3), 2.8, 50, ['bar', 'cable'],
    dict(AYAKTA, pitch=4, armMode='fk', aim=[.1, -1, .06], bend=[0, 0, 1], curl=88),
    dict(flex=105, palm=[0, -.5, 1]), dict(flex=12, palm=[0, 0, -1]), anchor=[0, 2.2, .4])
yaz('neck', dict(traps=.7), 4, 60, [], dict(AYAKTA, **SARK), dict(head=-24), dict(head=34))
yaz('wrist', dict(forearms=1), 2.4, 52, ['bench', 'barbell'],
    dict(OTURAN, pitch=26, head=20, hand=[.17, .66, .46], elbow=[.3, -1, -.6], fingers=[0, -.7, 1], palm=[0, 1, 0], curl=80),
    dict(fingers=[0, -.7, 1]), dict(fingers=[0, 1, .8]))
CEKIS = dict(foot=[.12, 0, .11], footYaw=8, knee=[.12, 0, 1])
D0 = dict(pelvis=[0, .57, -.3], pitch=58, spine=4, head=38, hand=[.27, .314, .13], elbow=[.4, 0, -1], fingers=[0, -1, 0], palm=[0, 0, -1])
D1 = dict(pelvis=[0, .8, -.17], pitch=34, spine=2, head=18, hand=[.27, .7, .13], elbow=[.4, 0, -1], fingers=[0, -1, 0], palm=[0, 0, -1])
D2 = dict(pelvis=[0, .945, 0], footPitch=22, hand=[.27, 1.15, .16], elbow=[1, .6, -.1], fingers=[0, -1, .1], palm=[0, 0, -1])
OMUZDA = dict(pelvis=[0, .9, -.01], hand=[.25, 1.39, .13], elbow=[.3, -.5, 1], fingers=[0, 1, -.2], palm=[0, 0, 1])
YUKARI = dict(pelvis=[0, .915, 0], hand=[.3, 1.93, -.02], elbow=[.6, -.3, .3], fingers=[0, 1, 0], palm=[0, 0, 1])
PATLAYICI = dict(glutes=.9, quads=.8, hamstrings=.7, traps=.8, shoulders=.6, lower_back=.6)


def zincir(*adim):
    return [dict(t=t, effort=e, **p) for t, e, p in adim]


yaz('snatch', PATLAYICI, 4.6, 48, ['barbell'], dict(CEKIS, curl=88), keys=zincir(
    (0, .6, D0), (.18, .9, D1), (.3, 1, D2), (.44, 1, YUKARI), (.6, .8, YUKARI), (.74, .6, D2), (.84, .6, D1), (.96, .6, D0)))
yaz('clean', PATLAYICI, 4.4, 48, ['barbell'], dict(CEKIS, curl=88), keys=zincir(
    (0, .6, D0), (.18, .9, D1), (.3, 1, D2), (.44, 1, OMUZDA), (.6, .7, OMUZDA), (.74, .6, D2), (.84, .6, D1), (.96, .6, D0)))
ALT = dict(OMUZDA, pelvis=[0, .5, -.2], pitch=24, head=4, hand=[.25, .95, .2])
yaz('thruster', dict(quads=1, glutes=.8, shoulders=.9, triceps=.6, abs=.4), 3.8, 42, ['barbell'],
    dict(foot=[.17, 0, .11], footYaw=14, knee=[.3, 0, 1], curl=88), keys=zincir(
        (0, .5, OMUZDA), (.3, 1, ALT), (.36, 1, ALT), (.55, .8, OMUZDA), (.7, 1, YUKARI), (.78, 1, YUKARI), (.95, .5, OMUZDA)))
yaz('skull', dict(triceps=1), 3, 55, ['bench', 'barbell'],
    dict(SEHPADA, armMode='fk', aim=[.08, 1, -.12], bend=[0, 0, -1], curl=88),
    dict(flex=8, palm=[0, 0, 1]), dict(flex=108, palm=[0, 1, 0]))
yaz('pullover', dict(lats=1, chest=.7, triceps=.3), 3.6, 60, ['bench', 'dumbbell-one'],
    dict(SEHPADA, elbow=[1, 0, -.4], palm=[-1, 0, 0], curl=30),
    dict(hand=[.07, 1.05, -.36], fingers=[0, 1, 0]), dict(hand=[.07, .74, -.86], fingers=[0, .4, -1]))
yaz('pullover-b', YENI['pullover']['muscles'], 3.6, 60, ['bench', 'barbell'],
    dict(SEHPADA, elbow=[.6, 0, -1], curl=88),
    dict(hand=[.2, 1.05, -.36], fingers=[0, 1, 0], palm=[0, 0, 1]), dict(hand=[.2, .72, -.84], fingers=[0, .3, -1], palm=[0, 1, 0]))
# Yana eğilirken bar omuzlarla birlikte eğilir (motion.tilt).
yaz('uprightrow', dict(shoulders=1, traps=.9, biceps=.4), 3, 30, ['barbell'],
    dict(AYAKTA, elbow=[1, .5, -.1], palm=[0, 0, -1], fingers=[0, -1, 0], curl=88),
    dict(hand=[.2, .9, .13]), dict(hand=[.2, 1.3, .14]))
yaz('slam', dict(abs=1, lats=.8, shoulders=.6, glutes=.5), 2.6, 52, ['ball'],
    dict(AYAKTA, foot=[.17, 0, .11], palm=[-1, 0, 0], curl=20), keys=zincir(
        (0, .5, dict(hand=[.13, 1.05, .32], fingers=[0, 0, 1], elbow=[1, -.5, -.4])),
        (.35, .9, dict(hand=[.13, 1.93, .06], fingers=[0, 1, 0], elbow=[1, 0, .5], spine=-6)),
        (.55, 1, dict(pelvis=[0, .66, -.28], pitch=58, spine=16, head=40, hand=[.13, .32, .42], fingers=[0, -1, .3], elbow=[1, 0, -.4])),
        (.65, 1, dict(pelvis=[0, .62, -.28], pitch=60, spine=16, head=40, hand=[.13, .24, .42], fingers=[0, -1, .3], elbow=[1, 0, -.4])),
        (.92, .5, dict(hand=[.13, 1.05, .32], fingers=[0, 0, 1], elbow=[1, -.5, -.4]))))
yaz('chop', dict(obliques=1, abs=.7, shoulders=.4), 3.2, 20, ['cable'],
    dict(AYAKTA, foot=[.2, 0, .11], palm=[-1, 0, 0], curl=88, elbow=[.6, -.6, 0]),
    dict(twist=34, hand=[.38, 1.55, .3], handR=[-.3, 1.55, .34], fingers=[.4, .4, 1], fingersR=[-.4, .4, 1]),
    dict(twist=-34, pelvis=[0, .84, -.05], pitch=14, hand=[-.28, .85, .36], handR=[.34, .85, .3], fingers=[-.4, -.6, 1], fingersR=[.4, -.6, 1]),
    anchor=[1.2, 2.1, .1], anchorR=[1.2, 2.1, .1], swap=2)
yaz('overstretch', dict(lats=.7, shoulders=.5, obliques=.3), 5, 24, [],
    dict(AYAKTA, elbow=[1, 0, .3], fingers=[0, 1, 0], palm=[-1, 0, 0], curl=6),
    dict(hand=[.12, 1.84, .02]), dict(hand=[.09, 1.965, 0], spine=-5))
yaz('goodmorning', dict(hamstrings=1, lower_back=.9, glutes=.8), 3.6, 60, ['barbell'],
    dict(AYAKTA, **SIRTBAR), {}, dict(pelvis=[0, .88, -.2], pitch=70, spine=2, head=44))
yaz('toetouch', dict(hamstrings=.9, lower_back=.4, calves=.4), 5, 66, [],
    dict(foot=[.1, 0, .11], knee=[.05, 0, 1], elbow=[1, 0, 0], palm=[-.4, 0, -1], fingers=[0, -1, .1], curl=6),
    dict(pelvis=[0, .9, -.1], pitch=58, spine=26, head=70, hand=[.13, .56, .3]),
    dict(pelvis=[0, .9, -.13], pitch=80, spine=36, head=100, hand=[.12, .3, .26]))
yaz('abduct', dict(glutes=1, adductors=.7), 2.8, 14, [],
    dict(AYAKTA, footR=[.07, 0, .06], foot=[.1, 0, .06], legMode='fk', legAimR=[.01, -1, 0], legFlex=3, armMode='fk', aim=[.5, -1, -.1], bend=[-1, 0, .3], flex=70, palm=[-1, 0, 0], curl=40),
    dict(legAim=[.03, -1, 0]), dict(legAim=[.62, -1, 0], lean=-4), swap=3)
yaz('legext', dict(quads=1), 2.8, 60, ['bench'],
    dict(pelvis=[0, .525, 0], pitch=-6, legMode='fk', legAim=[.12, 0, 1], knee=[0, 1, 0], ankle=0, hand=[.2, .47, -.12], elbow=[.6, 0, -1], fingers=[0, -1, .3], palm=[-1, 0, 0], curl=60),
    dict(legFlex=88), dict(legFlex=6))
yaz('legcurl', dict(hamstrings=1, calves=.4), 2.8, 66, ['bench'],
    dict(pelvis=[0, .55, -.52], pitch=90, head=70, legMode='fk', legAim=[.1, -.02, -1], knee=[0, -1, 0], ankle=30, hand=[.19, .37, .12], elbow=[1, -.2, -.2], fingers=[0, -1, 0], palm=[-1, 0, 0], curl=70),
    dict(legFlex=6), dict(legFlex=105))
CAPRAZ = dict(handSpace='chest', hand=[.045, -.11, .25], elbow=[1, -.8, 0], fingers=[-.5, .6, .5], palm=[0, 0, -1], curl=14)
yaz('backext', dict(lower_back=1, glutes=.8, hamstrings=.7), 3.4, 66, ['boxes'],
    dict(CAPRAZ, pelvis=[0, .86, 0], legMode='fk', legAim=[.08, -.72, -1], legFlex=3, knee=[0, -1, .7], ankle=10),
    dict(pitch=132, spine=12, head=110), dict(pitch=56, spine=0, head=48),
    boxes=[[[0, .66, .06], [.2, .06, .1], KOYU], [[0, .3, .06], [.03, .3, .03], GRI], [[0, .02, -.2], [.25, .02, .5], GRI]])
yaz('legpress', dict(quads=1, glutes=.8, hamstrings=.4), 3.2, 62, ['boxes', 'plate'],
    dict(pelvis=[0, .34, -.4], pitch=-48, head=-20, legMode='fk', knee=[.15, 1, -.7], ankle=0, hand=[.27, .34, -.3], elbow=[.6, 0, -1], fingers=[0, -1, .4], palm=[-1, 0, 0], curl=70),
    dict(legAim=[.1, .62, 1], legFlex=10), dict(legAim=[.22, 1, .32], legFlex=92),
    boxes=[[[0, .14, -.42], [.24, .1, .24], KOYU], [[0, .33, -.86], [.2, .33, .07], KOYU]])
yaz('swim', dict(lats=1, shoulders=.8, chest=.5, glutes=.5), 2.4, 62, ['bench'],
    dict(pelvis=[0, .56, -.5], pitch=90, head=66, legMode='fk', knee=[0, -1, 0], legFlex=8, ankle=70, armMode='fk', bend=[0, -1, .4], palm=[0, -1, 0], curl=4), keys=[
        dict(t=0, effort=.8, aim=[.12, .05, 1], flex=8, aimR=[.35, -.05, -1], flexR=10, legAim=[.05, .1, -1], legAimR=[.05, -.12, -1]),
        dict(t=.25, effort=1, aim=[.35, -1, .15], flex=55, aimR=[.8, .75, 0], flexR=70, legAim=[.05, -.12, -1], legAimR=[.05, .1, -1]),
        dict(t=.5, effort=.8, aim=[.35, -.05, -1], flex=10, aimR=[.12, .05, 1], flexR=8, legAim=[.05, .1, -1], legAimR=[.05, -.12, -1]),
        dict(t=.75, effort=1, aim=[.8, .75, 0], flex=70, aimR=[.35, -1, .15], flexR=55, legAim=[.05, -.12, -1], legAimR=[.05, .1, -1])])
yaz('dip', dict(triceps=1, chest=.8, shoulders=.6), 3.2, 40, ['boxes'],
    dict(legMode='fk', legAim=[.03, -1, .05], legFlex=75, knee=[0, 0, 1], ankle=40, hand=[.29, 1.045, 0], elbow=[.4, .2, -1], fingers=[0, -.3, 1], palm=[0, -1, 0], curl=60),
    dict(pelvis=[0, 1.0, 0], pitch=6), dict(pelvis=[0, .76, -.04], pitch=20),
    boxes=[s for x in (-.29, .29) for s in ([[x, .985, 0], [.02, .02, .36], GRI], [[x, .48, .33], [.022, .48, .022], KOYU], [[x, .48, -.33], [.022, .48, .022], KOYU], [[x, .015, 0], [.03, .015, .42], KOYU])])
yaz('rollout', dict(abs=1, lats=.6, obliques=.4, shoulders=.4), 3.8, 62, ['mat', 'barbell'],
    dict(knee=[0, -1, .6], footPitch=82, elbow=[1, .3, -.3], fingers=[0, -.4, 1], palm=[0, -1, 0], curl=88, foot=[.1, 0, -.78]),
    dict(pelvis=[0, .5, -.22], pitch=66, spine=8, head=58, hand=[.24, .27, .34]),
    dict(pelvis=[0, .36, .02], pitch=80, spine=2, head=66, hand=[.24, .27, .86]))
yaz('windmill', dict(obliques=1, shoulders=.7, hamstrings=.6, glutes=.5), 4, 16, ['dumbbells'],
    dict(foot=[.3, 0, .08], footYaw=14, knee=[.2, 0, 1], armMode='fk', flex=5, curl=88, palm=[0, 0, 1]),
    dict(pelvis=[0, .87, 0], aim=[.12, 1, 0], aimR=[.2, -1, 0]),
    dict(pelvis=[.1, .86, -.06], roll=-22, lean=-36, pitch=14, twist=16, aim=[.12, 1, 0], aimR=[-.05, -1, .15]), swap=2)
yaz('hangraise', dict(abs=1, obliques=.4, forearms=.4), 3.2, 58, ['pullup-bar'],
    dict(pelvis=[0, 1.0, -.05], legMode='fk', knee=[0, .3, 1], ankle=35, hand=[.25, 2.11, -.031], elbow=[.8, -1, .1], fingers=[0, 1, 0], palm=[0, 0, 1], curl=88),
    dict(legAim=[.03, -1, .06], legFlex=5), dict(legAim=[.03, .06, 1], legFlex=14, pitch=-14, spine=12))
yaz('rotator', dict(rear_shoulders=1, shoulders=.5), 3, 24, ['cable'],
    dict(AYAKTA, armMode='fk', aim=[.08, -1, .02], flex=90, curl=88),
    dict(bend=[-.45, 0, 1], palm=[-1, 0, -.4]), dict(bend=[1, 0, .45], palm=[-.4, 0, 1]), anchor=[-1.1, 1.1, .4])
yaz('invrow', dict(lats=1, traps=.7, biceps=.6, rear_shoulders=.6, abs=.3), 3.2, 62, ['boxes'],
    dict(legMode='fk', legFlex=2, knee=[0, 1, .5], ankle=0, hand=[.27, 1.12, -.42], elbow=[.9, -1, .2], fingers=[0, 1, 0], palm=[0, 0, 1], curl=88),
    dict(pelvis=[0, .45, -.04], pitch=-64, head=-56, legAim=[.08, -.44, .9]), dict(pelvis=[0, .58, .06], pitch=-52, head=-46, legAim=[.08, -.62, .78]),
    boxes=[[[0, 1.2, -.42], [.62, .017, .017], GRI], [[-.62, .62, -.42], [.03, .62, .03], KOYU], [[.62, .62, -.42], [.03, .62, .03], KOYU], [[-.62, .02, -.42], [.035, .02, .32], KOYU], [[.62, .02, -.42], [.035, .02, .32], KOYU]])
yaz('bike', dict(quads=1, glutes=.7, hamstrings=.6, calves=.6), 1.6, 72, ['boxes'],
    dict(pelvis=[0, .93, -.22], pitch=34, head=16, knee=[.05, .3, 1], hand=[.2, 1.06, .42], elbow=[.6, -1, -.2], fingers=[0, -.2, 1], palm=[0, -1, 0], curl=70), keys=[
        dict(t=0, effort=.8, foot=[.11, .4, .12], footR=[.11, .08, .12]), dict(t=.25, effort=1, foot=[.11, .24, .28], footR=[.11, .24, -.04]),
        dict(t=.5, effort=.8, foot=[.11, .08, .12], footR=[.11, .4, .12]), dict(t=.75, effort=1, foot=[.11, .24, -.04], footR=[.11, .24, .28])],
    boxes=[[[0, .81, -.26], [.08, .03, .13], KOYU], [[0, .42, -.24], [.025, .38, .025], GRI], [[0, .5, .42], [.025, .48, .025], GRI], [[0, .99, .42], [.24, .017, .017], KOYU], [[0, .24, .06], [.045, .13, .13], SARI], [[0, .02, .08], [.22, .02, .5], KOYU]])
yaz('sledpush', dict(quads=1, glutes=.9, calves=.6, shoulders=.4), 1.5, 66, ['boxes'],
    dict(pelvis=[0, .73, -.22], pitch=50, head=32, knee=[.05, 0, 1], hand=[.22, .98, .55], elbow=[.6, -1, 0], fingers=[0, .8, .5], palm=[0, 0, 1], curl=80), keys=[
        dict(t=0, effort=.9, foot=[.11, 0, .12], footPitch=0, footR=[.11, 0, -.62], footPitchR=50), dict(t=.25, effort=1, foot=[.11, 0, -.25], footPitch=16, footR=[.11, .14, -.3], footPitchR=40),
        dict(t=.5, effort=.9, foot=[.11, 0, -.62], footPitch=50, footR=[.11, 0, .12], footPitchR=0), dict(t=.75, effort=1, foot=[.11, .14, -.3], footPitch=40, footR=[.11, 0, -.25], footPitchR=16)],
    boxes=[[[-.22, .6, .66], [.022, .55, .022], GRI], [[.22, .6, .66], [.022, .55, .022], GRI], [[0, .06, .86], [.3, .05, .34], KOYU], [[0, .2, .9], [.17, .09, .17], SARI]])
yaz('hop', dict(calves=1, quads=.5, forearms=.3), .8, 34, [],
    dict(foot=[.07, 0, .08], knee=[.05, 0, 1], armMode='fk', aim=[.34, -1, .08], flex=62, bend=[.45, .2, 1], palm=[-1, 0, 0], curl=80),
    keys=[dict(t=0, effort=.7, pelvis=[0, .875, -.02], footPitch=6), dict(t=.45, effort=1, pelvis=[0, .985, 0], foot=[.07, .09, .06], footPitch=34)])
ZIPLA = dict(foot=[.13, 0, .11], pelvis=[0, .9, 0], hand=[.3, .9, .05], elbow=[.5, 0, -1], fingers=[0, -1, .2], palm=[-1, 0, 0])
COK = dict(ZIPLA, pelvis=[0, .56, -.24], pitch=42, spine=4, head=18, hand=[.3, .62, -.3])
yaz('jump', dict(quads=1, glutes=.9, calves=.8, hamstrings=.5), 2.6, 50, [], dict(footYaw=8, knee=[.2, 0, 1], curl=15), keys=zincir(
    (0, .4, ZIPLA), (.3, .9, COK), (.38, .9, COK),
    (.55, 1, dict(foot=[.13, .2, .06], footPitch=46, pelvis=[0, 1.12, 0], hand=[.24, 2.1, .1], elbow=[.6, 0, .6], fingers=[0, 1, 0], palm=[-1, 0, 0])),
    (.72, .8, dict(COK, pelvis=[0, .7, -.18], hand=[.36, .95, .3], elbow=[.6, -.3, -.6], fingers=[0, 0, 1])), (.94, .4, ZIPLA)))

# Uygulamadaki kalıp -> kaynaktaki hareket. "-b" halter, "-d" dambıl, "-" ekipmansız hali.
ESLE = {
    'squat': 'barbell-squat', 'bench': 'bench-press', 'deadlift-d': 'romanian-deadlift', 'ohp': 'barbell-press', 'ohp-d': 'shoulder-press',
    'row': 'barbell-row', 'row-d': 'dumbbell-row', 'curl': 'biceps-curl', 'curl-b': 'barbell-curl', 'run': 'high-knees', 'legraise': 'leg-raise',
    'lateral': 'lateral-raise', 'lunge-d': 'dumbbell-lunge', 'overheadtri': 'overhead-triceps', 'reardelt': 'rear-fly', 'calf': 'calf-raise',
    'frontraise': 'front-raise', 'kneechest': 'knee-to-chest', 'cheststretch': 'chest-stretch', 'walk': 'march', 'airsquat': 'squat',
    'fly': 'dumbbell-fly', 'pullup': 'pull-up', 'sidebend': 'side-bend', 'legswing': 'leg-swing', 'seatedham': 'hamstring-stretch',
    'quadstretch': 'quad-stretch', 'twist': 'russian-twist', 'twist-d': 'dumbbell-twist', 'hipflexor': 'hip-flexor', 'dbsquat': 'goblet-squat',
    'kickback': 'triceps-kickback', 'childpose': 'child-pose', 'calfstretch': 'calf-stretch', 'swing': 'kettlebell-swing', 'bridge': 'glute-bridge',
    'bicycle': 'bicycle-crunch', 'armcircle': 'arm-circles', 'glutekick': 'donkey-kick', 'sideplank': 'side-plank', 'thrust': 'hip-thrust',
    'benchdip': 'bench-dips', 'jack': 'jumping-jack', 'climber': 'mountain-climber',
}
ELDE = {'barbell', 'dumbbells', 'dumbbell-one', 'kettlebell'}


def bul(kalip, g):
    """Kalıbın bu ekipmanla hareketi: önce tam eşi, yoksa eldeki ekipman değiştirilir."""
    for ad in (f'{kalip}-{g}', kalip):
        if ad in YENI:
            h, kaynak = copy.deepcopy(YENI[ad]), None
            break
        kaynak = ESLE.get(ad) or (ad if ad in ESKI else None)
        if kaynak:
            h = copy.deepcopy({k: ESKI[kaynak][k] for k in ('muscles', 'motion')})
            break
    else:
        raise SystemExit(f'karşılığı yok: {kalip}')
    m, tam = h['motion'], ad.endswith(f'-{g}') and g
    p = m['props']
    if kalip in ('abduct', 'legraise', 'glutekick', 'pushup') or (kalip, g) == ('twist', 'b'):
        m['props'] = [x for x in p if x not in ELDE]  # ağırlık kabloda, ayakta ya da sırtta
    elif g == '' and kalip not in ('thrust', 'swing', 'slam', 'bike', 'rollout'):
        m['props'] = [x for x in p if x not in ELDE]
    elif not tam and g in ('b', 'd') and not {'ball', 'cable', 'pullup-bar', 'boxes'} & set(p):
        yeni = 'barbell' if g == 'b' else 'dumbbells'
        if not ({'dumbbell-one', 'kettlebell', 'dumbbells'} & set(p) if g == 'd' else 'barbell' in p):
            m['props'] = [x for x in p if x not in ELDE] + [yeni]
            if g == 'b' and kalip in ('lunge', 'calf', 'sidebend', 'jump'):
                for a in ('armMode', 'aim', 'flex', 'bend', 'hand', 'elbow', 'fingers', 'palm', 'handR', 'elbowR', 'fingersR', 'palmR', 'aimR', 'flexR', 'bendR'):
                    m['base'].pop(a, None)
                    for k in m['keys']: k.pop(a, None)
                m['base'].update(SIRTBAR)
            if kalip == 'sidebend':
                m['tilt'] = True
            if (kalip, g) == ('overheadtri', 'b'):
                for k in m['keys']: k['hand'] = [.2, *k['hand'][1:]]
    return h, kaynak


if __name__ == '__main__':
    kok = K.parent / 'assets'
    katalog = json.loads((kok / 'egzersiz/hareketler.json').read_text('utf8'))
    ciftler = {(e['p'], e.get('g') or '') for e in katalog}
    # Uygulamanın kendi temel hareketleri.
    ciftler |= {(p, 'b') for p in ('ohp', 'bench', 'squat', 'deadlift', 'row')} | {('curl', 'd')}
    ciftler |= {(p, '') for p in 'pullup pushup airsquat lunge bridge plank crunch jack climber'.split()}
    motions, bilgi, ayni = {}, {}, {}
    for p, g in sorted(ciftler):
        h, kaynak = bul(p, g)
        iz = json.dumps(h, sort_keys=True)
        ad = ayni.setdefault(iz, f'{p}-{g}' if g else p)
        if ad not in motions:
            motions[ad] = h
            if kaynak and HATA.get(kaynak):
                h['wrong'] = [w for w in HATA[kaynak]]
        kas = sorted(h['muscles'].items(), key=lambda x: -x[1])
        hatalar = [[ESKI[kaynak]['mistakes'][i], i] for i, w in enumerate(HATA.get(kaynak, [])) if w] if kaynak else []
        bilgi[f'{p}|{g}'] = dict(r=ad, d=h['motion']['duration'], k=[[KAS[k], v] for k, v in kas if v >= .3], h=hatalar)
    out = kok / 'hareket'
    out.mkdir(exist_ok=True)
    (out / 'bilgi.json').write_text(json.dumps(bilgi, ensure_ascii=False, separators=(',', ':')), 'utf8')
    veri = 'window.VERI=' + json.dumps(dict(hareket=motions, kas=list(KAS)), separators=(',', ':')) + ';VERI.vucut={m:' + \
        (K / 'data/body-m.json').read_text('utf8') + ',f:' + (K / 'data/body-f.json').read_text('utf8') + '};'
    js = '\n'.join((K / 'src' / n).read_text('utf8') for n in ('mesh.js', 'pose.js', 'viewer.js', 'sahne.js'))
    (out / 'index.html').write_text('<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width,user-scalable=no">'
        '<style>html,body,canvas{margin:0;width:100%;height:100%;display:block;overflow:hidden;background:transparent}</style>'
        f'<canvas id="c"></canvas><script>{veri.replace("<", chr(92) + "u003c")}</script><script>{js}</script>', 'utf8')
    print(len(ciftler), 'kalıp,', len(motions), 'ayrı hareket')
