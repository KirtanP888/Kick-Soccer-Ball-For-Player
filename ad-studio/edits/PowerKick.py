"""The edit of videos/PowerKick.luau: voice, sounds, subtitles. tools/make.py reads it.
Every time here is in seconds in the video as filmed (39 s), before CUT is taken out."""
from sfx import (bass_drop, boing, bonk, crowd_laugh, crowd_roar, ding, gym_thud, kick_thud, power_up, riser,
                 sonic_boom, whistle, whoosh)

# ---------------------------------------------------------------- voice and music (files in out/in/)
VOICE = "rant_vo.mp3"
MUSIC = "town_music.mp3"
# Where each line starts. Write the words exactly as the voice says them.
LINES = [
    (0.15, "In this town,"),
    (1.0, "your life is decided by how far you can kick a soccer ball."),
    (4.1, "Everyone unlocks legendary players..."),
    (6.3, "except me."),
    (8.6, "Even my little sister kicks farther than I do."),
    (12.2, "Today is the town championship,"),
    (14.8, "and everyone is already laughing at me."),
    (18.3, "What they don't know is that while they've been out partying,"),
    (20.7, "I've been spending every night secretly training my power."),
    (23.5, "Working..."),
    (29.6, "As the ball kept flying,"),
    (31.0, "the rarest aura in the game finally appeared..."),
    (33.6, "GOAT."),
    (34.5, "Follow along to see who I unlocked,"),
    (36.45, "or try kicking it yourself."),
]
# The voice file is split wherever it is silent for MIN_GAP seconds. RUNS says which LINES were
# spoken in each stretch (python3 tools/make.py --listen <file> prints the stretches).
MIN_GAP = 0.25
RUNS = [[0, 1], [2], [3], [4], [5], [6], [7, 8], [9], [10, 11], [12], [13], [14]]
LOUDER = {12: 1.35}  # line: how much louder. GOAT lands on the bass drop

# ---------------------------------------------------------------- huss huss huss
KICKS = [19.25, 20.75, 22.25, 24.25, 25.6, 26.95]  # ball contacts in the night shot
HUSS = [24.25, 25.6]  # each of these gets one quick "huss huss huss", on the kick

# ---------------------------------------------------------------- cut and silence
CUT = (26.5, 28.0)  # taken out of the finished video; must run to the end of its shot. None = no cut
SILENCE = (33.0, 33.6)  # the music stops here, just before the big moment. None = never


# ---------------------------------------------------------------- sound effects
def sounds():
    """(sound, time, loudness). The sounds are in tools/sfx.py."""
    yield whistle(), 0.05, 0.4
    for t in (2.75, 3.1, 3.45):  # the kids' kicks
        yield kick_thud(0.8), t, 0.8
        yield whoosh(0.7, 600, 5000), t + 0.03, 0.45
    for t in (4.3, 4.7, 5.1):  # their players appear
        yield whoosh(0.45, 800, 6000), t - 0.1, 0.35
        yield ding(), t, 0.3
    yield kick_thud(0.35), 6.7, 0.6  # my weak kick
    yield bonk(), 7.4, 0.8  # the Noob
    yield boing(), 7.55, 0.4
    yield kick_thud(0.9), 10.0, 0.8  # sister's kick
    yield whoosh(0.9, 500, 7000), 10.05, 0.6
    yield ding(), 10.75, 0.45  # Pessi
    yield crowd_roar(6.1), 12.1, 0.9  # stadium
    yield whistle(), 12.3, 0.3
    yield crowd_laugh(2.6), 15.95, 1.1
    for t in KICKS:  # night: the kick, then the ball on the wall
        yield kick_thud(0.6), t, 0.55
        yield gym_thud(), t + 0.3, 0.5
    yield crowd_roar(2.5), 28.0, 0.8  # the power kick
    yield power_up(0.9), 28.05, 0.8
    yield kick_thud(1.4), 29.15, 1.0
    yield sonic_boom(), 29.17, 1.0
    yield whoosh(1.2, 300, 8000), 29.25, 0.7
    yield whoosh(1.4, 200, 6000), 30.5, 0.5  # space
    yield riser(1.7), 31.9, 0.6
    yield bass_drop(), 33.6, 1.1  # GOAT
    yield sonic_boom(), 33.61, 0.5
    yield ding(), 36.2, 0.3  # banner


# ---------------------------------------------------------------- words on screen
CAPITALS = ["GOAT"]  # subtitles are lowercase, except these (and I, I've...)
# Subtitles for things nobody says out loud, in gaps in the voice: (word, start, end)
EXTRA_WORDS = [("Bronze", 7.45, 7.95), ("Noob", 7.95, 8.5)]
# Yellow names that follow a head: {name: [[time, x of the head, y of its top], ...]} in the finished
# 1080x1920 frame. A few points are enough, it glides between them. The name goes when the points end.
TAGS = "PowerKick_tags.json"
BANNER = (("Play Power Kick", "on Roblox"), 36.0, 39.0)
