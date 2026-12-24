#!/usr/bin/env python3
"""Synthesises the game's own sounds in game/assets/audio. Uses only the standard library."""
import math
import pathlib
import random
import struct
import wave

RATE = 22050
OUT = pathlib.Path(__file__).resolve().parents[2] / "game/assets/audio"
rng = random.Random(173)


def tone(seconds, sample):
    return [sample(i / RATE) for i in range(int(seconds * RATE))]


def noise(seconds, cutoff):
    """Filtered noise: cutoff from 0 (muffled) to 1 (white)."""
    out, last = [], 0.0
    for _ in range(int(seconds * RATE)):
        last += (rng.uniform(-1, 1) - last) * cutoff
        out.append(last)
    return out


def decay(samples, rate, attack=0.004):
    return [s * min(1, i / RATE / attack) * math.exp(-i / RATE * rate) for i, s in enumerate(samples)]


def mix(*layers):
    out = [0.0] * max(map(len, layers))
    for layer in layers:
        for i, s in enumerate(layer):
            out[i] += s
    return out


def delayed(samples, seconds):
    return [0.0] * int(seconds * RATE) + samples


def gain(samples, k):
    return [s * k for s in samples]


def sweep(seconds, start, end, shape=math.sin):
    phase, out, n = 0.0, [], int(seconds * RATE)
    for i in range(n):
        phase += math.tau * (start + (end - start) * i / n) / RATE
        out.append(shape(phase))
    return out


def square(p):
    return math.copysign(0.6, math.sin(p))


def save(name, samples, peak=0.7):
    top = max(map(abs, samples)) or 1
    OUT.mkdir(parents=True, exist_ok=True)
    with wave.open(str(OUT / f"{name}.wav"), "wb") as f:
        f.setnchannels(1), f.setsampwidth(2), f.setframerate(RATE)
        f.writeframes(b"".join(struct.pack("<h", int(s / top * peak * 32767)) for s in samples))


def ambient(seconds=16):
    """Ventilation hum. Every frequency closes the loop."""
    def snap(f):
        return round(f * seconds) / seconds
    parts = [(snap(f), a, snap(m)) for f, a, m in ((41, 1, .13), (55.3, .7, .19), (82.6, .35, .25), (110.4, .16, .38), (233, .05, .06))]
    body = tone(seconds, lambda t: sum(a * math.sin(math.tau * f * t) * (0.65 + 0.35 * math.sin(math.tau * m * t)) for f, a, m in parts))
    air, n, fade = noise(seconds + 1, 0.04), int(seconds * RATE), RATE
    for i in range(fade):
        air[i] = air[i] * i / fade + air[n + i] * (1 - i / fade)
    return mix(body, gain(air[:n], 2.2))


def _loop_noise(seconds, cutoff):
    """Filtered noise whose end blends into its start."""
    air, n, fade = noise(seconds + 1, cutoff), int(seconds * RATE), RATE
    for i in range(fade):
        air[i] = air[i] * i / fade + air[n + i] * (1 - i / fade)
    return air[:n]


def _place(seconds, event, times):
    """Adds the event at each time, wrapping past the end so the loop stays seamless."""
    n = int(seconds * RATE)
    out = [0.0] * n
    for t in times:
        start = int(t * RATE)
        for i, s in enumerate(event):
            out[(start + i) % n] += s
    return out


def ambient_medical(seconds=16):
    """Zone 2, the medical wing: a softer hum, a heart monitor and dripping."""
    def snap(f):
        return round(f * seconds) / seconds
    hum = tone(seconds, lambda t: .6 * math.sin(math.tau * snap(50) * t) + .25 * math.sin(math.tau * snap(100) * t))
    beep = gain(decay(sweep(.12, 988, 988), 18, .005), .45)
    monitor = _place(seconds, beep, [i * 1.0 for i in range(16)])
    drop = gain(decay(sweep(.18, 1400, 600), 30, .002), .35)
    drips = _place(seconds, drop, [1.7, 5.2, 6.1, 9.8, 13.3, 14.9])
    return mix(hum, monitor, drips, gain(_loop_noise(seconds, .03), 1.4))


