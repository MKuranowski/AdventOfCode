// SPDX-FileCopyrightText: 2026 Mikołaj Kuranowski
// SPDX-License-Identifier: MIT

module aoc2026::day10;
import aoc2026::util;
import std::collections, std::io, std::math;

excuse MISALIGNED_INPUT_GRID;

enum Symbol : (char letter, bool walkable)
{
	PATH    { '.', true },
	CRYSTAL { '#', false },
	ROBOT   { '@', true },
	SHELTER { 'S', true },
}

alias Region = Grid{Symbol};
alias Regions = FixedList{Region, 6};
alias Coords = char[<2>];

<*
 Compats a sz[<2>] to char[<2>]

 @require self[0] >= char::min, self[0] <= char::max
 @require self[1] >= char::min, self[1] <= char::max
*>
fn Coords sz[<2>].to_coords(self) @inline => { (char)self[0], (char)self[1] };

fn Regions? parse_input(String input)
{
	Regions regions;

	Splitter chunks = input.tokenize("\n\n");
	while (try chunk = chunks.next())
	{
		List{Symbol} symbols;
		symbols.tinit(5000);
		sz stride;

		Splitter lines = chunk.tokenize("\n");
		while (try line = lines.next())
		{
			if (stride == 0) stride = line.len;
			if (line.len != stride) return MISALIGNED_INPUT_GRID~;

			foreach (c : line)
			{
				Symbol sym = Symbol::lookup_field(letter, c)!;
				symbols.push(sym);
			}
		}

		Region region;
		region.init_wrapping_array(symbols.allocator, symbols.array_view(), stride);
		regions.push(region);
	}

	return regions;
}

fn void Region.dump(&self)
{
	foreach (cols : self.row_view())
	{
		foreach (sym : cols) io::eprintf("%c", sym.letter);
		io::eprintn();
	}
}

fn Pair{Coords, ushort}? Region.find_closest_shelter(&self, Coords start)
{
	assert(self.get(start).walkable);

	@pool()
	{
		Deque{Coords} queue;
		queue.tinit(512);
		queue.push(start);

		HashMap{Coords, ushort} distances;
		distances.tinit(512);
		distances.set(start, 0);

		while (try at = queue.pop_first())
		{
			ushort dist_to_at = distances.get(at)!!;
			if (self.get(at) == SHELTER) return { at, dist_to_at };

			Coords[4] neighbors = { at + { 0, 1 }, at - { 0, 1 }, at + { 1, 0 }, at - { 1, 0 } };
			foreach (neighbor : neighbors)
			{
				if (!self.is_valid_index(neighbor) || !self.get(neighbor).walkable || distances.has_key(neighbor))
				{
					continue;
				}

				distances.set(neighbor, dist_to_at + 1);
				queue.push(neighbor);
			}
		}
	};

	return NOT_FOUND~;
}

fn void? solve_a(String input)
{
	Regions regions = parse_input(input)!;
	sz result       = 1;
	foreach (&region : regions)
	{
		sz total_moves;
		util::@foreach_match(region.entries, fn bool (Symbol s) => s == ROBOT ; sz offset, Symbol sym)
		{
			assert(sym == ROBOT);
			Coords c     = region.to_index(offset).to_coords();
			ushort moves = region.find_closest_shelter(c)!.second;
			total_moves += moves;
		};

		result *= total_moves;
	}

	io::printn(result);
}

const MAX_ROBOTS = 12;
alias State = FixedList{char, 2 * MAX_ROBOTS};

macro uint State.hash(State s) => s.array_view().hash();

struct AStarQueueItem
{
	State s;
	uint distance;
	uint score;
}

fn bool AStarQueueItem.less(self, AStarQueueItem other) => self.score < other.score;

fn void AStarQueueItem.update_score(&self, State ends)
{
	assert(self.s.size > 0);
	assert(self.s.size % 2 == 0);
	assert(self.s.size == ends.size);

	// A* Heuristic - minimal number of moves that we'd have to perform to reach the shelter.
	// Robot that's further away would have to perform as many moves as its manhattan distance
	// to its end location; so we use that.
	// NOTE: This could be improved by using actual distances by pre-computing a table
	// for each shelter, but basic manhattan distance is good enough.

	self.score = self.distance;
	for (sz robot = 0; robot < self.s.size; robot += 2)
	{
		int[<2>] at  = { self.s[robot], self.s[robot + 1] };
		int[<2>] end = { ends[robot], ends[robot + 1] };
		uint to_end  = (uint)(math::abs(end - at).sum());
		uint score   = self.distance + to_end;
		self.score = max(self.score, score);
	}
}

fn uint? Region.find_min_instructions(&self)
{
	State starts;
	State ends;

	util::@foreach_match(self.entries, fn bool (Symbol s) => s == ROBOT ; sz offset, Symbol sym)
	{
		assert(sym == ROBOT);
		Coords start = self.to_index(offset).to_coords();
		Coords end   = self.find_closest_shelter(start)!.first;

		starts.push(start[0]);
		starts.push(start[1]);
		ends.push(end[0]);
		ends.push(end[1]);
	};

	AStarQueueItem initial_state = { .s = starts, .distance = 0 };
	initial_state.update_score(ends);

	@pool()
	{
		PriorityQueue{AStarQueueItem} queue;
		queue.tinit(1024);
		queue.push(initial_state);

		HashMap{State, uint} distances;
		distances.tinit(1024);
		distances.set(starts, 0);

		while (try at = queue.pop())
		{
			uint at_dist = distances.get(at.s)!!;
			if (at.s.array_view() == ends.array_view()) return at_dist;

			// Expend the current state by performing the moves
			State[4] neighbors = { at.s, at.s, at.s, at.s };
			foreach (i, &neighbor : neighbors)
			{
				bool second_coord = (bool)(i & 0b10);
				bool subtract     = (bool)(i & 0b01);

				// Try to move each robot
				for (sz robot = 0; robot < neighbor.size; robot += 2)
				{
					Coords coords = { neighbor.get(robot), neighbor.get(robot + 1) };
					coords[second_coord ? 1 : 0] += subtract ? (char)-1 : 1;

					// Check if the move was valid
					if (self.get_or(coords, CRYSTAL).walkable)
					{
						neighbor.set(robot, coords[0]);
						neighbor.set(robot + 1, coords[1]);
					}
				}
			}

			// Try to push the new state to the queue
			foreach (neighbor : neighbors)
			{
				AStarQueueItem new_item = { .s = neighbor, .distance = at_dist + 1 };
				if (new_item.distance < distances.get(new_item.s) ?? uint::max)
				{
					new_item.update_score(ends);
					distances.set(new_item.s, new_item.distance);
					queue.push(new_item);
				}
			}
		}
	};

	return NOT_FOUND~;
}


fn void? solve_b(String input)
{
	Regions regions = parse_input(input)!;
	sz result       = 1;
	foreach (i, &region : regions)
	{
		sz moves = region.find_min_instructions()!;
		io::eprintfn("region=%s\tmoves=%s", i, moves);
		result *= moves;
	}
	io::printn(result);
}
