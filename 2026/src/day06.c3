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

fn ushort[4] Graph.find_corners(&self, ushort side)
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

	assert(corner_count == 4, "too few corners (nodes of degree 2)");

	// Reorder the corners, so that they form a cycle: top-left, top-right, bottom-right, bottom-left
	ushort[MAX_NODE_ID] top_left_dist = self.shortest_distances_from(corners[0]);
	ushort[4] corners_ordered         = { corners[0], 0, 0, 0 };
	ushort adjacent_distance          = side - 1;
	ushort opposite_distance          = 2 * adjacent_distance;

	char adj_count;
	bool has_opposite;

	foreach (node_id : corners[1..])
	{
		ushort d = top_left_dist[node_id];
		if (d == opposite_distance)
		{
			assert(!has_opposite, "too many opposite corners");
			corners_ordered[2] = node_id;
			has_opposite = true;
		}
		else if (d == adjacent_distance)
		{
			assert(adj_count < 2, "too many adjacent corners");
			corners_ordered[adj_count ? 3 : 1] = node_id;
			++adj_count;
		}
	}

	assert(has_opposite, "missing bottom-right corner");
	assert(adj_count == 2, "missing top-right and bottom-left corners");
	return corners_ordered;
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

fn ushort find_center(ushort[] distances_a, ushort[] distances_b, ushort[4] corners, ushort side)
{
	ushort candidate;
	ushort expected_distance = side - 1;

	foreach (node_id, dist_a : distances_a)
	{
		if (dist_a == expected_distance && dist_a == distances_b[node_id] && !array::contains(corners, (ushort)node_id))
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
	Graph g           = parse_input(input)!;
	ushort node_count = g.count_nodes();
	ushort side       = (ushort)math::sqrt((double)node_count);
	assert(side * side == node_count, "nodes don't form a square grid");

	ushort[4] corners = g.find_corners(side);

	ushort[MAX_NODE_ID] corner_a_dist = g.shortest_distances_from(corners[0]);
	ushort[MAX_NODE_ID] corner_b_dist = g.shortest_distances_from(corners[1]);

	ushort center = find_center(&corner_a_dist, &corner_b_dist, corners, side);
	io::printn(center);
}

const SIDE = 41;
const END  = SIDE - 1;

struct Layout (Printable)
{
	ushort[SIDE][SIDE] t;
}

fn sz? Layout.to_format(&self, Formatter* formatter) @dynamic
{
	sz total;
	foreach (&row : self.t)
	{
		foreach (node_id : row)
		{
			total += formatter.printf(" %04d", node_id)!;
		}
		total += formatter.print_char('\n')!;
	}
	return total;
}

<*
 @param [&inout] self
 @require row >= 0
 @require row < SIDE
 @require col >= 0
 @require col < SIDE
*>
fn void Layout.set(&self, sz row, sz col, ushort node_id)
{
	self.t[row][col] = node_id;
}

<*
 @param [&inout] self
 @require coord[0] < SIDE
 @require coord[1] < SIDE
*>
fn void Layout.set_coord(&self, uint[<2>] coord, ushort node_id)
{
	self.t[coord[0]][coord[1]] = node_id;
}

<*
 @param [&in] self
 @require row >= 0
 @require row < SIDE
 @require col >= 0
 @require col < SIDE
*>
fn ushort Layout.get(&self, sz row, sz col)
{
	return self.t[row][col];
}

<*
 @param [&in] self
 @require coord[0] < SIDE
 @require coord[1] < SIDE
*>
fn ushort Layout.get_coord(&self, uint[<2>] coord)
{
	return self.t[coord[0]][coord[1]];
}

fn void Layout.fill(&self, Graph* g)
{
	*self = (Layout) { }; // clear the current layout

	ushort[4] corners = g.find_corners(SIDE);
	self.set(0, 0, corners[0]);
	self.set(0, END, corners[1]);
	self.set(END, END, corners[2]);
	self.set(END, 0, corners[3]);

	ushort[MAX_NODE_ID][4] corner_dist = {
		g.shortest_distances_from(corners[0]),
		g.shortest_distances_from(corners[1]),
		g.shortest_distances_from(corners[2]),
		g.shortest_distances_from(corners[3]),
	};

	foreach (e : Edge::values)
	{
		self.fill_edge(g, e, &corner_dist);
	}

	for (uint row = 1; row < END; ++row)
	{
		self.fill_inner_row(g, &corner_dist[0], row);
	}
}

enum Edge
{
	TOP,
	LEFT,
	BOTTOM,
	RIGHT,
}

fn uint[<2>] Edge.to_coord(self, uint it)
{
	switch (self)
	{
		case TOP:
			return { 0, it };
		case LEFT:
			return { it, 0 };
		case BOTTOM:
			return { END, it };
		case RIGHT:
			return { it, END };
	}
}

fn char Edge.start_corner(self)
{
	const STARTS = (char[4]) { 0, 0, 3, 1 };
	return STARTS[self.ordinal];
}

fn char Edge.end_corner(self)
{
	const ENDS = (char[4]) { 1, 3, 2, 2 };
	return ENDS[self.ordinal];
}

fn void Layout.fill_edge(&self, Graph* g, Edge e, ushort[MAX_NODE_ID][] corner_dist)
{
	assert(self.get(0, 0) != 0);
	assert(self.get(0, END) != 0);
	assert(self.get(END, END) != 0);
	assert(self.get(END, 0) != 0);

	ushort[] start_corner_dist = &corner_dist[e.start_corner()];
	ushort[] end_corner_dist   = &corner_dist[e.end_corner()];

	for (uint it = 1; it < END; ++it)
	{
		// Node at the current coordinates must be:
		// - a neighbor of its predecessor,
		// - at distance `it` from starting corner, AND
		// - at distance `SIDE-it-1` from ending corner.
		uint[<2>] coord      = e.to_coord(it);
		uint[<2>] pred_coord = e.to_coord(it - 1);
		ushort pred_id       = self.get_coord(pred_coord);
		bool found_candidate = false;

		foreach (candidate : g.edges[pred_id])
		{
			ushort sd = start_corner_dist[candidate];
			ushort ed = end_corner_dist[candidate];
			if (candidate != 0 && start_corner_dist[candidate] == it && end_corner_dist[candidate] == SIDE - it - 1)
			{
				assert(!found_candidate, "too many candidates for cell");
				found_candidate = true;
				self.set_coord(coord, candidate);
			}
		}
		assert(found_candidate, "no candidate for cell");
	}
}

<*
 @require row > 0
 @require row < END
*>
fn void Layout.fill_inner_row(&self, Graph* g, ushort[] top_left_dist, uint row)
{
	for (uint col = 1; col < END; ++col)
	{
		// Node at the current coordinates must be:
		// - a neighbor of the node immediately to the top, AND
		// - a neighbor of the node immediately to the left, AND
		// - at distance `row+col` from ending corner.
		uint[<2>] coord = { row, col };

		uint[<2>] left           = coord - { 0, 1 };
		ushort left_id           = self.get_coord(left);
		ushort[4] left_neighbors = g.edges[left_id];

		uint[<2>] top           = coord - { 1, 0 };
		ushort top_id           = self.get_coord(top);
		ushort[4] top_neighbors = g.edges[top_id];

		ushort expected_dist = (ushort)coord.sum();

		bool found_candidate = false;
		foreach (candidate : left_neighbors)
		{
			if (candidate == 0) continue;
			if (!array::contains(top_neighbors, candidate)) continue;

			if (top_left_dist[candidate] == expected_dist)
			{
				assert(!found_candidate, "too many candidates for cell");
				found_candidate = true;
				self.set_coord(coord, candidate);
			}
		}
		assert(found_candidate, "no candidate for cell");
	}
}

fn double[<3>] solve_coord_eq(double[<3>] x, double[<3>] y, double[<3>] v)
{
	// Solve a system of equations 3:
	// A * x[i] + B * y[i] + C for i in {0, 1, 2}

	// Eliminate C on deltas, dx[i] = x[i+1] - x[i], dy and dv analogously for i in {0, 1}
	// This cancels C for a system of two equations:
	// A * dx[i] + B * dy[i] = dv[i] for i in {0, 1}
	// Which can be trivially solved with Cramer's rule

	double[<2>] dx = { x[1] - x[0], x[2] - x[1] };
	double[<2>] dy = { y[1] - y[0], y[2] - y[1] };
	double[<2>] dv = { v[1] - v[0], v[2] - v[1] };
	double d       = dx[0] * dy[1] - dx[1] * dy[0];
	double a       = (dv[0] * dy[1] - dv[1] * dy[0]) / d;
	double b       = (dx[0] * dv[1] - dx[1] * dv[0]) / d;
	double c       = v[0] - a * x[0] - b * y[0];
	return { a, b, c };
}

fn double apply_coord_eq(double x, double y, double[<3>] eq)
{
	return eq[0] * x + eq[1] * y + eq[2];
}


fn void? solve_b(String input)
{
	Graph g = parse_input(input)!;
	assert(g.count_nodes() == 1681, "side length must be 41 to generate grid layouts");

	// Fill out a grid of the nodes

	Layout l;
	l.fill(&g);

	// Extract input coordinates of nodes 1, 2, 3 (known points) and 2026 (unknown point).

	int[<2>][3] known_in;
	int[<2>][3] known_out = { { 47, 30 }, { 29, 59 }, { 56, 35 } };
	int[<2>] unknown_in;

	foreach (row, &cols : l.t)
	{
		foreach (col, node_id : cols)
		{
			int[<2>]* dst;

			if (node_id == 1) dst = &known_in[0];
			if (node_id == 2) dst = &known_in[1];
			if (node_id == 3) dst = &known_in[2];
			if (node_id == 2026) dst = &unknown_in;

			if (dst) *dst = { (int)row, (int)col };
		}
	}

	// Given that coordinates are transformed linearly, we can solve the 3 equations
	double[<3>] x_transform = solve_coord_eq(
		x: { known_in[0][0], known_in[1][0], known_in[2][0] },
		y: { known_in[0][1], known_in[1][1], known_in[2][1] },
		v: { known_out[0][0], known_out[1][0], known_out[2][0] },
	);

	double[<3>] y_transform = solve_coord_eq(
		x: { known_in[0][0], known_in[1][0], known_in[2][0] },
		y: { known_in[0][1], known_in[1][1], known_in[2][1] },
		v: { known_out[0][1], known_out[1][1], known_out[2][1] },
	);

	io::printfn(
		"%d,%d",
		apply_coord_eq(unknown_in[0], unknown_in[1], x_transform),
		apply_coord_eq(unknown_in[0], unknown_in[1], y_transform),
	);
}
