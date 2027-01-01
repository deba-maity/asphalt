"""Dandaka after the storm, from Venu's house to Sutikshna's door."""

import rainhut
import floodwreck
import willow
import rainridge
import drybank


def parts():
    return {**rainhut.parts(),**floodwreck.parts(),**willow.parts(),**rainridge.parts(),
            **drybank.parts()}
