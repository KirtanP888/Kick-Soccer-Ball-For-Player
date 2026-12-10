"""The edit of videos/series_ep3_ranked_revenge.luau: voice, sounds, subtitles. tools/make.py reads it.
Power Kick series, episode 3. Every time here is in seconds in the video."""
from sfx import (beat, bonk, bass_drop, crowd_laugh, crowd_roar, ding, glitch, gym_thud, heaven,
                 kick_thud, power_up, riser, rip, sad, sonic_boom, sting, whistle, whoosh, zap)
from sfx import cash, crack, rumble, ticks

VOICE = "r3_vo.mp3"
MUSIC = "town_music.mp3"
# Where each line starts. Write the words exactly as the voice says them.
LINES = [
    (0.15, "In this town, pulling a goat changes the rules overnight."),
    (3.5, "As the cyan smoke cleared, my new goat parody legend, knee slid onto my squad, and skyrocketed my cash past the whole server."),
    (11.4, "I maxed every upgrade, earned the goat title over my head, and accepted my VIP rival's ranked challenge."),
    (17.8, "He scored with"),
    (18.95, "Odegoat."),
    (19.8, "Then my goat shattered the leaderboard at number one."),
    (22.65, "Jump into Power Kick right now, and test your shot bar."),
]
# Which LINES were spoken in each stretch of the voice file (make.py --listen prints the stretches)
MIN_GAP = 0.25
RUNS = [[0], [1], [2], [3], [4], [5], [6]]
LOUDER = {}
# What the Mac's transcriber misheard: (heard, really said)
HEARD = [('Oda Goat.', 'Odegoat.')]

HUSS = []
CUT = None
SILENCE = (19.52, 19.82)  # the music stops here, just before the big moment


def sounds():
    """(sound, time, loudness). The sounds are in tools/sfx.py."""
    yield heaven(2.4), 0.1, 0.45
    yield gym_thud(), 1.4, 0.4
    yield gym_thud(), 1.7, 0.4
    yield whoosh(1.4, 3000, 300), 3.4, 0.4
    yield bass_drop(), 5.15, 0.9
    yield crowd_roar(1.8), 5.15, 0.8
    yield gym_thud(), 5.95, 0.8
    yield whoosh(1.0, 2500, 400), 6.9, 0.6
    yield gym_thud(), 8.1, 0.8
    yield riser(1.6), 8.5, 0.5
    yield cash(), 8.5, 0.6
    yield cash(), 8.88, 0.6
    yield cash(), 9.26, 0.6
    yield cash(), 9.64, 0.6
    yield cash(), 10.02, 0.6
    yield ding(), 10.15, 0.8
    yield sonic_boom(), 10.15, 0.4
    yield cash(), 10.4, 0.6
    yield cash(), 10.78, 0.6
    yield ding(), 11.8, 0.7
    yield ding(), 12.1, 0.7
    yield power_up(0.9), 12.35, 0.6
    yield ding(), 12.4, 0.8
    yield heaven(1.4), 13.45, 0.5
    yield bass_drop(), 13.45, 0.5
    yield crowd_roar(2.6), 14.8, 0.5
    yield whistle(), 15.1, 0.4
    yield zap(0.6), 16.05, 0.7
    yield kick_thud(1.2), 18.15, 0.9
    yield ding(), 18.7, 0.4
    yield crowd_roar(0.9), 18.7, 0.7
    yield kick_thud(1.6), 20.15, 1.0
    yield sonic_boom(), 20.15, 0.8
    yield riser(0.8), 20.7, 0.4
    yield bass_drop(), 21.5, 0.8
    yield crowd_roar(2.0), 21.5, 0.8
    yield crack(), 21.55, 1.0
    yield crowd_roar(3.0), 22.5, 0.4
    yield ticks(1.3), 24.4, 0.5
    yield ding(), 25.75, 1.0
    yield cash(), 25.8, 0.6
    yield cash(), 26.4, 0.5


# ---------------------------------------------------------------- words on screen
CAPITALS = []
EXTRA_WORDS = []
YELLOW = ['cash', 'knee slid', 'every upgrade', 'ranked challenge', 'odegoat', 'leaderboard', 'number one', 'power kick', 'shot bar', 'squad']  # key words shown in yellow
CYAN = ['goat zone', 'the goat', 'goat', 'cyan silhouette', 'cyan light', 'cyan', 'silhouette']  # and in the GOAT Zone's cyan
TAGS = {}
BANNER = (("Play Power Kick", "on Roblox"), 22.8, 27.4)
