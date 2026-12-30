"""Hareket kataloğunu üretir: assets/egzersiz/hareketler.json

Kaynak: free-exercise-db (The Unlicense, kamu malı). Aynı liste Hugging Face'te
sirnino/bodybuilding-exercises adıyla duruyor. Fotoğraflar alınmaz, hakları belirsiz.
Kullanım: python3 tools/hareketler.py exercises.json
"""
import json, os, re, sys

# İlk eşleşen kural kazanır: (ad deseni, hareket kalıbı)
RULES = [
    (r"SMR|Foam|London Bridges|Rope Climb|Muscle Up|Anti-Gravity|Car Drivers|Balance Board|Kneeling Arm Drill|"
     r"Linear 3-Part|Moving Claw|Linear Acceleration|Monster Walk|Lunge Pass|Pass Between|Figure 8|Pirate|Judo|"
     r"Stomach Vacuum|Isometric Wipers|Kettlebell Halo|Rocky Presses|Circus Bell|Downward Facing|Spell Caster|"
     r"Dynamic Back|Drop Push|One Handed Hang|Hug A Ball|^Pyramid|Conan|Crucifix|Leg-Over|Peroneals|"
     r"Tibialis|IT Band|Round The World|Upper Back-Leg|Iron Crosses|Otis|Press Sit-Up|Janda|Inchworm|"
     r"Spider Crawl|Lunge Sprint|Bent Press|Supine Two-Arm|Supine One-Arm|Body-Up|Weighted Squat$", None),
    (r"\bNeck (Resistance|Exercise|Stretch)|Neck Exercise|Plate Neck|Head Harness|Chin To Chest|Side Neck|Looking At", "neck"),
    (r"Wrist|Finger Curls|Plate Pinch|Hand Squeeze|Pronation|Supination|Forearm Stretch", "wrist"),
    # germe
    (r"Child's Pose|Cat Stretch|Overhead Lat$|Middle Back Stretch|Upper Back Stretch", "childpose"),
    (r"Toe Touch|Standing Hamstring|Hamstring Stretch|Groin and Back|Spinal Stretch|Chair Lower Back|World's Greatest", "toetouch"),
    (r"Seated (Floor )?Hamstring|Seated Calf Stretch|Straddle|Runner's Stretch|Chair Leg Extended|Seated Hamstring", "seatedham"),
    (r"Quad(riceps)? Stretch|Lying Prone Quad|Quad Stretch", "quadstretch"),
    (r"Hip Flexor|Groin Stretch|Groiners|Adductor/Groin|Kneeling Hip", "hipflexor"),
    (r"Knee To Chest|Hug Knees|Knee Across|Lying Glute|Seated Glute|Lying Crossover|90/90|Leg-Up Ham|Lying Hamstring|"
     r"Ankle On The Knee|Lying Bent Leg|Lower Back Curl|Pelvic Tilt$", "kneechest"),
    (r"Calf Stretch|Achilles|Gastrocnemius", "calfstretch"),
    (r"Chest Stretch|Chest And Front|Elbows Back|Seated Biceps|Standing Biceps Stretch|Seated Front Deltoid|"
     r"One Arm Against|Chair Upper Body", "cheststretch"),
    (r"Triceps Stretch|Tricep Side|^Overhead Triceps$|Overhead Stretch|Upward Stretch|Shoulder Stretch|Seated Overhead Stretch", "overstretch"),
    (r"Arm Circles|Shoulder Circles|Elbow Circles|Shoulder Raise$", "armcircle"),
    (r"Lateral Stretch|Side Wrist Pull|Windmills|Side-Lying Floor|Side Bend", "sidebend"),
    (r"Spinal Twist|Torso Rotation$|Russian Twist|Plate Twist|Full Twist|Seated Barbell Twist", "twist"),
    (r"Front Leg Raises|Hip Flexion|Rear Leg Raises|Ankle Circles|Knee Circles|Hip Circles", "legswing"),
    (r"Side Leg Raises|Abduct|Adduct", "abduct"),
    # kardiyo
    (r"Swimming|Kickboard", "swim"), (r"Bicycl|Bike$|Fan Bike", "bike"), (r"Rowing", "seatedrow"),
    (r"Rope Jumping", "hop"),
    (r"Burpee", "burpee"), (r"Shadow Boxing|Heavy Bag", "chestpress"),
    (r"Star Jump|Jumping Jacks", "jack"), (r"Mountain Climb", "climber"),
    (r"Farmer|Rucking|Carry|Yoke|Backward Walk|Backward Drag|Walking, |Hiking|Rickshaw Carry", "walk"),
    (r"Sled Push|Prowler|Sled Drag|Bear Crawl|Forward Drag", "sledpush"),
    (r"Running|Jogging|Sprint|Shuttle|High Knees|Butt Kick|Skipping|Trail|Elliptical|Runner$|Stairmaster|Step Mill|"
     r"Skating|Carioca|Power Stairs", "run"),
    # atma ve vurma
    (r"Chest (Push|Pass)|Supine Chest Throw", "chestpress"),
    (r"Slam|Throw|Sledgehammer|Battling", "slam"),
    # olimpik ve kuvvet
    (r"Turkish|Windmill", "windmill"),
    (r"Swing|Pull Through|Pull-Through", "swing"),
    (r"Clean and (Press|Jerk)|Snatch(?! (Pull|Shrug|Deadlift|Balance))|Sandbag|Keg|Log Lift|Atlas", "snatch"),
    (r"Clean(?! (Pull|Shrug|Deadlift|Grip))\b", "clean"),
    (r"Thruster|Overhead (Squat|Kettlebell)|Snatch Balance", "thruster"),
    (r"Jerk (Dip )?|Push Press|Rack Delivery", "ohp"),
    (r"High Pull|Upright", "uprightrow"),
    (r"Shrug", "shrug"),
    (r"Tire Flip|Sumo Deadlift|Deadlift|Rack Pull|Snatch Pull|Clean Pull|Stiff Leg(?!.*Good)|Stiff Legs", "deadlift"),
    (r"Good Morning", "goodmorning"),
    # karın
    (r"Rollout|Ab Roller|Suspended Fallout", "rollout"),
    (r"Side Bridge|Side Plank", "sideplank"), (r"^Plank", "plank"),
    (r"Air Bike|Elbow to Knee|Cross-Body Crunch|Dead Bug", "bicycle"),
    (r"Hanging|Knee/Hip Raise|Gorilla", "hangraise"),
    (r"Reverse Crunch|Leg Lift|Lying Leg Raise|Flutter|Scissor Kick|Bottoms Up$|Butt-Ups|Leg Pull-In|Leg Tucks|Hip Raise|Smith Machine Hip", "legraise"),
    (r"Exercise Ball Pull-In", "climber"),
    (r"Pallof|Wood Chop|Landmine|Cable Lift|Oblique Twist", "chop"),
    (r"Crunch|Sit-Up|Cocoons|Jackknife|Toucher", "crunch"),
    (r"Superman|Locust", "superman"),
    (r"Hyperextension|Glute Ham|Glute-Ham", "backext"),
    # bacak
    (r"Hip Thrust|Glute Bridge|Bridge|Hip Lift|Butt Lift|Pelvic Tilt Into", "bridge"),
    (r"Glute Kickback|One-Legged Cable Kickback|Hip Extension", "glutekick"),
    (r"Leg Press(?!.*Calf)|Calf Press", "legpress"),
    (r"Leg Extension", "legext"),
    (r"Leg Curl|Hamstring (Curl|Slides)|Prone Manual", "legcurl"),
    (r"Calf Raise|Calf Raises", "calf"),
    (r"Hop|Jump|Bound|Leap|Bench Sprint|Box Skip|Push-off|Box Shuffle", "jump"),
    (r"Lunge|Split Squat|Step.?[Uu]ps?|Elevated Back", "lunge"),
    (r"Squat|Zercher", "squat"),
    # göğüs ve triceps
    (r"Handstand", "ohp"),
    (r"Push-?[Uu]p|Pushups|Push Up|Clock", "pushup"),
    (r"Bench Dip", "benchdip"), (r"Dip", "dip"),
    (r"Pullover|Straight-Arm Pulldown", "pullover"),
    (r"Skull|Lying.*Tri|JM Press|Decline.*Triceps|Incline.*Triceps Ext|Tate|Press To Chin|One Arm (Pronated|Supinated)|Pronated Grip|Tricep Extension -", "skull"),
    (r"Kickback|Bent-Over.*Triceps", "kickback"),
    (r"Overhead.*Tri|Triceps Overhead|Standing.*Tri|Seated Triceps Press|One-Arm Triceps|Overhead Triceps|One Arm Tricep|Kneeling Cable Tri", "overheadtri"),
    (r"Pushdown|Tricep|Body Tricep", "pushdown"),
    (r"Butterfly|Cross ?[Oo]ver|Cable Iron Cross|Chest Squeeze", "cablefly"),
    (r"Rear Delt (Fly|Raise)|Reverse Fly|Reverse Machine Fly|Rear Lateral|Back Flyes|Reverse Flye|Pull Apart|Face Pull|Rear-Delt", "reardelt"),
    (r"Fly|Flye|Around The Worlds", "fly"),
    (r"Rotation", "rotator"),
    (r"Lateral|Side Lat|Iron Cross|Deltoid Raise|Scaption|Dumbbell Raise$|Power Partials|Standing Low-Pulley Deltoid", "lateral"),
    (r"Front.*Raise|Incline Shoulder Raise|Front Delt|Straight Raises|Single Dumbbell Raise", "frontraise"),
    # çekiş
    (r"Pulldown", "pulldown"),
    (r"Pull-?[Uu]ps?|Pullups|Chin|Chins", "pullup"),
    (r"Inverted Row|Mid Row|Suspended Row", "invrow"),
    (r"Seated.*Row|High Row|High Pulley Row|Pulley Row|Cable Rows|Shotgun|Iso Row|Row To Neck|Rope Rear", "seatedrow"),
    (r"Row|Bench Pull|Long Bar", "row"),
    (r"Curl", "curl"),
    # itiş
    (r"Shoulder Press|Military|Overhead Press|Arnold|Cuban|Behind Neck|Bradford|See-?[Ss]aw|Para Press|Dumbbell Press$|"
     r"Kettlebell (Seated )?Press|Kettlebell Seated|One-Arm Dumbbell Press|Alternating.*Press$|Front Barbell Raise Over|Palms-In Dumbbell", "ohp"),
    (r"Svend|Standing Cable Chest|Cable Chest Press|Leverage.*Chest|Machine Bench|Linear Jammer", "chestpress"),
    (r"Bench Press|Floor Press|Board Press|Pin Press|Neck Press|Chain Press|Smith Press|Bench With|Press", "bench"),
]
MUSCLE = {'quadriceps': 'Bacak', 'hamstrings': 'Bacak', 'calves': 'Bacak', 'adductors': 'Bacak', 'abductors': 'Kalça',
          'glutes': 'Kalça', 'shoulders': 'Omuz', 'abdominals': 'Karın', 'chest': 'Göğüs', 'triceps': 'Kol',
          'biceps': 'Kol', 'forearms': 'Kol', 'lats': 'Sırt', 'middle back': 'Sırt', 'lower back': 'Sırt',
          'traps': 'Sırt', 'neck': 'Boyun'}
