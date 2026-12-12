// SPDX-FileCopyrightText: 2026 Mikołaj Kuranowski
// SPDX-License-Identifier: MIT

module aoc2026::day12;
import aoc2026::util;
import std::collections, std::io, std::math;

excuse INVALID_INPUT;

struct Room
{
	Grid{char} recursive;
	Grid{char} mundane;
}

fn void Room.free(&self)
{
	self.recursive.free();
	self.mundane.free();
}

enum Edge : (Edge opposite, ichar[<2>] delta)
{
	TOP    { BOTTOM, { -1, 0 } },
	LEFT   { RIGHT, { 0, -1 } },
	BOTTOM { TOP, { 1, 0 } },
	RIGHT  { LEFT, { 0, 1 } },
}

fn sz[<2>] Edge.fill_coords(self, sz stride, sz it) @inline
{
	switch (self)
	{
		case TOP:    return { 0, it };
		case LEFT:   return { it, 0 };
		case BOTTOM: return { stride - 1, it };
		case RIGHT:  return { it, stride - 1 };
	}
}

fn sz[<2>] Edge.door_coords(self, sz stride) @inline => self.fill_coords(stride, stride / 2);

fn Grid{char}? parse_grid(String input)
{
	sz stride   = input.index_of_char('\n')!;
	String flat = input.replace(mem, "\n", "");
	defer catch alloc::free(mem, flat);
	if (flat.len != stride * stride) return INVALID_INPUT~;

	Grid{char} g;
	g.init_wrapping_array(mem, (char[])flat, stride);
	return g;
}

fn Pair{char, Room}? parse_input_room(String block)
{
	char name;
	Room contents;

	defer catch contents.free();
	defer catch io::eprintf("== Invalid Room ==\n%s\n", block);

	Splitter parts = block.tokenize("\n\n");

	String name_part = parts.next()!;
	if (name_part.len != 9 || name_part[0:6] != "Room \"" || name_part[7:2] != "\":") return INVALID_INPUT~;
	name = name_part[6];

	String recursive_part = parts.next()!;
	contents.recursive = parse_grid(recursive_part)!;

	String mundane_part = parts.next()!;
	contents.mundane = parse_grid(mundane_part)!;

	if (try parts.next()) return INVALID_INPUT~;

	return { name, contents };
}

fn HashMap{char, Room}? parse_input(String input)
{
	HashMap{char, Room} rooms;
	rooms.init(mem, 36);

	defer catch rooms.free();
	defer catch foreach (room : rooms.value_iter()) room.free();

	Splitter blocks = input.tokenize("\n\n\n");
	while (try block = blocks.next())
	{
		Pair{char, Room} room = parse_input_room(block)!;
		rooms[room.first] = room.second;
	}

	return rooms;
}

struct SolverCacheKey
{
	char room;
	Edge start;
	Edge end;
	char level;
}

fn bool SolverCacheKey.eq(self, SolverCacheKey o) @inline @operator(==)
{
	return self.room == o.room && self.start == o.start && self.end == o.end && self.level == o.level;
}

fn uint SolverCacheKey.hash(
	self
) @inline => ((char[4]) { self.room, (char)self.start, (char)self.end, self.level }).hash();

struct Solver
{
	HashMap{char, Room} rooms;
	HashMap{SolverCacheKey, ulong} cache;
}

fn void Solver.init(&self, Allocator allocator)
{
	self.rooms.init(allocator);
	self.cache.init(allocator);
}

fn void Solver.free(&self)
{
	foreach (room : self.rooms.value_iter()) room.free();
	self.rooms.free();
	self.cache.free();
}

<*
 @require self[0] >= ichar::min
 @require self[0] <= ichar::max
 @require self[1] >= ichar::min
 @require self[1] <= ichar::max
*>
fn ichar[<2>] sz[<2>].compact(self) => { (ichar)self[0], (ichar)self[1] };

fn sz[<2>] ichar[<2>].expand(self) => { self[0], self[1] };

struct State (Printable)
{
	ichar[<2>] at;
	Edge from;
}

fn sz? State.to_format(&self, Formatter* f) @dynamic
{
	return f.printf("{ .at = %s, .from = %s }", self.at, self.from);
}

fn bool State.eq(self, State o) @inline @operator(==) => self.at == o.at && self.from == o.from;

macro uint State.hash(self) => ((ichar[3]) { self.at.x, self.at.y, (ichar)self.from }).hash();

