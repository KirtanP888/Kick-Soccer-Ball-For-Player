"""The edit of videos/series_ep1_outcast.luau: voice, sounds, subtitles. tools/make.py reads it.
Power Kick series, episode 1. Every time here is in seconds in the video."""
from sfx import (beat, bonk, bass_drop, crowd_laugh, crowd_roar, ding, glitch, gym_thud, heaven,
                 kick_thud, power_up, riser, rip, sad, sonic_boom, sting, whistle, whoosh, zap)
from sfx import cash, crack, rumble, ticks

VOICE = "r1_vo.mp3"
MUSIC = "town_music.mp3"
# Where each line starts. Write the words exactly as the voice says them.
LINES = [
    (0.15, "In this town, the rebirth title over your head decides who you can talk to."),
    (3.9, "Everyone has legend or the goat,"),
    (6.05, "while mine still says rookie."),
    (7.85, "My VIP rival pulled Odegoat in the mythic zone and laughed right in my face."),
    (12.65, "While he flexed in the lobby, I spent all night grinding penalties on the training ground. Working"),
    (19.2, "by morning, I bought my first rebirth and unlocked a glitched golden ball."),
    (23.95, "Follow for part two to see what it does."),
]
# Which LINES were spoken in each stretch of the voice file (make.py --listen prints the stretches)
MIN_GAP = 0.25
RUNS = [[0], [1], [2], [3], [4], [5], [6]]
LOUDER = {}
# What the Mac's transcriber misheard: (heard, really said)
HEARD = [('Odigoat', 'Odegoat')]

HUSS = [17.4, 18.3]
CUT = None
SILENCE = (25.75, 26.18)  # the music stops here, just before the big moment


def sounds():
    """(sound, time, loudness). The sounds are in tools/sfx.py."""
    yield gym_thud(), 2.1, 0.4
    yield sad(), 2.6, 0.5
    yield ding(), 4.15, 0.6
    yield heaven(1.2), 5.0, 0.45
    yield bonk(), 6.85, 0.5
    yield sad(), 6.95, 0.4
    yield gym_thud(), 7.75, 0.8
    yield rumble(1.1), 7.75, 0.8
    yield gym_thud(), 8.25, 0.8
    yield crack(), 8.25, 0.9
    yield sting(1.4), 8.9, 0.5
    yield crowd_roar(1.6), 8.9, 0.7
    yield whoosh(0.6, 2500, 400), 8.95, 0.5
    yield cash(), 9.4, 0.5
    yield crowd_laugh(2.0), 10.4, 0.8
    yield beat(1.4), 12.5, 0.6
    yield cash(), 12.7, 0.5
    yield cash(), 13.3, 0.5
    yield kick_thud(1.2), 14.5, 0.9
    yield whoosh(0.6, 400, 4000), 14.53, 0.4
    yield kick_thud(1.2), 15.8, 0.9
    yield kick_thud(1.2), 17.4, 0.9
    yield rip(0.4), 17.4, 0.45
    yield kick_thud(1.2), 17.62, 0.9
    yield rip(0.4), 17.62, 0.45
    yield kick_thud(1.2), 17.84, 0.9
    yield rip(0.4), 17.84, 0.45
    yield kick_thud(1.2), 18.3, 0.9
    yield rip(0.4), 18.3, 0.45
    yield kick_thud(1.2), 18.52, 0.9
    yield rip(0.4), 18.52, 0.45
    yield kick_thud(1.2), 18.74, 0.9
    yield rip(0.4), 18.74, 0.45
    yield riser(0.9), 19.1, 0.4
    yield cash(), 20.0, 0.6
    yield power_up(1.2), 20.05, 0.8
    yield sonic_boom(), 20.05, 0.4
    yield whoosh(1.0, 3000, 300), 21.5, 0.4
    yield gym_thud(), 22.65, 1.0
    yield crack(), 22.65, 0.5
    yield glitch(0.4), 22.7, 0.6
    yield glitch(0.3), 24.25, 0.4
    yield riser(1.2), 24.95, 0.6
    yield glitch(0.6), 25.5, 0.5
    yield bass_drop(), 26.22, 1.0


# ---------------------------------------------------------------- words on screen
CAPITALS = []
EXTRA_WORDS = []
YELLOW = ['rebirth title', 'legend', 'rookie', 'odegoat', 'mythic zone', 'training ground', 'first rebirth', 'glitched golden ball', 'part two']  # key words shown in yellow
CYAN = ['goat zone', 'the goat', 'goat', 'cyan silhouette', 'cyan light', 'cyan', 'silhouette']  # and in the GOAT Zone's cyan
TAGS = {}
BLACK = (26.2, 28.2)  # cut to black; the words and the banner still show
BANNER = (("Play Power Kick", "on Roblox"), 26.4, 28.2)
