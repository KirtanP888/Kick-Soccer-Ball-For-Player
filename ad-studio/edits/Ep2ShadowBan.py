"""The edit of videos/Ep2ShadowBan.luau: voice, sounds, subtitles. tools/make.py reads it.
Season 1, episode 2. Every time here is in seconds in the video."""
from sfx import (bass_drop, bonk, crowd_laugh, crowd_roar, ding, gym_thud, kick_thud, rip, riser, sonic_boom, spin,
                 void_suck, whistle, whoosh, zap)

VOICE = "ep2_vo.mp3"
MUSIC = "town_music.mp3"
# Where each line starts. Write the words exactly as the voice says them.
LINES = [
    (0.15, "In this town, negative kick distance is strictly illegal."),
    (3.45, "When my meter hit negative one million, black lightning wrapped around my cleats."),
    (7.95, "Today at school, the richest kid— who just unlocked Penaldo— challenged me in front of the whole bleachers."),
    (13.2, "He blasted his ball six hundred meters."),
    (15.8, "Then I barely tapped mine"),
    (17.95, "with my toe... and my ball didn't fly forward."),
    (21.1, "It ripped a hole straight through the grass."),
]
# Which LINES were spoken in each stretch of the voice file (make.py --listen prints the stretches)
MIN_GAP = 0.25
RUNS = [[0], [1], [2], [3], [4], [5], [6]]
LOUDER = {}
# What the Mac's transcriber misheard: (heard, really said)
HEARD = [("Pinaldo", "Penaldo—"), ("600", "six hundred")]

HUSS = []
CUT = None
SILENCE = (20.4, 20.9)  # the music stops here, just before the ground rips


def sounds():
    """(sound, time, loudness). The sounds are in tools/sfx.py."""
    yield whistle(), 0.05, 0.35
    yield bonk(), 1.95, 0.5  # -1,000,000m next to the sign
    yield spin(1.4, down=True), 3.4, 0.35
    yield bass_drop(), 4.8, 0.8
    yield sonic_boom(), 5.4, 0.5  # black lightning
    yield zap(2.2), 5.4, 0.5
    yield crowd_roar(5.4), 7.8, 0.8  # the bleachers
    yield whistle(), 7.85, 0.25
    yield whoosh(0.7, 500, 7000), 9.85, 0.5  # Penaldo
    yield ding(), 9.9, 0.35
    yield gym_thud(), 10.7, 0.9
    yield crowd_laugh(1.8), 11.2, 0.7
    yield crowd_roar(2.6), 13.1, 1.1
    yield kick_thud(1.3), 13.5, 1.0  # 600m
    yield sonic_boom(), 13.52, 0.5
    yield whoosh(1.1, 400, 7000), 13.55, 0.6
    yield spin(1.2), 13.55, 0.25
    yield ding(), 14.8, 0.45
    yield zap(1.2), 15.8, 0.3
    yield kick_thud(0.25), 17.05, 0.6  # the toe
    yield zap(0.4), 17.1, 0.5
    yield riser(1.6), 19.4, 0.5  # the ball trembles
    yield rip(1.4), 20.9, 0.9
    yield bass_drop(), 21.0, 1.1
    yield sonic_boom(), 21.0, 0.8
    yield void_suck(4.4), 21.0, 0.6
    for t in (23.6, 24.1, 24.6):  # the goal comes apart
        yield gym_thud(), t, 0.7
        yield rip(0.5), t, 0.5
    yield ding(), 25.9, 0.3  # banner


# ---------------------------------------------------------------- words on screen
CAPITALS = []
EXTRA_WORDS = []
TAGS = {"Penaldo": [[9.98, 764, 500], [10.1, 760, 266], [10.25, 785, 130], [10.4, 755, 130], [10.5, 750, 209],
                    [10.7, 772, 650], [10.75, 758, 700], [11.06, 762, 711]]}
BLACK = (25.4, 28.0)  # cut to black as the goal goes in; the words and the banner still show
BANNER = (("Play Power Kick", "on Roblox"), 25.9, 28.0)
