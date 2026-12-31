"""Dijkstra's Shortest Path Algorithm for AutoCompanion's road network."""

from __future__ import annotations

import heapq
from typing import TypedDict


class GraphNode(TypedDict):
    id: str
    label: str
    region: str
    x: float
    y: float


class GraphEdge(TypedDict):
    from_node: str
    to: str
    distanceKm: int
    minutes: int
    highway: str


class RouteLeg(TypedDict):
    from_node: str
    to: str
    distanceKm: int
    minutes: int
    highway: str


class RouteResult(TypedDict):
    path: list[str]
    distanceKm: int
    durationMinutes: int
    legs: list[dict[str, object]]


ROAD_NETWORK_NODES: list[GraphNode] = [
    {"id": "Bengaluru", "label": "Bengaluru", "region": "South India", "x": 560, "y": 185},
    {"id": "Mysuru", "label": "Mysuru", "region": "South India", "x": 430, "y": 255},
    {"id": "Hassan", "label": "Hassan", "region": "South India", "x": 380, "y": 170},
    {"id": "Chikmagalur", "label": "Chikmagalur", "region": "South India", "x": 300, "y": 130},
    {"id": "Coorg", "label": "Coorg", "region": "South India", "x": 300, "y": 245},
    {"id": "Mangaluru", "label": "Mangaluru", "region": "South India", "x": 185, "y": 205},
    {"id": "Udupi", "label": "Udupi", "region": "South India", "x": 165, "y": 135},
    {"id": "Gokarna", "label": "Gokarna", "region": "South India", "x": 185, "y": 60},
    {"id": "Goa", "label": "Goa", "region": "South India", "x": 255, "y": 30},
    {"id": "Pune", "label": "Pune", "region": "South India", "x": 460, "y": 38},
    {"id": "Ooty", "label": "Ooty", "region": "South India", "x": 410, "y": 345},
    {"id": "Coimbatore", "label": "Coimbatore", "region": "South India", "x": 530, "y": 355},
    {"id": "Kochi", "label": "Kochi", "region": "South India", "x": 330, "y": 390},
    {"id": "Chennai", "label": "Chennai", "region": "South India", "x": 785, "y": 210},
    {"id": "Hyderabad", "label": "Hyderabad", "region": "South India", "x": 640, "y": 55},
]

ROAD_NETWORK_EDGES: list[GraphEdge] = [
    {"from_node": "Bengaluru", "to": "Mysuru", "distanceKm": 145, "minutes": 150, "highway": "NH 275"},
    {"from_node": "Bengaluru", "to": "Hassan", "distanceKm": 185, "minutes": 195, "highway": "NH 75"},
    {"from_node": "Bengaluru", "to": "Chennai", "distanceKm": 345, "minutes": 360, "highway": "NH 48"},
    {"from_node": "Bengaluru", "to": "Hyderabad", "distanceKm": 575, "minutes": 540, "highway": "NH 44"},
    {"from_node": "Bengaluru", "to": "Coimbatore", "distanceKm": 365, "minutes": 390, "highway": "NH 44"},
    {"from_node": "Mysuru", "to": "Hassan", "distanceKm": 118, "minutes": 140, "highway": "SH 57"},
    {"from_node": "Mysuru", "to": "Coorg", "distanceKm": 120, "minutes": 155, "highway": "NH 275"},
    {"from_node": "Mysuru", "to": "Ooty", "distanceKm": 125, "minutes": 195, "highway": "NH 766"},
    {"from_node": "Hassan", "to": "Chikmagalur", "distanceKm": 60, "minutes": 75, "highway": "NH 173"},
    {"from_node": "Hassan", "to": "Mangaluru", "distanceKm": 170, "minutes": 240, "highway": "NH 75"},
    {"from_node": "Chikmagalur", "to": "Udupi", "distanceKm": 165, "minutes": 245, "highway": "SH 65"},
    {"from_node": "Coorg", "to": "Mangaluru", "distanceKm": 140, "minutes": 195, "highway": "NH 275"},
    {"from_node": "Mangaluru", "to": "Udupi", "distanceKm": 58, "minutes": 70, "highway": "NH 66"},
    {"from_node": "Udupi", "to": "Gokarna", "distanceKm": 175, "minutes": 225, "highway": "NH 66"},
    {"from_node": "Gokarna", "to": "Goa", "distanceKm": 145, "minutes": 205, "highway": "NH 66"},
    {"from_node": "Goa", "to": "Pune", "distanceKm": 450, "minutes": 525, "highway": "NH 48"},
    {"from_node": "Pune", "to": "Hyderabad", "distanceKm": 560, "minutes": 550, "highway": "NH 65"},
    {"from_node": "Ooty", "to": "Coimbatore", "distanceKm": 88, "minutes": 150, "highway": "NH 181"},
    {"from_node": "Ooty", "to": "Kochi", "distanceKm": 280, "minutes": 420, "highway": "NH 544"},
    {"from_node": "Coimbatore", "to": "Kochi", "distanceKm": 190, "minutes": 270, "highway": "NH 544"},
    {"from_node": "Coimbatore", "to": "Chennai", "distanceKm": 505, "minutes": 520, "highway": "NH 544"},
    {"from_node": "Mangaluru", "to": "Kochi", "distanceKm": 425, "minutes": 560, "highway": "NH 66"},
]


