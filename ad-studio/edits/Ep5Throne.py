"""The edit of videos/Ep5Throne.luau: voice, sounds, subtitles. tools/make.py reads it.
Season 1, episode 5. Every time here is in seconds in the video."""
from sfx import (bass_drop, crowd_roar, fire, gym_thud, heaven, kick_thud,
                 power_up, rip, riser, sonic_boom, spin, whoosh, zap)

VOICE = "ep5_vo.mp3"
MUSIC = "town_music.mp3"
# Where each line starts. Write the words exactly as the voice says them.
LINES = [
    (0.15, "In this town, kicking a giant meteor ball in the sky stadium is the ultimate test."),
    (4.4, "After training all night with my golden boots, I swung with everything I had, and cracked the meteor right down the middle."),
    (10.8, "The giant dropped to one knee and pointed toward the highest cloud platform, saying,"),
    (15.4, "Only one player"),
    (16.92, "in history has ever beaten the champion."),
    (19.9, "Upstairs, waiting on the golden throne, was my own little sister."),
]
# Which LINES were spoken in each stretch of the voice file (make.py --listen prints the stretches)
MIN_GAP = 0.25
RUNS = [[0], [1], [2], [3], [4], [5]]
LOUDER = {}
# What the Mac's transcriber misheard: (heard, really said)
HEARD = []

HUSS = []
CUT = None
SILENCE = (22.0, 22.5)  # the music stops here, just before the big moment


def sounds():
    """(sound, time, loudness). The sounds are in tools/sfx.py."""
    yield fire(2.4), 0.05, 0.45
    yield crowd_roar(4.0), 0.1, 0.5
    yield zap(0.8), 4.5, 0.5  # gold lightning
    yield power_up(1.6), 4.55, 0.4
    yield spin(1.5), 4.6, 0.2
    yield whoosh(1.5, 200, 2500), 6.5, 0.35  # the run-up
    yield kick_thud(1.6), 8.4, 1.1  # crack
    yield rip(1.2), 8.4, 0.9
    yield sonic_boom(), 8.42, 0.8
    yield fire(1.2), 8.45, 0.6
    yield crowd_roar(2.2), 8.6, 0.9
    yield gym_thud(), 11.75, 1.0  # one knee
    yield bass_drop(), 11.75, 0.6
    yield whoosh(1.2, 300, 3000), 12.8, 0.35  # up the stairs
    yield heaven(2.4), 13.2, 0.35
    yield heaven(2.4), 15.3, 0.25
    yield riser(2.4), 20.1, 0.4
    yield bass_drop(), 22.55, 1.0  # little sister
    yield sonic_boom(), 22.57, 0.5
    yield zap(1.2), 22.6, 0.4
    yield heaven(2.4), 22.7, 0.35


# ---------------------------------------------------------------- words on screen
CAPITALS = []
EXTRA_WORDS = []
YELLOW = ['meteor', 'golden boots', 'champion', 'little sister']  # key words shown in yellow
TAGS = {}
BANNER = (("Play Power Kick", "on Roblox"), 24.6, 27.0)
