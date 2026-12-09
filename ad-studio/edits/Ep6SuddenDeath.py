"""The edit of videos/Ep6SuddenDeath.luau: voice, sounds, subtitles. tools/make.py reads it.
Season 1, episode 6. Every time here is in seconds in the video."""
from sfx import (bass_drop, crowd_roar, ding, glitch, gym_thud, heaven,
                 kick_thud, rip, riser, sonic_boom, spin, whoosh, zap)

VOICE = "ep6_vo.mp3"
MUSIC = "town_music.mp3"
# Where each line starts. Write the words exactly as the voice says them.
LINES = [
    (0.15, "In this town, my little sister was always the prodigy who unlocked Pessi first."),
    (3.85, "Seeing her on the sky stadium throne made everything click."),
    (6.75, "She challenged me to a one kick sudden death match for the crown."),
    (9.9, "She kicked first, and her ball orbited the entire planet before slamming back down at one million"),
    (15.2, "meters."),
    (16.0, "Then I stepped up to the spot and saw my floating distance meter glitching out."),
]
# Which LINES were spoken in each stretch of the voice file (make.py --listen prints the stretches)
MIN_GAP = 0.25
RUNS = [[0], [1], [2], [3], [4], [5]]
LOUDER = {}
# What the Mac's transcriber misheard: (heard, really said)
HEARD = [('Pesie', 'Pessi')]

HUSS = []
CUT = None
SILENCE = (17.5, 17.9)  # the music stops here, just before the big moment


def sounds():
    """(sound, time, loudness). The sounds are in tools/sfx.py."""
    yield ding(), 0.8, 0.3
    yield whoosh(0.7, 500, 7000), 2.05, 0.5  # Pessi
    yield zap(0.5), 2.1, 0.35
    yield gym_thud(), 2.9, 0.9
    yield riser(1.6), 3.9, 0.3
    yield ding(), 5.5, 0.6  # click
    yield zap(0.5), 8.1, 0.6  # lightning behind her
    yield sonic_boom(), 8.1, 0.4
    yield zap(0.5), 8.5, 0.5
    yield kick_thud(1.4), 10.3, 1.0  # she kicks
    yield sonic_boom(), 10.32, 0.5
    yield whoosh(0.9, 400, 7000), 10.33, 0.6
    yield whoosh(1.9, 150, 1600), 11.2, 0.6  # round the planet
    yield heaven(2.0), 11.2, 0.25
    yield whoosh(0.5, 6000, 500), 13.35, 0.6  # falling
    yield kick_thud(1.6), 13.85, 1.1  # slam
    yield bass_drop(), 13.87, 0.9
    yield rip(0.8), 13.87, 0.6
    yield spin(0.6), 13.95, 0.3
    yield ding(), 14.6, 0.5
    yield crowd_roar(1.6), 14.4, 0.6
    yield glitch(0.5), 17.9, 0.6  # the meter breaks
    yield zap(1.0), 17.95, 0.35
    yield glitch(0.45), 19.0, 0.5
    yield bass_drop(), 19.4, 0.7
    yield glitch(0.35), 20.5, 0.4


# ---------------------------------------------------------------- words on screen
CAPITALS = []
EXTRA_WORDS = []
YELLOW = ['Pessi', 'sudden death', 'one million meters', 'glitching']  # key words shown in yellow
TAGS = {}
BANNER = (("Play Power Kick", "on Roblox"), 20.1, 22.6)
