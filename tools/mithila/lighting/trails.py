"""World space footprints of the site light maps. (x, z, side) in metres."""
CLEARINGS = dict.fromkeys(("tataka", "siddhashrama", "ahalya", "homeward"), (0., 64., 40.))
CLEARINGS.update(kingofbirds=(-10., -54., 40.), fallenwheel=(0., 32., 76.))

CLEARINGS.update(chitrakuta=(0., 0., 112.))
CLEARINGS.update(janasthana=(0., 0., 80.), viradha=(-4., 15., 94.))
WAR = dict.fromkeys(("war-camp", "war-wall", "war-tents", "war-dawn", "war-suvela", "war-front", "war-watch"), (0., -7., 68.))
WAR.update({"war-front": (0., -10., 72.), "war-watch": (0., -10., 72.)})
RIVER = {
    "ganga": (0., 20., 124.),
    "tamasa": (0., 0., 100.),
    "prayaga": (0., 8., 153.),
    "sarayu": (0., 24., 132.),
    "vatsa": (0., -6., 134.),
}
SITES = CLEARINGS | RIVER | WAR | {'launchcourt': (0., -14., 44.), 'vigil-path': (5., -19., 74.),
                           'homegrove': (17., 62., 48.),
                           'flight-grove': (0., 0., 166.),
                           'rain-track': (0., 0., 166.),
                           'thorn-road': (0., 30., 60.),
                           'sage-path': (0., 4., 154.),
                           'five-figs': (0., -9., 120.),
                           'silk-road': (0., 5., 104.),
                           'watcher-road': (0., 17., 126.),
                           'pampa-shore': (-19., 32., 58.),
                           'old-mooring': (-29., 47., 44.),
                           'honey-run': (-29., 30., 48.), 'column-road': (0., 24., 108.)}
