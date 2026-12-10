"""The edit of videos/short3_broken_shotbar.luau: voice, sounds, subtitles. tools/make.py reads it.
Power Kick short 3. Every time here is in seconds in the video."""
from sfx import (beat, bonk, bass_drop, crowd_laugh, crowd_roar, ding, glitch, gym_thud, heaven,
                 kick_thud, power_up, riser, rip, sad, sonic_boom, sting, whistle, whoosh, zap)
from sfx import cash, crack, rumble, ticks

VOICE = "s3_vo.mp3"
MUSIC = "town_music.mp3"
# Where each line starts. Write the words exactly as the voice says them.
LINES = [
    (0.15, "In this town, missing the green shot bar makes you an outcast."),
    (3.2, "My best friend pulls icons every kick while my broken needle moves triple speed and pulls commons."),
    (8.5, "Even a zero rebirth kid beat me in ranked."),
    (10.95, "On championship day, everyone watched me choke again"),
    (13.85, "after practicing all night on the training ground,"),
    (16.0, "working."),
    (18.8, "I missed the green bar,"),
    (20.1, "clipped the crossbar,"),
    (21.25, "and bounced straight into the goat zone."),
    (23.55, "Follow to see if the bounce counted."),
]
# Which LINES were spoken in each stretch of the voice file (make.py --listen prints the stretches)
MIN_GAP = 0.15
RUNS = [[0], [1], [2], [3], [4], [5], [6], [7], [8], [9]]
LOUDER = {}
# What the Mac's transcriber misheard: (heard, really said)
HEARD = [('0 rebirth', 'zero rebirth'), ('and ranked.', 'in ranked.'), ('training. Groundworking.', 'training ground, working.'), ('I miss the green bar. Clip', 'I missed the green bar, clipped')]

HUSS = [16.95, 17.85]
CUT = None
SILENCE = (25.1, 25.53)  # the music stops here, just before the big moment


def sounds():
    """(sound, time, loudness). The sounds are in tools/sfx.py."""
    yield ticks(1.3), 0.05, 0.4
    yield bonk(), 1.35, 0.6
    yield sad(), 1.47, 0.45
    yield crowd_laugh(1.4), 1.7, 0.6
    yield ding(), 3.8, 0.9
    yield kick_thud(1.3), 3.8, 1.0
    yield whoosh(0.8, 400, 6000), 3.83, 0.6
    yield heaven(1.2), 4.2, 0.4
    yield crowd_roar(1.0), 4.2, 0.5
    yield power_up(0.7), 4.5, 0.5
    yield ticks(1.6, 14), 5.3, 0.7
    yield glitch(0.5), 5.5, 0.4
    yield bonk(), 6.9, 0.6
    yield sad(), 7.02, 0.45
    yield bonk(), 7.65, 0.5
    yield ding(), 8.5, 0.4
    yield crowd_laugh(1.6), 9.2, 0.6
    yield crowd_roar(1.8), 10.85, 0.8
    yield whistle(), 10.9, 0.3
    yield gym_thud(), 13.0, 1.0
    yield crowd_laugh(1.0), 13.05, 0.7
    yield kick_thud(1.2), 14.35, 0.9
    yield whoosh(0.6, 400, 4000), 14.38, 0.4
    yield kick_thud(1.2), 15.65, 0.9
    yield kick_thud(1.2), 16.95, 0.9
    yield rip(0.4), 16.95, 0.45
    yield kick_thud(1.2), 17.17, 0.9
    yield rip(0.4), 17.17, 0.45
    yield kick_thud(1.2), 17.39, 0.9
    yield rip(0.4), 17.39, 0.45
    yield kick_thud(1.2), 17.85, 0.9
    yield rip(0.4), 17.85, 0.45
    yield kick_thud(1.2), 18.07, 0.9
    yield rip(0.4), 18.07, 0.45
    yield kick_thud(1.2), 18.29, 0.9
    yield rip(0.4), 18.29, 0.45
    yield ticks(0.8, 12), 18.65, 0.5
    yield bonk(), 19.45, 0.6
    yield kick_thud(1.2), 19.45, 0.9
    yield sad(), 19.57, 0.45
    yield bonk(), 20.4, 1.0
    yield ding(), 20.4, 0.8
    yield whoosh(0.7, 400, 6000), 20.42, 0.5
    yield whoosh(0.35, 500, 6000), 21.2, 0.55
    yield whoosh(0.35, 500, 6000), 21.62, 0.55
    yield whoosh(0.35, 500, 6000), 22.03, 0.55
    yield sonic_boom(), 22.45, 0.6
    yield gym_thud(), 23.36, 0.9
    yield gym_thud(), 23.7, 0.9
    yield gym_thud(), 24.3, 0.7
    yield riser(1.2), 24.3, 0.6
    yield gym_thud(), 24.4, 0.8
    yield rumble(1.1), 24.4, 0.8
    yield gym_thud(), 25.0, 0.8
    yield crack(), 25.0, 0.9
    yield bass_drop(), 25.57, 1.0


# ---------------------------------------------------------------- words on screen
CAPITALS = []
EXTRA_WORDS = []
YELLOW = ['shot bar', 'outcast', 'icons', 'triple speed', 'commons', 'zero rebirth', 'ranked', 'championship day', 'training ground', 'green bar', 'crossbar']  # key words shown in yellow
CYAN = ['goat zone', 'the goat', 'goat', 'cyan silhouette', 'cyan light', 'cyan', 'silhouette']  # and in the GOAT Zone's cyan
TAGS = {}
BLACK = (25.55, 27.6)  # cut to black; the words and the banner still show
BANNER = (("Play Power Kick", "on Roblox"), 25.75, 27.6)