def ambient_deep(seconds=16):
    """Zone 3, the depths: a deep organic drone that breathes, with wet pulses."""
    def snap(f):
        return round(f * seconds) / seconds
    breath = lambda t: .55 + .45 * math.sin(math.tau * t / 8 - math.pi / 2)
    drone = tone(seconds, lambda t: breath(t) * (math.sin(math.tau * snap(32.7) * t) + .6 * math.sin(math.tau * snap(49) * t)
                                                 + .2 * math.sin(math.tau * snap(69.3) * t)))
    pulse = gain(decay(sweep(.5, 70, 40), 7, .02), 1.2)
    beats = _place(seconds, pulse, [0, .35, 4, 4.35, 8, 8.35, 12, 12.35])
    wet = _loop_noise(seconds, .02)
    wet = [s * breath(i / RATE) for i, s in enumerate(wet)]
    return mix(drone, beats, gain(wet, 2.6))


def ambient_boss(seconds=8):
    """Boss fights: a dissonant pulse that does not let up."""
    def snap(f):
        return round(f * seconds) / seconds
    drone = tone(seconds, lambda t: math.sin(math.tau * snap(55) * t) + .7 * math.sin(math.tau * snap(58.3) * t)
                 + .3 * math.sin(math.tau * snap(110) * t))
    hit = gain(decay(sweep(.35, 90, 45), 9, .01), 1.6)
    pulse = _place(seconds, hit, [i * .5 for i in range(16)])
    return mix(gain(drone, .7), pulse, gain(_loop_noise(seconds, .06), 1.2))


save("hit", mix(decay(noise(.3, .35), 16), decay(sweep(.3, 150, 45), 13), gain(decay(noise(.12, .9), 45), .5)))
save("block", mix(decay(sweep(.35, 520, 470, square), 14), decay(noise(.2, .6), 30), gain(decay(sweep(.35, 1310, 1290), 11), .5)), .5)
save("card", decay(noise(.14, .5), 28, .02), .4)
save("draw", decay(noise(.09, .8), 45, .01), .25)
save("click", mix(decay(sweep(.06, 900, 500), 70), decay(noise(.05, .7), 90)), .35)
save("heal", mix(decay(sweep(.6, 330, 440), 5, .05), delayed(decay(sweep(.5, 495, 660), 6, .05), .1)), .4)
save("status", mix(decay(sweep(.4, 300, 130, square), 9), decay(noise(.4, .12), 8)), .4)
whisper = noise(.9, .45)
save("sanity", mix([s * max(0, math.sin(i / RATE * 38)) * math.sin(min(1, i / RATE / .9) * math.pi) for i, s in enumerate(whisper)],
                   gain(decay(sweep(.9, 210, 180), 2, .3), .35)), .55)
save("breach", mix(*[delayed(gain(sweep(.42, 440, 700, square), 1), i * .46) for i in range(3)]), .45)
save("death", mix(decay(noise(.9, .12), 4), decay(sweep(.9, 190, 35, square), 5)), .65)
save("blink", mix(decay(sweep(.5, 60, 38), 8), delayed(decay(noise(.5, .25), 9), .12), delayed(decay(sweep(.4, 1900, 900), 25), .12)), .85)
save("contain", mix(decay(sweep(.5, 200, 880), 5), delayed(decay(sweep(.4, 120, 90, square), 12), .35)), .5)
save("win", mix(*[delayed(decay(sweep(1.3, f, f), 2.6, .02), i * .16) for i, f in enumerate((220, 277, 330, 440))]), .45)
save("lose", mix(*[delayed(decay(sweep(2, f, f * .94), 1.6, .05), i * .3) for i, f in enumerate((196, 155, 116))]), .55)
save("type", decay(noise(.025, .9), 160), .16)
save("ambient", ambient(), .45)
save("hover", mix(decay(sweep(.05, 1500, 1100), 90), gain(decay(noise(.04, .8), 120), .4)), .14)
# A low choir that swells and fades: the title screen.
save("swell", mix(*[gain([s * math.sin(min(1, i / RATE / 2.2) * math.pi / 2) * math.exp(-max(0, i / RATE - 2.2) * 1.3)
                          for i, s in enumerate(sweep(4.5, f, f * 1.003))], a) for f, a in ((55, 1), (82.5, .6), (110, .45), (165, .25), (220, .12))],
                   gain(decay(noise(4.5, .05), .6, 1.5), 1.5)), .5)
# Security camera static cutting out: bursts of white noise with drop-outs.
save("static", [s * (1.0 if (i // 1400) % 3 else 0.25) * math.exp(-i / RATE * 0.9) for i, s in enumerate(noise(1.6, .95))], .4)
# Zone and boss loops, last so the sounds above keep their random sequence.
save("ambient_2", ambient_medical(), .45)
save("ambient_3", ambient_deep(), .45)
save("ambient_boss", ambient_boss(), .45)
