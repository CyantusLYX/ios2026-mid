#!/usr/bin/env python3
"""Convert a GPX track into a small waypoint GPX that Xcode can simulate."""

from __future__ import annotations

import argparse
import math
import sys
import xml.etree.ElementTree as ET
from dataclasses import dataclass
from datetime import datetime, timedelta, timezone
from pathlib import Path


GPX_NS = "http://www.topografix.com/GPX/1/1"
ET.register_namespace("", GPX_NS)


@dataclass(frozen=True)
class Point:
    lat: float
    lon: float
    ele: str | None = None


def local_name(tag: str) -> str:
    return tag.rsplit("}", 1)[-1]


def read_points(path: Path) -> list[Point]:
    root = ET.parse(path).getroot()
    points: list[Point] = []

    for element in root.iter():
        if local_name(element.tag) not in {"trkpt", "rtept", "wpt"}:
            continue

        lat = element.attrib.get("lat")
        lon = element.attrib.get("lon")
        if lat is None or lon is None:
            continue

        ele = None
        for child in element:
            if local_name(child.tag) == "ele" and child.text:
                ele = child.text.strip()
                break

        points.append(Point(float(lat), float(lon), ele))

    return points


def distance_meters(a: Point, b: Point) -> float:
    radius_m = 6_371_000
    lat1 = math.radians(a.lat)
    lat2 = math.radians(b.lat)
    dlat = math.radians(b.lat - a.lat)
    dlon = math.radians(b.lon - a.lon)

    h = (
        math.sin(dlat / 2) ** 2
        + math.cos(lat1) * math.cos(lat2) * math.sin(dlon / 2) ** 2
    )
    return radius_m * 2 * math.atan2(math.sqrt(h), math.sqrt(1 - h))


def thin_by_distance(points: list[Point], min_distance_m: float) -> list[Point]:
    if len(points) <= 2 or min_distance_m <= 0:
        return points

    thinned = [points[0]]
    last = points[0]

    for point in points[1:-1]:
        if distance_meters(last, point) >= min_distance_m:
            thinned.append(point)
            last = point

    if thinned[-1] != points[-1]:
        thinned.append(points[-1])

    return thinned


def limit_points(points: list[Point], max_points: int) -> list[Point]:
    if max_points <= 0 or len(points) <= max_points:
        return points
    if max_points == 1:
        return [points[0]]

    last_index = len(points) - 1
    indexes = {
        round(i * last_index / (max_points - 1))
        for i in range(max_points)
    }
    return [points[index] for index in sorted(indexes)]


def write_xcode_gpx(
    points: list[Point],
    output_path: Path,
    route_name: str,
    speed_kph: float,
    start_time: datetime,
) -> None:
    root = ET.Element(
        f"{{{GPX_NS}}}gpx",
        {
            "version": "1.1",
            "creator": "simplify_gpx_for_xcode.py",
        },
    )

    metadata = ET.SubElement(root, f"{{{GPX_NS}}}metadata")
    ET.SubElement(metadata, f"{{{GPX_NS}}}name").text = route_name

    current_time = start_time
    previous = points[0] if points else None
    meters_per_second = max(speed_kph, 1) * 1000 / 3600

    for index, point in enumerate(points, start=1):
        if previous is not None and point != previous:
            seconds = max(1, round(distance_meters(previous, point) / meters_per_second))
            current_time += timedelta(seconds=seconds)

        waypoint = ET.SubElement(
            root,
            f"{{{GPX_NS}}}wpt",
            {
                "lat": f"{point.lat:.6f}",
                "lon": f"{point.lon:.6f}",
            },
        )
        if point.ele is not None:
            ET.SubElement(waypoint, f"{{{GPX_NS}}}ele").text = point.ele
        ET.SubElement(waypoint, f"{{{GPX_NS}}}time").text = current_time.strftime(
            "%Y-%m-%dT%H:%M:%SZ"
        )
        ET.SubElement(waypoint, f"{{{GPX_NS}}}name").text = f"{route_name} {index:03d}"

        previous = point

    tree = ET.ElementTree(root)
    ET.indent(tree, space="  ")
    tree.write(output_path, encoding="utf-8", xml_declaration=True)


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Simplify GPX tracks into Xcode-friendly waypoint GPX files."
    )
    parser.add_argument("input", type=Path, help="Source .gpx file")
    parser.add_argument(
        "output",
        type=Path,
        nargs="?",
        help="Output .gpx file. Defaults to INPUT.xcode.gpx",
    )
    parser.add_argument(
        "--min-distance",
        type=float,
        default=75,
        help="Minimum distance in meters between kept points. Default: 75",
    )
    parser.add_argument(
        "--max-points",
        type=int,
        default=150,
        help="Maximum waypoint count after simplification. Default: 150",
    )
    parser.add_argument(
        "--speed-kph",
        type=float,
        default=20,
        help="Speed used to generate waypoint timestamps. Default: 20",
    )
    parser.add_argument(
        "--name",
        default=None,
        help="Route name to write into the GPX. Default: input file stem",
    )
    return parser.parse_args()


def main() -> int:
    args = parse_args()
    output = args.output or args.input.with_suffix(".xcode.gpx")
    route_name = args.name or args.input.stem

    points = read_points(args.input)
    if not points:
        print(f"No GPX points found in {args.input}", file=sys.stderr)
        return 1

    simplified = limit_points(thin_by_distance(points, args.min_distance), args.max_points)
    write_xcode_gpx(
        simplified,
        output,
        route_name,
        args.speed_kph,
        datetime.now(timezone.utc).replace(microsecond=0),
    )

    print(f"Read {len(points)} points")
    print(f"Wrote {len(simplified)} Xcode waypoints to {output}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
