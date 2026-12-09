"""The edit of videos/Ep1BrokenZero.luau: voice, sounds, subtitles. tools/make.py reads it.
Season 1, episode 1. Every time here is in seconds in the video."""
from sfx import (bass_drop, bonk, crowd_laugh, ding, gym_thud, kick_thud, riser, sad, sonic_boom, spin, whistle, whoosh,
                 zap)

VOICE = "ep1_vo.mp3"
MUSIC = "town_music.mp3"
# Where each line starts. Write the words exactly as the voice says them.
LINES = [
    (0.15, "In this town,"),
    (1.0, "a floating number over your head shows how far you can kick a soccer ball."),
    (4.8, "Most kids hit three hundred meters and unlock Mbayype."),
    (8.2, "My number has been stuck at zero since I was five."),
    (11.3, "Everyone calls me Zero-Boy."),
    (13.5, "Until tonight,"),
    (14.5, "when a blindfolded coach handed me a rusted ball and said,"),
    (17.6, "Kick."),
    (20.0, "I swung once—"),
    (21.1, "and my number didn't go up."),
    (23.1, "It dropped to negative one million."),
]
# Which LINES were spoken in each stretch of the voice file (make.py --listen prints the stretches)
MIN_GAP = 0.25
RUNS = [[0, 1], [2], [3], [4], [5, 6], [7], [8, 9], [10]]
LOUDER = {7: 1.2}  # "Kick."

HUSS = [19.25]  # one quick "huss huss huss", on the kick
CUT = None
SILENCE = (22.2, 22.7)  # the music stops here, just before the number drops


def sounds():
    """(sound, time, loudness). The sounds are in tools/sfx.py."""
    yield whistle(), 0.05, 0.35
    yield kick_thud(0.8), 2.95, 0.8  # a kid kicks, and the number climbs
    yield whoosh(0.7, 600, 5000), 2.98, 0.4
    yield spin(0.8), 3.0, 0.25
    yield ding(), 3.9, 0.4
    yield kick_thud(0.9), 5.05, 0.8  # 300
    yield whoosh(0.8, 500, 6000), 5.08, 0.45
    yield spin(0.7), 5.1, 0.25
    yield ding(), 5.95, 0.35
    yield zap(0.8), 6.65, 0.5  # Mbayype
    yield sonic_boom(), 6.7, 0.45
    yield kick_thud(0.35), 8.35, 0.6  # my weak kick
    yield bonk(), 8.75, 0.9
    yield kick_thud(0.3), 9.85, 0.45  # and when I was five
    yield bonk(), 10.2, 0.7
    yield sad(), 10.35, 0.35
    yield crowd_laugh(2.0), 11.2, 0.9
    yield whoosh(1.2, 200, 1500), 13.2, 0.35  # night
    yield gym_thud(), 17.45, 0.45  # "Kick."
    yield kick_thud(1.4), 19.25, 1.0
    yield whoosh(0.4, 400, 5000), 19.27, 0.5
    yield gym_thud(), 19.55, 1.0  # the wall
    yield bonk(), 21.7, 0.6  # 0m rattles
    yield riser(1.1), 21.6, 0.5
    yield bass_drop(), 22.7, 1.1
    yield spin(2.0, down=True), 22.7, 0.4
    yield sonic_boom(), 24.7, 0.9  # -1,000,000m
    yield bass_drop(), 24.72, 0.9


# ---------------------------------------------------------------- words on screen
CAPITALS = []
EXTRA_WORDS = []
TAGS = {}
BANNER = (("Play Power Kick", "on Roblox"), 25.2, 27.5)