EQUIP = {'body only': 'Ekipmansız', 'machine': 'Makine', 'kettlebells': 'Kettlebell', 'dumbbell': 'Dambıl',
         'cable': 'Kablo', 'barbell': 'Halter', 'bands': 'Direnç bandı', 'medicine ball': 'Sağlık topu',
         'exercise ball': 'Pilates topu', 'e-z curl bar': 'EZ bar', 'other': 'Diğer', None: 'Diğer'}
GEAR = {'barbell': 'b', 'e-z curl bar': 'b', 'dumbbell': 'd', 'kettlebells': 'd', 'medicine ball': 'd', 'cable': 'd'}
LEVEL = {'beginner': 'Başlangıç', 'intermediate': 'Orta', 'expert': 'İleri'}
# "body only" olsa da bar, sehpa ya da saha isteyenler
NOT_HOME = re.compile(r"Chin|Pull-?[Uu]p|Hanging|Dips - |Decline|Bench|Glute Ham|Glute-Ham|Hill|Trail|Sprints|Outdoor|"
                      r"Hyperextension|Manual|off of a Dumbbell")
TIMED = {'plank', 'sideplank', 'run', 'walk', 'bike', 'swim', 'sledpush', 'hop', 'childpose', 'toetouch', 'seatedham',
         'quadstretch', 'hipflexor', 'kneechest', 'calfstretch', 'cheststretch', 'overstretch', 'armcircle', 'neck'}