struct AStarQueueItem
{
	ulong distance;
	ulong score;
	State state;
}

fn bool AStarQueueItem.less(self, AStarQueueItem other) @inline => self.score < other.score;

fn ulong astar_score(ichar[<2>] at, Edge from, Edge end, char end_idx, ichar end_value, sz stride, char level)
{
	ulong delta = (ulong)math::abs(end_value - at[end_idx]);
	if (level == 0 || delta == 0) return delta;

	ulong subroom_size = 1;
	for (char i = 0; i < level; ++i) subroom_size *= (ulong)stride;

	return from == end.opposite ? delta * subroom_size - 1 : (delta - 1) * subroom_size;
}

fn ulong? Solver.find_shortest_path(&self, char room, Edge start, Edge end, char level)
{
	Room* r       = self.rooms.get_ref(room)!!;
	Grid{char}* g = level == 0 ? &r.mundane : &r.recursive;
	assert(g.rows() == g.cols());

	// NOTE: In the recursive case, the distance at particular coords is the cost of reaching that tile.
	//       So, to move out to another room at this level we need one more step, effectively overflowing coords.

	PriorityQueue{AStarQueueItem} queue;
	queue.init(mem, 512);
	defer queue.free();

	HashMap{State, ulong} distances;
	distances.init(mem, 512);
	defer distances.free();

	// Compute the end condition
	char end_idx    = (end == TOP || end == BOTTOM) ? 0 : 1;
	ichar end_value = level == 0
		? ((end == TOP || end == LEFT) ? 0 : (ichar)g.stride - 1)
		: ((end == TOP || end == LEFT) ? -1 : (ichar)g.stride);

	// Find initial states
	for (sz i = 0; i < g.stride; ++i)
	{
		sz[<2>] coords = start.fill_coords(g.stride, i).compact();
		if (g.get(coords) == '#') continue; // allow starts at recursive tiles or '.'
		State start_state = { .at = coords.compact(), .from = start };
		ulong score       = astar_score(start_state.at, start_state.from, end, end_idx, end_value, g.stride, level);

		distances.set(start_state, 0);
		queue.push({ .distance = 0, .score = score, .state = start_state });
	}

	// Run the A* search
	while (try elem = queue.pop())
	{
		if (elem.distance > (distances.get(elem.state) ?? ulong::max)) continue;

		// Check if we're at the end
		if (elem.state.at[end_idx] == end_value) return elem.distance;

		char at_sym = g.get(elem.state.at);
		assert(level == 0 ? at_sym == '.' : at_sym.is_alnum());

		// Try to move to neighbors
		foreach (direction : Edge::values)
		{
			// Don't backtrack, that's stupid
			if (elem.state.from == direction) continue;

			AStarQueueItem next;
			next.state.at = elem.state.at + direction.delta;
			next.state.from = direction.opposite;

			// Don't move onto a wall or out of bounds, except if that out of bounds is the goal
			char next_sym = g.get_or(next.state.at, '#');
			if (next_sym == '#' && !(level > 0 && next.state.at[end_idx] == end_value)) continue;

			// Compute the cost of moving in that direction
			next.distance = elem.distance;
			if (level > 0)
			{
				ulong delta = self.solve(at_sym, elem.state.from, direction, level - 1);
				if (delta == ulong::max) continue; // can't move towards that direction
				next.distance += delta;
				if (next.state.at[end_idx] != end_value) ++next.distance;
			}
			else
			{
				++next.distance;
			}

			// Check if that's the cheapest way of moving into that state
			if (next.distance < distances.get(next.state) ?? ulong::max)
			{
				next.score = next.distance + astar_score(
					next.state.at,
					next.state.from,
					end,
					end_idx,
					end_value,
					g.stride,
					level
				);
				queue.push(next);
				distances.set(next.state, next.distance);
			}
		}
	}

	return NOT_FOUND~;
}

fn ulong Solver.solve(&self, char room, Edge start, Edge end, char level)
{
	SolverCacheKey k = { room, start, end, level };
	if (try cached = self.cache.get(k)) return cached;

	ulong d = self.find_shortest_path(room, start, end, level) ?? ulong::max;
	self.cache.set(k, d);
	return d;
}

fn void? solve_a(String input)
{
	Solver s;
	s.init(mem);
	defer s.free();
	s.rooms = parse_input(input)!;

	ulong result = s.solve('T', LEFT, RIGHT, 9);
	io::printn(result);
}
