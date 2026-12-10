"""The edit of videos/series_ep2_silhouette.luau: voice, sounds, subtitles. tools/make.py reads it.
Power Kick series, episode 2. Every time here is in seconds in the video."""
from sfx import (beat, bonk, bass_drop, crowd_laugh, crowd_roar, ding, glitch, gym_thud, heaven,
                 kick_thud, power_up, riser, rip, sad, sonic_boom, sting, whistle, whoosh, zap)
from sfx import cash, crack, rumble, ticks

VOICE = "r2_vo.mp3"
MUSIC = "town_music.mp3"
# Where each line starts. Write the words exactly as the voice says them.
LINES = [
    (0.15, "In this town, nobody has ever seen a silhouette shake past three seconds."),
    (3.75, "With my glitched golden ball equipped, my VIP rival laughed at my single rebirth."),
    (8.35, "I nailed the green shot bar and blasted the ball straight into the goat zone."),
    (12.5, "The catch silhouette grew huge, shaking for ten full seconds and cracking the stadium floor."),
    (18.4, "Cyan light exploded out of the cracks as the goat entrance began."),
    (21.95, "Follow for the finale to see who walked out."),
]
# Which LINES were spoken in each stretch of the voice file (make.py --listen prints the stretches)
MIN_GAP = 0.25
RUNS = [[0], [1], [2], [3], [4], [5]]
LOUDER = {}
# What the Mac's transcriber misheard: (heard, really said)
HEARD = [('And, ah,', 'and')]

HUSS = []
CUT = None
SILENCE = (23.95, 24.38)  # the music stops here, just before the big moment


def sounds():
    """(sound, time, loudness). The sounds are in tools/sfx.py."""
    yield gym_thud(), 0, 0.8
    yield rumble(2.8), 0, 0.8
    yield ticks(2.8, 3), 0, 0.5
    yield gym_thud(), 1.1, 0.8
    yield ding(), 2.8, 0.7
    yield crowd_roar(0.9), 2.8, 0.6
    yield glitch(0.4), 3.75, 0.5
    yield power_up(1.0), 3.95, 0.5
    yield crowd_laugh(2.2), 5.6, 0.8
    yield bonk(), 6.65, 0.3
    yield ding(), 9.2, 0.9
    yield kick_thud(1.3), 9.2, 1.0
    yield whoosh(0.8, 400, 6000), 9.23, 0.6
    yield whoosh(0.35, 500, 6000), 9.75, 0.55
    yield whoosh(0.35, 500, 6000), 10.16, 0.55
    yield whoosh(0.35, 500, 6000), 10.57, 0.55
    yield whoosh(0.35, 500, 6000), 10.98, 0.55
    yield sonic_boom(), 11.39, 0.6
    yield gym_thud(), 12.31, 0.9
    yield gym_thud(), 12.35, 0.8
    yield rumble(1.8), 12.35, 0.8
    yield gym_thud(), 13.0, 0.8
    yield gym_thud(), 13.6, 0.8
    yield rumble(2.6), 14.15, 1.0
    yield ticks(2.4, 8), 14.15, 0.5
    yield rumble(1.6), 16.7, 1.0
    yield crack(), 16.8, 1.0
    yield gym_thud(), 16.8, 1.0
    yield zap(0.7), 18.55, 0.7
    yield sonic_boom(), 18.55, 0.7
    yield heaven(2.4), 18.6, 0.5
    yield crowd_roar(2.6), 18.7, 0.7
    yield bass_drop(), 20.0, 1.0
    yield zap(0.5), 20.4, 0.4
    yield gym_thud(), 22.2, 0.7
    yield gym_thud(), 22.75, 0.75
    yield riser(1.2), 23.15, 0.6
    yield gym_thud(), 23.3, 0.85
    yield bass_drop(), 24.42, 1.0


# ---------------------------------------------------------------- words on screen
CAPITALS = []
EXTRA_WORDS = []
YELLOW = ['three seconds', 'glitched golden ball', 'shot bar', 'ten full seconds', 'finale', 'stadium floor', 'single rebirth']  # key words shown in yellow
CYAN = ['goat zone', 'the goat', 'goat', 'cyan silhouette', 'cyan light', 'cyan', 'silhouette']  # and in the GOAT Zone's cyan
TAGS = {}
BLACK = (24.4, 26.4)  # cut to black; the words and the banner still show
BANNER = (("Play Power Kick", "on Roblox"), 24.6, 26.4)
