"""The edit of videos/short2_trade_mistake.luau: voice, sounds, subtitles. tools/make.py reads it.
Power Kick short 2. Every time here is in seconds in the video."""
from sfx import (beat, bonk, bass_drop, crowd_laugh, crowd_roar, ding, glitch, gym_thud, heaven,
                 kick_thud, power_up, riser, rip, sad, sonic_boom, sting, whistle, whoosh, zap)
from sfx import cash, crack, rumble, ticks

VOICE = "s2_vo.mp3"
MUSIC = "town_music.mp3"
# Where each line starts. Write the words exactly as the voice says them.
LINES = [
    (0.15, "In this town, one bad trade ruins your whole life."),
    (3.05, "Everyone is trading icons for huge cash multipliers,"),
    (6.15, "while I misclicked and traded my best epic for a common who earns two coins an hour."),
    (10.95, "My little brother, with the goat title over his head, charges me rent just to stand near him."),
    (15.75, "Tomorrow is the cash tournament."),
    (17.85, "So I ground free kicks all night, working."),
    (21.8, "I popped a luck potion, hit the green bar, and cracked a cyan silhouette."),
    (26.75, "Follow to see who I pulled."),
]
# Which LINES were spoken in each stretch of the voice file (make.py --listen prints the stretches)
MIN_GAP = 0.25
RUNS = [[0], [1], [2], [3], [4], [5], [6], [7]]
LOUDER = {}
# What the Mac's transcriber misheard: (heard, really said)
HEARD = [('miss clicked', 'misclicked')]

HUSS = [20.0, 20.9]
CUT = None
SILENCE = (28.05, 28.48)  # the music stops here, just before the big moment


def sounds():
    """(sound, time, loudness). The sounds are in tools/sfx.py."""
    yield ding(), 1.2, 0.7
    yield bonk(), 1.3, 0.6
    yield sting(1.6), 1.4, 0.5
    yield heaven(1.6), 3.0, 0.35
    yield cash(), 3.2, 0.6
    yield cash(), 4.25, 0.8
    yield cash(), 4.65, 0.8
    yield cash(), 5.3, 0.5
    yield bonk(), 6.55, 0.7
    yield glitch(0.3), 6.55, 0.5
    yield sad(), 7.3, 0.4
    yield bonk(), 8.15, 0.5
    yield ding(), 9.4, 0.3
    yield ding(), 10.1, 0.3
    yield heaven(1.8), 10.9, 0.5
    yield cash(), 11.3, 0.4
    yield ticks(1.5), 13.35, 0.5
    yield cash(), 13.4, 0.6
    yield cash(), 14.1, 0.6
    yield crowd_laugh(1.0), 14.5, 0.5
    yield cash(), 14.8, 0.6
    yield crowd_roar(2.1), 15.7, 0.8
    yield whistle(), 15.7, 0.3
    yield zap(0.5), 16.3, 0.4
    yield cash(), 16.6, 0.6
    yield kick_thud(1.2), 18.3, 0.9
    yield whoosh(0.6, 400, 4000), 18.33, 0.4
    yield kick_thud(1.2), 19.6, 0.9
    yield kick_thud(1.2), 20.0, 0.9
    yield rip(0.4), 20.0, 0.45
    yield kick_thud(1.2), 20.22, 0.9
    yield rip(0.4), 20.22, 0.45
    yield kick_thud(1.2), 20.44, 0.9
    yield rip(0.4), 20.44, 0.45
    yield kick_thud(1.2), 20.9, 0.9
    yield rip(0.4), 20.9, 0.45
    yield kick_thud(1.2), 21.12, 0.9
    yield rip(0.4), 21.12, 0.45
    yield kick_thud(1.2), 21.34, 0.9
    yield rip(0.4), 21.34, 0.45
    yield bonk(), 22.55, 0.3
    yield zap(0.5), 22.6, 0.6
    yield power_up(1.0), 22.62, 0.8
    yield ding(), 24.45, 0.9
    yield kick_thud(1.3), 24.45, 1.0
    yield whoosh(0.8, 400, 6000), 24.48, 0.6
    yield gym_thud(), 24.9, 0.8
    yield rumble(3.6), 24.9, 0.8
    yield gym_thud(), 25.35, 0.8
    yield gym_thud(), 25.85, 0.8
    yield crack(), 25.85, 0.9
    yield riser(1.2), 27.25, 0.6
    yield bass_drop(), 28.52, 1.0


# ---------------------------------------------------------------- words on screen
CAPITALS = []
EXTRA_WORDS = []
YELLOW = ['trade', 'icons', 'cash multipliers', 'epic', 'common', 'luck potion', 'green bar', 'cash tournament', 'free kicks', 'rent']  # key words shown in yellow
CYAN = ['goat zone', 'the goat', 'goat', 'cyan silhouette', 'cyan light', 'cyan', 'silhouette']  # and in the GOAT Zone's cyan
TAGS = {}
BLACK = (28.5, 30.6)  # cut to black; the words and the banner still show
BANNER = (("Play Power Kick", "on Roblox"), 28.7, 30.6)
