class GraphNode {
  final String id;
  final String label;
  final double x;
  final double y;

  const GraphNode(this.id, this.label, this.x, this.y);
}

class GraphEdge {
  final String from;
  final String to;
  final int distanceKm;
  final int minutes;
  final String highway;

  const GraphEdge(this.from, this.to, this.distanceKm, this.minutes, this.highway);
}

class RouteLeg {
  final String from;
  final String to;
  final int distanceKm;
  final int minutes;
  final String highway;

  const RouteLeg(this.from, this.to, this.distanceKm, this.minutes, this.highway);
}

class RouteResult {
  final List<String> path;
  final int distanceKm;
  final int durationMinutes;
  final List<RouteLeg> legs;

  const RouteResult({
    required this.path,
    required this.distanceKm,
    required this.durationMinutes,
    required this.legs,
  });
}

const List<GraphNode> roadNetworkNodes = [
  GraphNode('Bengaluru', 'Bengaluru', 560, 185),
  GraphNode('Mysuru', 'Mysuru', 430, 255),
  GraphNode('Hassan', 'Hassan', 380, 170),
  GraphNode('Chikmagalur', 'Chikmagalur', 300, 130),
  GraphNode('Coorg', 'Coorg', 300, 245),
  GraphNode('Mangaluru', 'Mangaluru', 185, 205),
  GraphNode('Udupi', 'Udupi', 165, 135),
  GraphNode('Gokarna', 'Gokarna', 185, 60),
  GraphNode('Goa', 'Goa', 255, 30),
  GraphNode('Pune', 'Pune', 460, 38),
  GraphNode('Ooty', 'Ooty', 410, 345),
  GraphNode('Coimbatore', 'Coimbatore', 530, 355),
  GraphNode('Kochi', 'Kochi', 330, 390),
  GraphNode('Chennai', 'Chennai', 785, 210),
  GraphNode('Hyderabad', 'Hyderabad', 640, 55),
];

const List<GraphEdge> roadNetworkEdges = [
  GraphEdge('Bengaluru', 'Mysuru', 145, 150, 'NH 275'),
  GraphEdge('Bengaluru', 'Hassan', 185, 195, 'NH 75'),
  GraphEdge('Bengaluru', 'Chennai', 345, 360, 'NH 48'),
  GraphEdge('Bengaluru', 'Hyderabad', 575, 540, 'NH 44'),
  GraphEdge('Bengaluru', 'Coimbatore', 365, 390, 'NH 44'),
  GraphEdge('Mysuru', 'Hassan', 118, 140, 'SH 57'),
  GraphEdge('Mysuru', 'Coorg', 120, 155, 'NH 275'),
  GraphEdge('Mysuru', 'Ooty', 125, 195, 'NH 766'),
  GraphEdge('Hassan', 'Chikmagalur', 60, 75, 'NH 173'),
  GraphEdge('Hassan', 'Mangaluru', 170, 240, 'NH 75'),
  GraphEdge('Chikmagalur', 'Udupi', 165, 245, 'SH 65'),
  GraphEdge('Coorg', 'Mangaluru', 140, 195, 'NH 275'),
  GraphEdge('Mangaluru', 'Udupi', 58, 70, 'NH 66'),
  GraphEdge('Udupi', 'Gokarna', 175, 225, 'NH 66'),
  GraphEdge('Gokarna', 'Goa', 145, 205, 'NH 66'),
  GraphEdge('Goa', 'Pune', 450, 525, 'NH 48'),
  GraphEdge('Pune', 'Hyderabad', 560, 550, 'NH 65'),
  GraphEdge('Ooty', 'Coimbatore', 88, 150, 'NH 181'),
  GraphEdge('Ooty', 'Kochi', 280, 420, 'NH 544'),
  GraphEdge('Coimbatore', 'Kochi', 190, 270, 'NH 544'),
  GraphEdge('Coimbatore', 'Chennai', 505, 520, 'NH 544'),
  GraphEdge('Mangaluru', 'Kochi', 425, 560, 'NH 66'),
];

String formatDurationMinutes(int totalMinutes) {
  final h = totalMinutes ~/ 60;
  final m = totalMinutes % 60;
  if (h == 0) return '${m}m';
  if (m == 0) return '${h}h';
  return '${h}h ${m}m';
}

RouteResult? findShortestPathDijkstra(String origin, String destination) {
  if (origin.isEmpty || destination.isEmpty) return null;
  if (origin == destination) {
    return RouteResult(path: [origin], distanceKm: 0, durationMinutes: 0, legs: const <RouteLeg>[]);
  }

  final adjacency = <String, List<RouteLeg>>{
    for (final node in roadNetworkNodes) node.id: [],
  };
  for (final edge in roadNetworkEdges) {
    adjacency[edge.from]?.add(RouteLeg(edge.from, edge.to, edge.distanceKm, edge.minutes, edge.highway));
    adjacency[edge.to]?.add(RouteLeg(edge.to, edge.from, edge.distanceKm, edge.minutes, edge.highway));
  }

  final distances = <String, int>{
    for (final node in roadNetworkNodes) node.id: 1 << 30,
  };
  final previous = <String, RouteLeg?>{
    for (final node in roadNetworkNodes) node.id: null,
  };
  final unvisited = {for (final node in roadNetworkNodes) node.id};

  if (!distances.containsKey(origin) || !distances.containsKey(destination)) return null;
  distances[origin] = 0;

  while (unvisited.isNotEmpty) {
    String? current;
    int smallest = 1 << 30;
    for (final candidate in unvisited) {
      final d = distances[candidate]!;
      if (d < smallest) {
        smallest = d;
        current = candidate;
      }
    }
    if (current == null || smallest == (1 << 30) || current == destination) break;
    unvisited.remove(current);

    for (final edge in adjacency[current] ?? const <RouteLeg>[]) {
      if (!unvisited.contains(edge.to)) continue;
      final int alt = smallest + edge.distanceKm;
      if (alt < distances[edge.to]!) {
        distances[edge.to] = alt;
        previous[edge.to] = edge;
      }
    }
  }

  final totalDist = distances[destination]!;
  if (totalDist == (1 << 30)) return null;

  final path = <String>[];
  final legs = <RouteLeg>[];
  String? cursor = destination;
  while (cursor != null) {
    path.insert(0, cursor);
    final prev = previous[cursor];
    if (prev != null) {
      legs.insert(0, prev);
      cursor = prev.from;
    } else {
      cursor = null;
    }
  }

  final duration = legs.fold<int>(0, (sum, leg) => sum + leg.minutes);
  return RouteResult(path: path, distanceKm: totalDist, durationMinutes: duration, legs: legs);
}
