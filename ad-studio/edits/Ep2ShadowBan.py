"""The edit of videos/Ep2ShadowBan.luau: voice, sounds, subtitles. tools/make.py reads it.
Season 1, episode 2. Every time here is in seconds in the video."""
from sfx import (bass_drop, bonk, crowd_laugh, crowd_roar, ding, gym_thud, kick_thud, rip, riser, sonic_boom, spin,
                 void_suck, whistle, whoosh, zap)

VOICE = "ep2_vo.mp3"
MUSIC = "town_music.mp3"
# Where each line starts. Write the words exactly as the voice says them.
LINES = [
    (0.15, "In this town,"),
    (1.0, "negative kick distance is strictly illegal."),
    (3.5, "When my meter hit negative one million,"),
    (5.6, "black lightning wrapped around my cleats."),
    (8.1, "Today at school,"),
    (9.1, "the richest kid— who just unlocked Penaldo— challenged me in front of the whole bleachers."),
    (13.9, "He blasted his ball six hundred meters."),
    (16.6, "Then I barely tapped mine with my toe..."),
    (19.0, "and my ball didn't fly forward."),
    (21.1, "It ripped a hole straight through the grass."),
]
# Which LINES were spoken in each stretch of the voice file (make.py --listen prints the stretches)
MIN_GAP = 0.25
RUNS = [[0, 1], [2, 3], [4, 5], [6], [7], [8], [9]]
LOUDER = {}

HUSS = []
CUT = None
SILENCE = (20.4, 21.0)  # the music stops here, just before the ground rips


def sounds():
    """(sound, time, loudness). The sounds are in tools/sfx.py."""
    yield whistle(), 0.05, 0.35
    yield bonk(), 1.95, 0.5  # -1,000,000m next to the sign
    yield spin(1.4, down=True), 3.5, 0.35
    yield bass_drop(), 4.9, 0.8
    yield sonic_boom(), 5.5, 0.6  # black lightning
    yield zap(2.2), 5.5, 0.6
    yield crowd_roar(6.0), 7.9, 0.8  # the bleachers
    yield whistle(), 8.0, 0.25
    yield whoosh(0.7, 500, 7000), 9.95, 0.5  # Penaldo
    yield ding(), 10.0, 0.35
    yield gym_thud(), 10.8, 0.9
    yield crowd_laugh(2.0), 11.7, 0.7
    yield crowd_roar(2.6), 13.8, 1.1
    yield kick_thud(1.3), 14.2, 1.0  # 600m
    yield sonic_boom(), 14.22, 0.5
    yield whoosh(1.1, 400, 7000), 14.25, 0.6
    yield spin(1.2), 14.25, 0.25
    yield ding(), 15.5, 0.45
    yield zap(1.2), 16.5, 0.3
    yield kick_thud(0.25), 17.75, 0.6  # the toe
    yield zap(0.4), 17.8, 0.5
    yield riser(1.6), 19.3, 0.5  # the ball trembles
    yield rip(1.4), 20.9, 0.9
    yield bass_drop(), 21.0, 1.1
    yield sonic_boom(), 21.0, 0.8
    yield void_suck(4.2), 21.0, 0.6
    for t in (23.8, 24.2, 24.7):  # the goal comes apart
        yield gym_thud(), t, 0.7
        yield rip(0.5), t, 0.5
    yield ding(), 25.7, 0.3  # banner


# ---------------------------------------------------------------- words on screen
CAPITALS = []
EXTRA_WORDS = []
TAGS = {}
BLACK = (25.2, 28.0)  # cut to black as the goal goes in; the words and the banner still show
BANNER = (("Play Power Kick", "on Roblox"), 25.7, 28.0)