# Elle yazılmış 15 hareketin karşılıkları
DUP = {'Barbell Bench Press - Medium Grip', 'Barbell Squat', 'Barbell Deadlift', 'Bent Over Barbell Row', 'Pullups',
       'Dumbbell Bicep Curl', 'Standing Military Press', 'Pushups', 'Bodyweight Squat', 'Butt Lift (Bridge)', 'Plank',
       'Crunches', 'Jumping Jacks', 'Mountain Climbers'}

# Kuralların yanlış yakaladığı adlar
MANUAL = {
    'Air Bike': 'bicycle', 'Alternating Floor Press': 'bench', 'Incline Dumbbell Press': 'bench',
    'Close-Grip Dumbbell Press': 'bench', 'Smith Machine Bench Press': 'bench', 'Reverse Triceps Bench Press': 'bench',
    'Barbell Incline Shoulder Raise': 'frontraise', 'Dumbbell Incline Shoulder Raise': 'frontraise',
    'Smith Incline Shoulder Raise': 'frontraise', 'Front Dumbbell Raise': 'frontraise',
    'Front Incline Dumbbell Raise': 'frontraise', 'Front Two-Dumbbell Raise': 'frontraise',
    'Lying Close-Grip Bar Curl On High Pulley': 'curl', 'Kneeling High Pulley Row': 'pulldown',
    'Kneeling Single-Arm High Pulley Row': 'pulldown', 'Incline Push-Up Depth Jump': 'pushup',
    'Toe Touchers': 'crunch', 'Seated Floor Hamstring Stretch': 'seatedham', 'Body Tricep Press': 'pushup',
    'Reverse Lunge with Torso Rotation': 'lunge', 'Lower Back Curl': None, 'Standing Pelvic Tilt': None,
    'Side Wrist Pull': None, 'Kneeling Jump Squat': None, 'Bear Crawl Sled Drags': None,
}