def format_duration(total_minutes: int) -> str:
    h, m = divmod(max(0, total_minutes), 60)
    if h == 0:
        return f"{m}m"
    if m == 0:
        return f"{h}h"
    return f"{h}h {m}m"


def find_shortest_path_dijkstra(origin: str, destination: str) -> RouteResult | None:
    if not origin or not destination:
        return None
    node_ids = {n["id"] for n in ROAD_NETWORK_NODES}
    if origin not in node_ids or destination not in node_ids:
        return None
    if origin == destination:
        return {"path": [origin], "distanceKm": 0, "durationMinutes": 0, "legs": []}

    adjacency: dict[str, list[tuple[str, int, int, str]]] = {nid: [] for nid in node_ids}
    for edge in ROAD_NETWORK_EDGES:
        a, b = edge["from_node"], edge["to"]
        adjacency[a].append((b, edge["distanceKm"], edge["minutes"], edge["highway"]))
        adjacency[b].append((a, edge["distanceKm"], edge["minutes"], edge["highway"]))

    distances: dict[str, float] = {nid: float("inf") for nid in node_ids}
    previous: dict[str, tuple[str, int, int, str] | None] = {nid: None for nid in node_ids}
    distances[origin] = 0.0
    heap: list[tuple[float, str]] = [(0.0, origin)]

    while heap:
        curr_dist, current = heapq.heappop(heap)
        if curr_dist > distances[current]:
            continue
        if current == destination:
            break
        for neighbor, dist_km, minutes, highway in adjacency[current]:
            alt = curr_dist + dist_km
            if alt < distances[neighbor]:
                distances[neighbor] = alt
                previous[neighbor] = (current, dist_km, minutes, highway)
                heapq.heappush(heap, (alt, neighbor))

    total_dist = distances[destination]
    if total_dist == float("inf"):
        return None

    path: list[str] = []
    legs: list[dict[str, object]] = []
    cursor: str | None = destination

    while cursor is not None:
        path.insert(0, cursor)
        prev = previous[cursor]
        if prev is not None:
            prev_node, dist_km, minutes, highway = prev
            legs.insert(
                0,
                {
                    "from": prev_node,
                    "to": cursor,
                    "distanceKm": dist_km,
                    "minutes": minutes,
                    "highway": highway,
                },
            )
            cursor = prev_node
        else:
            cursor = None

    duration_minutes = sum(int(leg["minutes"]) for leg in legs)
    return {
        "path": path,
        "distanceKm": int(total_dist),
        "durationMinutes": duration_minutes,
        "legs": legs,
    }
