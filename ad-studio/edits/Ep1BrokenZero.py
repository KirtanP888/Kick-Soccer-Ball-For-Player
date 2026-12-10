"""The edit of videos/Ep1BrokenZero.luau: voice, sounds, subtitles. tools/make.py reads it.
Season 1, episode 1. Every time here is in seconds in the video."""
from sfx import (bass_drop, bonk, crowd_laugh, ding, gym_thud, kick_thud, riser, sad, sonic_boom, spin, whistle, whoosh,
                 zap)

VOICE = "ep1_vo.mp3"
MUSIC = "town_music.mp3"
# Where each line starts. Write the words exactly as the voice says them.
LINES = [
    (0.15, "In this town, a floating number over your head shows how far you can kick a soccer ball."),
    (4.0, "Most kids hit three hundred meters and unlock Mbayype."),
    (7.1, "My number has been stuck at zero since I was five."),
    (9.75, "Everyone calls me Zero-Boy."),
    (11.8, "Until tonight, when a blindfolded coach handed me a rusted ball and said,"),
    (15.8, "Kick."),
    (18.25, "I swung once— and my number didn't go up."),
    (21.2, "It dropped to negative one million."),
]
# Which LINES were spoken in each stretch of the voice file (make.py --listen prints the stretches)
MIN_GAP = 0.25
RUNS = [[0], [1], [2], [3], [4], [5], [6], [7]]
LOUDER = {}
# What the Mac's transcriber misheard: (heard, really said)
HEARD = [("300", "three hundred"), ("and bite they", "Mbayype"), ("0", "zero"), ("Zero Boy", "Zero-Boy."),
         ("Swung once", "I swung once—")]

HUSS = [17.45]  # one quick "huss huss huss", on the kick
CUT = None
SILENCE = (20.4, 20.9)  # the music stops here, just before the number drops


def sounds():
    """(sound, time, loudness). The sounds are in tools/sfx.py."""
    yield whistle(), 0.05, 0.35
    yield kick_thud(0.8), 2.15, 0.8  # a kid kicks, and the number climbs
    yield whoosh(0.7, 600, 5000), 2.18, 0.4
    yield spin(0.8), 2.2, 0.25
    yield ding(), 3.1, 0.4
    yield kick_thud(0.9), 4.25, 0.8  # 300
    yield whoosh(0.8, 500, 6000), 4.28, 0.45
    yield spin(0.7), 4.3, 0.25
    yield ding(), 5.1, 0.35
    yield zap(0.8), 5.75, 0.5  # Mbayype
    yield sonic_boom(), 5.8, 0.45
    yield kick_thud(0.35), 7.25, 0.6  # my weak kick
    yield bonk(), 7.6, 0.9
    yield kick_thud(0.3), 8.65, 0.45  # and when I was five
    yield bonk(), 9.0, 0.7
    yield sad(), 9.1, 0.35
    yield crowd_laugh(1.8), 9.7, 0.9
    yield whoosh(1.2, 200, 1500), 11.5, 0.35  # night
    yield gym_thud(), 15.65, 0.45  # "Kick."
    yield kick_thud(1.4), 17.45, 1.0
    yield whoosh(0.4, 400, 5000), 17.47, 0.5
    yield gym_thud(), 17.75, 1.0  # the wall
    yield bonk(), 19.6, 0.6  # 0m rattles
    yield riser(1.1), 19.8, 0.5
    yield bass_drop(), 20.9, 1.1
    yield spin(2.2, down=True), 20.9, 0.28
    yield sonic_boom(), 23.1, 0.7  # -1,000,000m
    yield bass_drop(), 23.12, 0.9


# ---------------------------------------------------------------- words on screen
CAPITALS = []
EXTRA_WORDS = []
TAGS = {"Mbayype": [[5.85, 309, 630], [6.1, 314, 625], [6.5, 312, 610], [6.96, 309, 606]]}
BANNER = (("Play Power Kick", "on Roblox"), 23.6, 25.9)
