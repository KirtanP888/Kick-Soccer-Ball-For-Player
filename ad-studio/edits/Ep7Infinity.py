"""The edit of videos/Ep7Infinity.luau: voice, sounds, subtitles. tools/make.py reads it.
Season 1, episode 7. Every time here is in seconds in the video."""
from sfx import (bass_drop, crowd_laugh, glitch, heaven, kick_thud,
                 power_up, rip, sonic_boom, spin, whoosh, zap)

VOICE = "ep7_vo.mp3"
MUSIC = "town_music.mp3"
# Where each line starts. Write the words exactly as the voice says them.
LINES = [
    (0.15, "In this town, a glitching distance meter means your kick is about to break the game."),
    (4.1, "As my sister laughed from the sky throne, I combined my negative shadow aura with my golden boots."),
    (9.0, "When I kicked, the ball didn't just fly past hers."),
    (11.8, "It tore straight through the sky barrier into deep space."),
    (15.2, "The floating"),
    (15.95, "numbers over my head spun so fast, they broke and turned into a glowing infinity symbol."),
]
# Which LINES were spoken in each stretch of the voice file (make.py --listen prints the stretches)
MIN_GAP = 0.25
RUNS = [[0], [1], [2], [3], [4], [5]]
LOUDER = {}
# What the Mac's transcriber misheard: (heard, really said)
HEARD = []

HUSS = []
CUT = None
SILENCE = (18.8, 19.25)  # the music stops here, just before the big moment


def sounds():
    """(sound, time, loudness). The sounds are in tools/sfx.py."""
    yield glitch(0.4), 0.1, 0.45
    yield zap(1.2), 0.5, 0.2
    yield glitch(0.6), 2.7, 0.55
    yield bass_drop(), 2.75, 0.5
    yield crowd_laugh(1.8), 4.0, 0.6  # she laughs
    yield zap(1.5), 6.4, 0.6  # shadow
    yield sonic_boom(), 6.4, 0.35
    yield power_up(1.4), 6.5, 0.4
    yield bass_drop(), 7.85, 0.9  # and gold
    yield sonic_boom(), 7.87, 0.5
    yield spin(1.0), 7.95, 0.2
    yield kick_thud(1.7), 9.4, 1.1  # the kick
    yield sonic_boom(), 9.42, 0.9
    yield bass_drop(), 9.43, 0.7
    yield whoosh(1.6, 400, 8000), 9.45, 0.6
    yield whoosh(1.2, 300, 5000), 11.7, 0.5
    yield rip(1.0), 12.9, 0.9  # through the barrier
    yield sonic_boom(), 12.9, 1.0
    yield heaven(2.2), 13.6, 0.35  # space
    yield whoosh(1.3, 150, 1500), 13.7, 0.5
    yield spin(1.3), 15.2, 0.35  # the numbers race
    yield spin(1.3), 16.5, 0.4
    yield glitch(0.7), 17.8, 0.6
    yield glitch(0.6), 18.5, 0.5
    yield bass_drop(), 19.25, 1.1  # infinity
    yield sonic_boom(), 19.27, 0.6
    yield heaven(2.4), 19.3, 0.5


# ---------------------------------------------------------------- words on screen
CAPITALS = []
EXTRA_WORDS = []
YELLOW = ['break the game', 'shadow aura', 'golden boots', 'deep space', 'infinity symbol']  # key words shown in yellow
TAGS = {}
BANNER = (("Play Power Kick", "on Roblox"), 21.2, 23.6)
