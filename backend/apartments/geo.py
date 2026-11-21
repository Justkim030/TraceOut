import math


EARTH_RADIUS_KM = 6371.0088


def distance_km(latitude_a, longitude_a, latitude_b, longitude_b):
    latitude_a, longitude_a, latitude_b, longitude_b = map(
        math.radians, (latitude_a, longitude_a, latitude_b, longitude_b)
    )
    delta_latitude = latitude_b - latitude_a
    delta_longitude = longitude_b - longitude_a
    haversine = (
        math.sin(delta_latitude / 2) ** 2
        + math.cos(latitude_a) * math.cos(latitude_b) * math.sin(delta_longitude / 2) ** 2
    )
    return 2 * EARTH_RADIUS_KM * math.asin(min(1.0, math.sqrt(haversine)))


def bounding_box(latitude, longitude, radius_km):
    latitude_delta = radius_km / 111.045
    if abs(latitude) + latitude_delta >= 90:
        longitude_delta = 180
    else:
        longitude_delta = radius_km / (111.045 * math.cos(math.radians(latitude)))
    return (
        max(-90, latitude - latitude_delta),
        min(90, latitude + latitude_delta),
        max(-180, longitude - longitude_delta),
        min(180, longitude + longitude_delta),
    )
