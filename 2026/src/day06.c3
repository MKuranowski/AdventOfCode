// SPDX-FileCopyrightText: 2026 Mikołaj Kuranowski
// SPDX-License-Identifier: MIT

module aoc2026::day06;
import std::collections::deque, std::io, std::math;

const MAX_NODE_ID = 2100;

struct Graph
{
	ushort[4][MAX_NODE_ID] edges;
}

fn void Graph.push_edge(&self, ushort a, ushort b)
{
	self.push_oneway_edge(a, b);
	self.push_oneway_edge(b, a);
}

fn void Graph.push_oneway_edge(&self, ushort from, ushort to)
{
	sz i = array::index_of(self.edges[from], (ushort)0) ?? 4;
	assert(i < 4, "node overflow - max degree of 4 exceeded");
	self.edges[from][i] = to;
}

fn char Graph.degree_of(&self, ushort node_id)
{
	return (char)(array::index_of(self.edges[node_id], (ushort)0) ?? 4);
}

fn ushort Graph.count_nodes(&self)
{
	ushort nodes;
	foreach (node_edges : self.edges)
	{
		nodes += node_edges[0] != 0 ? 1 : 0;
	}
	return nodes;
}

fn ushort[4] Graph.find_corners(&self)
{
	ushort[4] corners;
	char corner_count = 0;

	for (ushort node_id = 1; node_id < MAX_NODE_ID; ++node_id)
	{
		if (self.degree_of(node_id) == 2)
		{
			assert(corner_count < 4, "too many corners (nodes of degree 2)");
			corners[corner_count++] = node_id;
		}
	}

	return corners;
}

fn ushort[MAX_NODE_ID] Graph.shortest_distances_from(&self, ushort from)
{
	ushort[MAX_NODE_ID] distances;
	distances[..] = ushort::max;
	distances[from] = 0;

	@pool()
	{
		Deque{ushort} queue;
		queue.tinit(MAX_NODE_ID);
		queue.push(from);

		while (try node_id = queue.pop_first())
		{
			ushort next_distance = distances[node_id] + 1;
			foreach (neighbor : self.edges[node_id])
			{
				if (neighbor != 0 && distances[neighbor] == ushort::max)
				{
					distances[neighbor] = next_distance;
					queue.push(neighbor);
				}
			}
		}
	};

	return distances;
}

fn Graph? parse_input(String input)
{
	Graph g;
	Splitter lines = input.tokenize("\n");
	while (try line = lines.next())
	{
		sz dash     = line.index_of_char('-') ?? line.len;
		ushort from = line[0:dash].to_ushort()!;

		Splitter tos = line[dash + 1..].tokenize(",");
		while (try to_str = tos.next())
		{
			ushort to = to_str.to_ushort()!;
			g.push_edge(from, to);
		}
	}
	return g;
}

fn ushort find_adjacent_corner(ushort[] distances, ushort[4] corners, ushort side)
{
	ushort expected_distance = (side - 1);

	foreach (node_id, distance : distances)
	{
		if (distance == expected_distance && array::contains(corners, (ushort)node_id))
		{
			return (ushort)node_id;
		}
	}

	unreachable("no opposing corner");
}

fn ushort find_center(ushort[] distances_a, ushort[] distances_b, ushort side)
{
	ushort candidate;
	ushort expected_distance = side - 1;

	foreach (node_id, dist_a : distances_a)
	{
		if (dist_a == expected_distance && dist_a == distances_b[node_id])
		{
			assert(candidate == 0, "multiple centers");
			candidate = (ushort)node_id;
		}
	}

	assert(candidate != 0, "no center");
	return candidate;
}

fn void? solve_a(String input)
{
	Graph g = parse_input(input)!;

	ushort node_count = g.count_nodes();
	ushort side       = (ushort)math::sqrt((double)node_count);
	assert(side * side == node_count, "nodes don't form a square grid");

	ushort[4] corners = g.find_corners();

	ushort corner_a                   = corners[0];
	ushort[MAX_NODE_ID] corner_a_dist = g.shortest_distances_from(corner_a);

	ushort corner_b                   = find_adjacent_corner(&corner_a_dist, corners, side);
	ushort[MAX_NODE_ID] corner_b_dist = g.shortest_distances_from(corner_b);

	ushort center = find_center(&corner_a_dist, &corner_b_dist, side);
	io::printn(center);
}

fn void? solve_b(String input)
{
}
