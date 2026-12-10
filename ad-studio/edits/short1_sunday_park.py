"""The edit of videos/short1_sunday_park.luau: voice, sounds, subtitles. tools/make.py reads it.
Power Kick short 1. Every time here is in seconds in the video."""
from sfx import (beat, bonk, bass_drop, crowd_laugh, crowd_roar, ding, glitch, gym_thud, heaven,
                 kick_thud, power_up, riser, rip, sad, sonic_boom, sting, whistle, whoosh, zap)
from sfx import cash, crack, rumble, ticks

VOICE = "s1_vo.mp3"
MUSIC = "town_music.mp3"
# Where each line starts. Write the words exactly as the voice says them.
LINES = [
    (0.15, "In this town, your kick zone decides if you eat steak or dirt."),
    (3.75, "Everyone nails the green bar and pulls mythics, while I miss every time and pull commons in Sunday Park."),
    (8.95, "Even the class clown flexes Odegoat while I earn $5 a minute."),
    (12.7, "Today is the ranked draft, and everyone is laughing."),
    (15.75, "So I spent"),
    (16.6, "all night grinding penalties."),
    (18.5, "Working."),
    (21.05, "I upgraded power,"),
    (22.25, "hit the green bar, and landed in the goat zone."),
    (25.2, "Follow to see which goat walked out."),
]
# Which LINES were spoken in each stretch of the voice file (make.py --listen prints the stretches)
MIN_GAP = 0.25
RUNS = [[0], [1], [2], [3], [4], [5], [6], [7], [8], [9]]
LOUDER = {}
# What the Mac's transcriber misheard: (heard, really said)
HEARD = [('Odogote', 'Odegoat')]

HUSS = [19.15, 20.05]
CUT = None
SILENCE = (26.98, 27.48)  # the music stops here, just before the big moment


def sounds():
    """(sound, time, loudness). The sounds are in tools/sfx.py."""
    yield heaven(2.0), 0.1, 0.35
    yield ding(), 2.0, 0.5
    yield sad(), 2.7, 0.5
    yield ding(), 4.55, 0.9
    yield kick_thud(1.3), 4.55, 1.0
    yield whoosh(0.8, 400, 6000), 4.58, 0.6
    yield power_up(0.8), 5.0, 0.6
    yield crowd_roar(1.2), 5.0, 0.5
    yield bonk(), 6.65, 0.6
    yield sad(), 6.77, 0.45
    yield bonk(), 7.35, 0.5
    yield beat(1.9), 8.95, 0.4
    yield cash(), 9.0, 0.6
    yield cash(), 9.6, 0.5
    yield cash(), 10.2, 0.5
    yield sad(), 11.2, 0.5
    yield ding(), 11.6, 0.4
    yield crowd_roar(1.6), 12.6, 0.5
    yield whistle(), 12.65, 0.35
    yield crowd_laugh(2.0), 14.0, 0.8
    yield kick_thud(1.2), 16.25, 0.9
    yield whoosh(0.6, 400, 4000), 16.28, 0.4
    yield kick_thud(1.2), 17.55, 0.9
    yield kick_thud(1.2), 19.15, 0.9
    yield rip(0.4), 19.15, 0.45
    yield kick_thud(1.2), 19.37, 0.9
    yield rip(0.4), 19.37, 0.45
    yield kick_thud(1.2), 19.59, 0.9
    yield rip(0.4), 19.59, 0.45
    yield kick_thud(1.2), 20.05, 0.9
    yield rip(0.4), 20.05, 0.45
    yield kick_thud(1.2), 20.27, 0.9
    yield rip(0.4), 20.27, 0.45
    yield kick_thud(1.2), 20.49, 0.9
    yield rip(0.4), 20.49, 0.45
    yield power_up(0.9), 21.3, 0.7
    yield ding(), 21.4, 0.5
    yield ding(), 22.9, 0.9
    yield kick_thud(1.3), 22.9, 1.0
    yield whoosh(0.8, 400, 6000), 22.93, 0.6
    yield whoosh(0.35, 500, 6000), 23.4, 0.55
    yield whoosh(0.35, 500, 6000), 23.75, 0.55
    yield whoosh(0.35, 500, 6000), 24.09, 0.55
    yield sonic_boom(), 24.44, 0.6
    yield gym_thud(), 25.06, 0.9
    yield gym_thud(), 25.1, 0.8
    yield rumble(2.4), 25.1, 0.8
    yield gym_thud(), 25.7, 0.8
    yield riser(1.2), 26.25, 0.6
    yield gym_thud(), 26.35, 0.8
    yield crack(), 26.8, 0.9
    yield bass_drop(), 27.52, 1.0


# ---------------------------------------------------------------- words on screen
CAPITALS = []
EXTRA_WORDS = []
YELLOW = ['sunday park', 'odegoat', 'green bar', 'mythics', 'commons', 'ranked draft', 'power', 'steak', 'dirt']  # key words shown in yellow
CYAN = ['goat zone', 'the goat', 'goat', 'cyan silhouette', 'cyan light', 'cyan', 'silhouette']  # and in the GOAT Zone's cyan
TAGS = {}
BLACK = (27.5, 29.6)  # cut to black; the words and the banner still show
BANNER = (("Play Power Kick", "on Roblox"), 27.7, 29.6)
