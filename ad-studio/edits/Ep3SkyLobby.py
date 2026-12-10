"""The edit of videos/Ep3SkyLobby.luau: voice, sounds, subtitles. tools/make.py reads it.
Season 1, episode 3. Every time here is in seconds in the video."""
from sfx import (bass_drop, crowd_laugh, crowd_roar, fire, gym_thud, heaven,
                 kick_thud, sonic_boom, sting, void_suck, whoosh, zap)

VOICE = "ep3_vo.mp3"
MUSIC = "town_music.mp3"
# Where each line starts. Write the words exactly as the voice says them.
LINES = [
    (0.15, "In this town, everyone thinks the map ends at the ocean."),
    (2.95, "Last night, my black-hole kick launched me straight through the clouds into a secret stadium in the sky."),
    (7.75, "Up here, legends like Pessi are treated like starter trash."),
    (10.85, "A ten-foot giant kicked a flaming meteor ball across the clouds— then froze, pointed"),
    (15.95, "at my black cleats, and whispered,"),
    (18.2, "How did a zero-meter get up here?"),
]
# Which LINES were spoken in each stretch of the voice file (make.py --listen prints the stretches)
MIN_GAP = 0.25
RUNS = [[0], [1], [2], [3], [4], [5]]
LOUDER = {}
# What the Mac's transcriber misheard: (heard, really said)
HEARD = [('Pesi', 'Pessi'), ('black hole', 'black-hole'), ('10 foot', 'ten-foot'), ('0 meter', 'zero-meter')]

HUSS = []
CUT = None
SILENCE = (17.3, 17.75)  # the music stops here, just before the big moment


def sounds():
    """(sound, time, loudness). The sounds are in tools/sfx.py."""
    yield whoosh(1.2, 200, 1200), 0.05, 0.3  # the sea
    yield void_suck(0.8), 2.8, 0.5
    yield bass_drop(), 3.5, 0.8  # launched
    yield sonic_boom(), 3.52, 0.5
    yield whoosh(1.5, 400, 6000), 4.2, 0.5  # through the clouds
    yield heaven(2.2), 5.9, 0.45  # the stadium
    yield crowd_roar(1.9), 6.2, 0.5
    yield whoosh(0.35, 900, 3000), 7.9, 0.25  # sweep, sweep
    yield whoosh(0.35, 900, 3000), 8.6, 0.25
    yield crowd_laugh(1.8), 8.9, 0.7
    yield gym_thud(), 11.7, 0.5
    yield kick_thud(1.5), 11.95, 1.0  # the giant's kick
    yield sonic_boom(), 11.97, 0.6
    yield fire(1.9), 12.0, 0.8
    yield bass_drop(), 14.15, 0.8  # he turns
    yield zap(1), 15.8, 0.45  # black cleats
    yield sting(), 17.75, 0.5  # horror
    yield gym_thud(), 20.2, 0.8
    yield sting(1.4), 20.2, 0.3


# ---------------------------------------------------------------- words on screen
CAPITALS = []
EXTRA_WORDS = []
YELLOW = ['black-hole', 'secret stadium', 'ten-foot giant', 'zero-meter']  # key words shown in yellow
TAGS = {"Pessi": [[8.2, 611, 640], [9.5, 615, 610], [10.7, 611, 595]]}
BANNER = (("Play Power Kick", "on Roblox"), 21.0, 23.4)