def pattern(x):
    if x['name'] in DUP:
        return None
    if x['name'] in MANUAL:
        return MANUAL[x['name']]
    for rx, p in RULES:
        if re.search(rx, x['name']):
            return p
    return None


def main():
    here = os.path.dirname(os.path.abspath(__file__))
    tr = json.load(open(os.path.join(here, 'hareket_adlari.json'), encoding='utf-8'))
    out, skipped = [], []
    for x in json.load(open(sys.argv[1], encoding='utf-8')):
        p = pattern(x)
        if p is None:
            skipped.append(x['name'])
            continue
        eq = x['equipment']
        if eq == 'foam roll':
            skipped.append(x['name'])
            continue
        home = eq in ('body only', 'bands') and not NOT_HOME.search(x['name'])
        gear = GEAR.get(eq, '')
        if p == 'squat' and gear != 'b':
            p = 'dbsquat' if gear == 'd' else 'airsquat'
        if p == 'bridge' and gear == 'b':
            p = 'thrust'
        out.append({'id': x['id'], 'n': tr.get(x['name'], x['name']), 'm': MUSCLE[x['primaryMuscles'][0]],
                    'e': EQUIP[eq], 'l': LEVEL[x['level']], 'p': p, 'g': gear,
                    'h': int(home), 't': int(p in TIMED), 'b': int(eq in ('body only', 'bands') or p in TIMED)})
    out.sort(key=lambda o: (o['m'], o['n']))
    dst = os.path.join(here, '..', 'assets', 'egzersiz', 'hareketler.json')
    with open(dst, 'w', encoding='utf-8') as f:
        f.write('[\n' + ',\n'.join(json.dumps(o, ensure_ascii=False, separators=(',', ':')) for o in out) + '\n]\n')
    print(len(out), 'hareket,', sum(o['h'] for o in out), 'ev,', len(skipped), 'atlandı')
    return out, skipped


if __name__ == '__main__':
    main()
