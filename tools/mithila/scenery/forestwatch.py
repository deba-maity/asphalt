"""Permanent landmarks from Sharabhanga's fire to the watch stream."""
import chital_grove
import fruitwood
import grainland
import millet
import trailwater
import watchhouse
import wildfig


def parts():
    return {**wildfig.parts(),**fruitwood.parts(),**watchhouse.parts(),
            **millet.parts(),**grainland.parts(),**chital_grove.parts(),
            **trailwater.parts()}
