"""Synthesize the three impacts heard at the river using local percussion models."""
import numpy as np
from scipy.signal import butter, sosfilt
from nature import SR, store


def build():
    # An arrow striking a bound target embeds itself almost immediately.
    # The shaft continues to flex. A loose peg and wooden gate ring longer.
    rng = np.random.default_rng(34047)
    t = np.arange(round(1.69 * SR)) / SR

    def burst(start, decay, low, high, attack=.001):
        u = np.maximum(t - start, 0.)
        band = butter(3, [low, high], btype='bandpass', fs=SR, output='sos')
        fuzz = sosfilt(band, rng.normal(size=t.size))
        return fuzz / np.std(fuzz) * np.exp(-u / decay) * (1. - np.exp(-u / attack))

    def ring(start, decay, hz, bend=0.):
        u = np.maximum(t - start, 0.)
        phase = 2. * np.pi * (hz * u + bend * (1. - np.exp(-u / .019)))
        return np.sin(phase) * np.exp(-u / decay) * (1. - np.exp(-u / .0012))

    def mix(name, x, duration, peak, spread):
        # Different delays for left/right returns off the far bank.
        reverb = np.zeros((len(x), 2))
        for side in range(2):
            for frame, amount in ((.041, .106), (.083, .069), (.147, .04), (.211, .017)):
                k = int((frame + rng.uniform(-.009, .009)) * SR)
                reverb[k:, side] += x[:-k] * amount
        master = np.tanh(1.25 * x[:, None] * spread + reverb)
        master = master[:round(duration * SR)]
        master[-700:] *= np.linspace(1., 0., 700)[:, None] ** 2
        store(name, master, peak)

    flex = (.119 * ring(.013, .063, 241, .27) + .073 * ring(.01, .117, 483, .54)
            + .029 * ring(.008, .074, 843))
    straw = (.91 * ring(.005, .027, 118, .92) + .36 * burst(.004, .033, 154, 503)
             + .28 * burst(.003, .012, 977, 5191) + .114 * burst(.011, .049, 2250, 8051))
    for i in range(24):
        straw += rng.uniform(.039, .14) * burst(.007 + rng.exponential(.024),
                                                rng.uniform(.0012, .0053), 710, 6584)
    mix('straw', straw + flex, .419, -18.5, [.99, .99])

    # Hardwood behind the mechanism, with the harder first edge of the bronze rim.
    board = (.78 * ring(.004, .041, 161, .36) + .49 * ring(.003, .052, 396, .183)
             + .29 * ring(.004, .031, 637) + .39 * burst(.002, .015, 181, 3497)
             + .18 * burst(.004, .008, 3510, 7803))
    plate = board + flex
    for hz, decay, gain in ((891, .131, .18), (1216, .172, .135), (1873, .128, .102),
                            (2524, .151, .069), (3751, .067, .052)):
        plate += gain * ring(.002, decay, hz)
    mix('peg', plate, .662, -19.4, [.92, 1.])

    # The loaded catch slides free, the lever bottoms out and finally
    # the boards meet their lower stops. Cue this at the start of the reveal.
    sound = (.163 * burst(.163, .22, 259, 1534, .073)
             + .286 * burst(.381, .079, 462, 2691)
             + .29 * ring(.383, .094, 632) + .175 * ring(.387, .176, 1657)
             + .105 * burst(.529, .372, 95, 686, .043))
    for i, tick in enumerate((.54, .682, .776, .843, .911, .966, 1.032, 1.124)):
        sound += .14 * burst(tick, .029, 91, 1481)
        sound += .127 * ring(tick, .028, 354 + 12*i)
    sound += (.484 * ring(.778, .059, 186, .83) + .301 * burst(.752, .057, 326, 2558)
              + .653 * ring(1.187, .07, 94, 1.47) + .45 * burst(1.183, .147, 76, 332)
              + .201 * burst(1.197, .127, 537, 3059))
    mix('timbers', sound, 1.69, -20., [1., .952])


if __name__ == '__main__':
    build()
