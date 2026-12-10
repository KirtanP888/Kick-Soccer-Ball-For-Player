"""The edit of videos/Ep4Huss.luau: voice, sounds, subtitles. tools/make.py reads it.
Season 1, episode 4. Every time here is in seconds in the video."""
from sfx import (bass_drop, beat, bonk, crowd_laugh, crowd_roar, ding, fire,
                 gym_thud, heaven, kick_thud, rip, riser, whistle, whoosh)

VOICE = "ep4_vo.mp3"
MUSIC = "town_music.mp3"
# Where each line starts. Write the words exactly as the voice says them.
LINES = [
    (0.15, "In this town, you only get one shot to prove you belong in the sky stadium."),
    (4.0, "After the giant laughed at my zero-meter badge, I refused to go back down."),
    (8.0, "While everyone in town was out partying, I stayed up in the clouds, kicking boulders all night,"),
    (12.35, "working."),
    (14.9, "By sunrise, my boots were glowing pure gold, and I stepped"),
    (18.65, "up to the giant's ball."),
]
# Which LINES were spoken in each stretch of the voice file (make.py --listen prints the stretches)
MIN_GAP = 0.25
RUNS = [[0], [1], [2], [3], [4], [5]]
LOUDER = {}
# What the Mac's transcriber misheard: (heard, really said)
HEARD = [('0 meter', 'zero-meter')]

HUSS = [13.0, 13.95]
CUT = None
SILENCE = (20.2, 20.75)  # the music stops here, just before the big moment


def sounds():
    """(sound, time, loudness). The sounds are in tools/sfx.py."""
    yield crowd_roar(3.6), 0.1, 0.5
    yield whistle(), 0.05, 0.25
    yield crowd_laugh(2.0), 4.0, 0.8  # the giant laughs
    yield bonk(), 4.9, 0.4  # 0m rattles
    yield gym_thud(), 6.7, 0.7  # stands his ground
    yield beat(1.7), 7.8, 0.7  # the party
    yield crowd_roar(1.7), 7.8, 0.35
    yield kick_thud(1.2), 10.3, 0.9  # boulders
    yield whoosh(0.7, 400, 4000), 10.33, 0.4
    yield gym_thud(), 11.15, 0.7
    yield kick_thud(1.2), 11.75, 0.9
    yield whoosh(0.7, 400, 4000), 11.78, 0.4
    yield kick_thud(1.2), 13.0, 0.9  # one for every huss
    yield rip(0.4), 13.0, 0.5
    yield kick_thud(1.2), 13.22, 0.9
    yield rip(0.4), 13.22, 0.5
    yield kick_thud(1.2), 13.44, 0.9
    yield rip(0.4), 13.44, 0.5
    yield kick_thud(1.2), 13.95, 0.9
    yield rip(0.4), 13.95, 0.5
    yield kick_thud(1.2), 14.17, 0.9
    yield rip(0.4), 14.17, 0.5
    yield kick_thud(1.2), 14.39, 0.9
    yield rip(0.4), 14.39, 0.5
    yield heaven(2.4), 14.8, 0.4  # sunrise
    yield ding(), 15.6, 0.4
    yield fire(2.2), 18.0, 0.3  # the meteor burns
    yield riser(1.2), 19.5, 0.6
    yield whoosh(0.3, 300, 2500), 20.55, 0.6  # the boot swings back
    yield bass_drop(), 20.78, 1.0


# ---------------------------------------------------------------- words on screen
CAPITALS = []
EXTRA_WORDS = []
YELLOW = ['one shot', 'zero-meter', 'pure gold']  # key words shown in yellow
TAGS = {}
BLACK = (20.76, 23.4)  # cut to black; the words and the banner still show
BANNER = (("Play Power Kick", "on Roblox"), 21.1, 23.4)
