"""Panchavati from Jatayu's flight, with low groves and a braided channel."""

import petalbank
import salridge
import wingbank


def parts():
    fig,shade = salridge.figs()
    trees,canopy = salridge.grove()
    bank,water = wingbank.stream()
    return {"RainFig":fig, "RainFigLeaves":shade, "RiverSal":trees, "RiverSalLeaves":canopy,
            "GodavariScarp":salridge.rim(), "ForestBraid":bank, "ForestCurrent":water,
            "PetalRidge":petalbank.floor(), "PetalRoots":petalbank.roots()}
