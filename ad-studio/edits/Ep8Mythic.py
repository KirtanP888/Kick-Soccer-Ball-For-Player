"""The edit of videos/Ep8Mythic.luau: voice, sounds, subtitles. tools/make.py reads it.
Season 1, episode 8. Every time here is in seconds in the video."""
from sfx import (bass_drop, crowd_roar, ding, gym_thud, heaven, kick_thud,
                 power_up, sad, sonic_boom, spin, whistle, whoosh, zap)

VOICE = "ep8_vo.mp3"
MUSIC = "town_music.mp3"
# Where each line starts. Write the words exactly as the voice says them.
LINES = [
    (0.15, "In this town, nobody had ever reached infinity meters until today."),
    (3.5, "As the infinity symbol locked over my head, a blinding rainbow aura erupted and transformed my avatar into the rarest mythic legend in the game."),
    (11.4, "Even my little sister dropped to her knees in shock."),
    (14.0, "Now, everyone wants to know how to unlock"),
    (15.65, "it."),
    (16.4, "Follow along for season two, or jump in right now, and see how far you can kick."),
]
# Which LINES were spoken in each stretch of the voice file (make.py --listen prints the stretches)
MIN_GAP = 0.25
RUNS = [[0], [1], [2], [3], [4], [5]]
LOUDER = {}
# What the Mac's transcriber misheard: (heard, really said)
HEARD = []

HUSS = []
CUT = None
SILENCE = (5.1, 5.55)  # the music stops here, just before the big moment


def sounds():
    """(sound, time, loudness). The sounds are in tools/sfx.py."""
    yield heaven(2.4), 0.1, 0.4
    yield crowd_roar(3.2), 0.1, 0.5
    yield gym_thud(), 4.3, 0.9  # it locks
    yield ding(), 4.32, 0.5
    yield bass_drop(), 5.6, 1.1  # the aura
    yield sonic_boom(), 5.62, 0.8
    yield zap(2.2), 5.7, 0.5
    yield power_up(1.6), 6.0, 0.4
    yield bass_drop(), 8.25, 0.8  # the legend
    yield heaven(2.4), 8.3, 0.45
    yield gym_thud(), 9.05, 1.0
    yield sonic_boom(), 9.05, 0.7
    yield zap(2.0), 9.2, 0.35
    yield gym_thud(), 12.45, 0.9  # her knees
    yield sad(), 12.5, 0.3
    yield crowd_roar(2.6), 13.8, 0.8
    yield whistle(), 16.3, 0.3
    yield kick_thud(1.5), 18.15, 1.0  # the last kick
    yield sonic_boom(), 18.17, 0.6
    yield whoosh(1.8, 400, 7000), 18.2, 0.5
    yield spin(1.9), 18.6, 0.3
    yield spin(1.9), 20.5, 0.25
    yield crowd_roar(3.6), 19.2, 0.7
    yield ding(), 22.6, 0.5


# ---------------------------------------------------------------- words on screen
CAPITALS = []
EXTRA_WORDS = []
YELLOW = ['infinity', 'rainbow aura', 'mythic legend', 'season two', 'how far you can kick']  # key words shown in yellow
TAGS = {}
BANNER = (("Play Power Kick", "on Roblox"), 20.4, 23.0)
