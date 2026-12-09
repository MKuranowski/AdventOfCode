// SPDX-FileCopyrightText: 2026 Mikołaj Kuranowski
// SPDX-License-Identifier: MIT

module aoc2026::day09;
import aoc2026::util;
import std::collections::list, std::collections::set, std::collections::enummap, std::io, std::math::vector;

excuse MISALIGNED_INPUT_GRID;

enum Direction : (Direction flip, sz[<2>] offset)
{
	TOP    { BOTTOM, { -1, 0 } },
	RIGHT  { LEFT, { 0, 1 } },
	BOTTOM { TOP, { 1, 0 } },
	LEFT   { RIGHT, { 0, -1 } },
}

fn Symbol Direction.symbol_linking(self, Direction to)
{
	switch (self)
	{
		case TOP:
			switch (to)
			{
				case TOP:    unreachable("can't link TOP-TOP");
				case RIGHT:  return TRACE_BOTTOMLEFT;
				case BOTTOM: return TRACE_VERTICAL;
				case LEFT:   return TRACE_BOTTOMRIGHT;
			}

		case RIGHT:
			switch (to)
			{
				case TOP:    return TRACE_BOTTOMLEFT;
				case RIGHT:  unreachable("can't link RIGHT-RIGHT");
				case BOTTOM: return TRACE_TOPLEFT;
				case LEFT:   return TRACE_HORIZONTAL;
			}

		case BOTTOM:
			switch (to)
			{
				case TOP:    return TRACE_VERTICAL;
				case RIGHT:  return TRACE_TOPLEFT;
				case BOTTOM: unreachable("can't link BOTTOM-BOTTOM");
				case LEFT:   return TRACE_TOPRIGHT;
			}

		case LEFT:
			switch (to)
			{
				case TOP:    return TRACE_BOTTOMRIGHT;
				case RIGHT:  return TRACE_HORIZONTAL;
				case BOTTOM: return TRACE_TOPRIGHT;
				case LEFT:   unreachable("can't link LEFT-LEFT");
			}
	}
}

enum Maybe
{
	MAYBE,
	YES,
	NO,
}

fn Maybe bool.to_maybe(self) => self ? YES : NO;

enum Symbol : (char letter, String pretty_letter, usz base_cost)
{
	OBSTRUCTION       { '#', "▓", 0 },
	TRACE_DAMAGED     { '.', "·", 0 },
	TRACE_VERTICAL    { '|', "│", 2 },
	TRACE_HORIZONTAL  { '-', "─", 3 },
	TRACE_TOPLEFT     { 'F', "┌", 5 },
	TRACE_TOPRIGHT    { '7', "┐", 7 },
	TRACE_BOTTOMLEFT  { 'L', "└", 11 },
	TRACE_BOTTOMRIGHT { 'J', "┘", 13 },
}

fn Maybe Symbol.links(self, Direction d)
{
	switch (self)
	{
		case OBSTRUCTION:
			return NO;
		case TRACE_DAMAGED:
			return MAYBE;
		case TRACE_VERTICAL:
			return (d == TOP || d == BOTTOM).to_maybe();
		case TRACE_HORIZONTAL:
			return (d == LEFT || d == RIGHT).to_maybe();
		case TRACE_TOPLEFT:
			return (d == BOTTOM || d == RIGHT).to_maybe();
		case TRACE_TOPRIGHT:
			return (d == BOTTOM || d == LEFT).to_maybe();
		case TRACE_BOTTOMLEFT:
			return (d == TOP || d == RIGHT).to_maybe();
		case TRACE_BOTTOMRIGHT:
			return (d == TOP || d == LEFT).to_maybe();
	}
}

fn Grid{Symbol}? parse_input(String input)
{
	List{Symbol} positions;
	positions.tinit(19600);
	sz stride;

	Splitter lines = input.tokenize("\n");
	while (try line = lines.next())
	{
		if (stride == 0) stride = line.len;
		if (line.len != stride) return MISALIGNED_INPUT_GRID~;

		foreach (c : line)
		{
			Symbol p = Symbol::lookup_field(letter, c)!;
			positions.push(p);
		}
	}

	Grid{Symbol} grid;
	grid.init_wrapping_array(positions.allocator, positions.array_view(), stride);
	return grid;
}

fn void Grid{Symbol}.dump(&self, bool pretty = false, sz[<2>] highlight = { -1, -1 })
{
	foreach (row, cols : self.row_view())
	{
		foreach (col, sym : cols)
		{
			String format = highlight == { row, col } ? "\x1B[41m%s\x1B[0m" : "%s";
			String letter = pretty ? sym.pretty_letter : (String) { sym.letter };
			io::eprintf(format, letter);
		}
		io::eprintn();
	}
}

fn sz Grid{Symbol}.printing_cost(&self)
{
	sz cost;
	foreach (row, cols : self.row_view())
	{
		foreach (col, sym : cols)
		{
			sz pos_factor  = ((sz[<2>])({ row + 1, col }) * { 1, 1000 }).sum();
			sz symbol_cost = pos_factor * (sz)sym.base_cost;
			cost += symbol_cost;
		}
	}
	return cost;
}

fn void Grid{Symbol}.fill_obvious(&self)
{
	while (true)
	{
		bool changed;

		foreach (row, cols : self.row_view())
		{
			foreach (col, &sym : cols)
			{
				if (*sym != TRACE_DAMAGED) continue; // only substitute damaged traces

				Maybe top    = self.get_or({ row - 1, col }, OBSTRUCTION).links(BOTTOM);
				Maybe bottom = self.get_or({ row + 1, col }, OBSTRUCTION).links(TOP);
				Maybe left   = self.get_or({ row, col - 1 }, OBSTRUCTION).links(RIGHT);
				Maybe right  = self.get_or({ row, col + 1 }, OBSTRUCTION).links(LEFT);

				char pos_changes;

				if ((top == YES && bottom == YES) || (left == NO && right == NO))
				{
					*sym = TRACE_VERTICAL;
					++pos_changes;
				}

				if ((left == YES && right == YES) || (top == NO && bottom == NO))
				{
					*sym = TRACE_HORIZONTAL;
					++pos_changes;
				}

				if ((bottom == YES && right == YES) || (top == NO && left == NO))
				{
					*sym = TRACE_TOPLEFT;
					++pos_changes;
				}

				if ((bottom == YES && left == YES) || (top == NO && right == NO))
				{
					*sym = TRACE_TOPRIGHT;
					++pos_changes;
				}

				if ((top == YES && right == YES) || (bottom == NO && left == NO))
				{
					*sym = TRACE_BOTTOMLEFT;
					++pos_changes;
				}

				if ((top == YES && left == YES) || (bottom == NO && right == NO))
				{
					*sym = TRACE_BOTTOMRIGHT;
					++pos_changes;
				}

				assert(pos_changes <= 1, "too many valid symbols");
				changed = changed || pos_changes;
			}
		}

		if (!changed) break;
	}
}

fn void? solve_a(String input)
{
	Grid{Symbol} g = parse_input(input)!;
	g.fill_obvious();
	g.dump(pretty: false);
	io::printn(g.printing_cost());
}

fn sz[<2>][2] Symbol.neighbors(self, sz[<2>] at)
{
	switch (self)
	{
		case TRACE_VERTICAL:    return { at - { 1, 0 }, at + { 1, 0 } };
		case TRACE_HORIZONTAL:  return { at - { 0, 1 }, at + { 0, 1 } };
		case TRACE_TOPLEFT:     return { at + { 1, 0 }, at + { 0, 1 } };
		case TRACE_TOPRIGHT:    return { at + { 1, 0 }, at - { 0, 1 } };
		case TRACE_BOTTOMLEFT:  return { at - { 1, 0 }, at + { 0, 1 } };
		case TRACE_BOTTOMRIGHT: return { at - { 1, 0 }, at - { 0, 1 } };
		default:                unreachable("visiting an invalid symbol");
	}
}

fn sz Grid{Symbol}.loop_len(&self, sz[<2>] start)
{
	Symbol start_sym = self.get_or(start, OBSTRUCTION);
	if (start_sym == OBSTRUCTION || start_sym == TRACE_DAMAGED) return -1;

	sz[<2>][2] start_neighbors = start_sym.neighbors(start);
	sz[<2>] prev               = start;
	sz[<2>] curr               = start_neighbors[0];
	sz len                     = 1;

	while (curr != start)
	{
		Symbol sym = self.get_or(curr, OBSTRUCTION);
		if (sym == OBSTRUCTION || sym == TRACE_DAMAGED) return -1;

		sz[<2>][2] neighbors = sym.neighbors(curr);
		sz[<2>] next;
		if (neighbors[0] == prev)
		{
			next = neighbors[1];
		}
		else if (neighbors[1] == prev)
		{
			next = neighbors[0];
		}
		else
		{
			return -1;
		}

		prev = curr;
		curr = next;
		++len;
	}

	return prev == start_neighbors[1] ? len : -1;
}

fn bool Grid{Symbol}.visits_all(&self, sz[<2>] start = { 0, 0 })
{
	sz to_visit = array::@reduce(self.entries, (sz)0, fn (acc, elem, idx) => acc + (sz)(elem != OBSTRUCTION));
	return self.loop_len(start) == to_visit;
}

struct SnakeState
{
	Grid{Symbol} g;
	ushort to_fill;
	char[<2>] at;
}

fn SnakeState initial_snake_state(Allocator allocator, Grid{Symbol} g)
{
	SnakeState s;
	s.g = g.duplicate(allocator);

	foreach (row, cols : s.g.row_view())
	{
		foreach (col, sym : cols)
		{
			if (sym == TRACE_DAMAGED)
			{
				++s.to_fill;
				if (s.at == { 0, 0 }) s.at = { (char)row, (char)col };
			}
		}
	}

	return s;
}

fn void SnakeState.free(&self) @inline => self.g.free();

fn bool SnakeState.is_done(&self) @inline => self.to_fill == 0;

fn SnakeState SnakeState.duplicate(
	&self
) @inline => {
	.g = self.g.duplicate(self.g.allocator),
	.to_fill = self.to_fill,
	.at = self.at,
};

fn void SnakeState.link(&self, Direction from, Direction to)
{
	sz[<2>] at     = { self.at[0], self.at[1] };
	Symbol* at_sym = self.g.get_ref(at);

	sz[<2>] from_pos = at + from.offset;
	Symbol from_sym  = self.g.get_or(from_pos, OBSTRUCTION);

	sz[<2>] to_pos = at + to.offset;
	Symbol to_sym  = self.g.get_or(to_pos, OBSTRUCTION);

	if (*at_sym != TRACE_DAMAGED || from_sym.links(from.flip) == NO || to_sym.links(to.flip) == NO)
	{
		self.g.dump(pretty: true, highlight: at);
		io::eprintfn("at %s\tfrom %s\tto %s", at, from, to);
		unreachable("attempt to place invalid link");
	}

	*at_sym = from.symbol_linking(to);
	self.to_fill -= 1;
	self.at = { (char)to_pos[0], (char)to_pos[1] };

	// Find a new starting position
	if (to_sym != TRACE_DAMAGED && self.to_fill > 0)
	{
		sz offset = array::index_of(self.g.entries, Symbol.TRACE_DAMAGED)!!;
		self.at[0] = (char)(offset / self.g.stride);
		self.at[1] = (char)(offset % self.g.stride);
	}
}

fn SnakeState SnakeState.linked(&self, Direction from, Direction to)
{
	SnakeState new = self.duplicate();
	new.link(from, to);
	return new;
}

fn void Grid{Symbol}.fill_snake(&self)
{
	List{SnakeState} queue;
	queue.init(mem);
	defer queue.free();
	defer foreach (&state : queue) state.free();

	queue.push(initial_snake_state(mem, *self));
	while (try state = queue.pop())
	{
		defer state.free();

		assert(!state.is_done(), "done state should not be pushed to the queue");
		sz[<2>] idx = { state.at[0], state.at[1] };
		if (state.g.get(idx) != TRACE_DAMAGED)
		{
			state.g.dump(pretty: true, highlight: idx);
			io::eprintfn("at %s", idx);
			unreachable("only damaged traces can be continued");
		}

		EnumMap{Direction, Maybe} links;
		links[TOP] = state.g.get_or(idx - { 1, 0 }, OBSTRUCTION).links(BOTTOM);
		links[BOTTOM] = state.g.get_or(idx + { 1, 0 }, OBSTRUCTION).links(TOP);
		links[LEFT] = state.g.get_or(idx - { 0, 1 }, OBSTRUCTION).links(RIGHT);
		links[RIGHT] = state.g.get_or(idx + { 0, 1 }, OBSTRUCTION).links(LEFT);

		char anchors    = array::@reduce(links.values, (char)0, fn (acc, elem, idx) => acc + (char)(elem == YES));
		char candidates = array::@reduce(links.values, (char)0, fn (acc, elem, idx) => acc + (char)(elem == MAYBE));

		// There are two cases when expanding the snake:
		// Either we are forced to link two anchors, or we have one anchor, which we can link to any of the candidates.
		// Anything else is a contradiction, like 4 anchors require a +, which is invalid; and so on.
		char pushed_states;
		if (anchors == 2)
		{
			Direction d1 = (Direction)array::index_of(links.values, Maybe.YES)!!;
			Direction d2 = (Direction)array::rindex_of(links.values, Maybe.YES)!!;
			assert(d1 != d2);
			SnakeState new = state.linked(d1, d2);
			if (new.is_done())
			{
				if (new.g.visits_all(idx))
				{
					self.entries[..] = new.g.entries[..];
					new.free();
					return;
				}
				else
				{
					// all traces linked, but they don't form a single loop - invalid state, skip
					new.free();
				}
			}
			else if (new.g.loop_len(idx) == -1)
			{
				queue.push(new);
			}
			else
			{
				new.free();
			}
		}
		else if (anchors == 1)
		{
			Direction from = (Direction)array::index_of(links.values, Maybe.YES)!!;
			foreach (i, value : links.values)
			{
				if (value != MAYBE) continue;
				Direction to = (Direction)i;

				SnakeState new = state.linked(from, to);
				if (new.is_done())
				{
					if (new.g.visits_all(idx))
					{
						self.entries[..] = new.g.entries[..];
						new.free();
						return;
					}
					else
					{
						// all traces linked, but they don't form a single loop - invalid state, skip
						new.free();
					}
				}
				else if (new.g.get(new.at) == TRACE_DAMAGED && new.g.loop_len(idx) == -1)
				{
					queue.push(new);
				}
				else
				{
					new.free();
				}
			}
		}
		else if (anchors == 0)
		{
			foreach (i, v1 : links.values)
			{
				if (v1 != MAYBE) continue;
				for (sz j = i + 1; j < links.values.len; ++j)
				{
					if (links.values[j] != MAYBE) continue;
					Direction d1 = (Direction)i;
					Direction d2 = (Direction)j;

					SnakeState new = state.linked(d1, d2);
					if (new.is_done())
					{
						if (new.g.visits_all(idx))
						{
							self.entries[..] = new.g.entries[..];
							new.free();
							return;
						}
						else
						{
							// all traces linked, but they don't form a single loop - invalid state, skip
							new.free();
						}
					}
					else if (new.g.loop_len(idx) == -1)
					{
						queue.push(new);
					}
					else
					{
						new.free();
					}
				}
			}
		}
	}

	unreachable("no solution");
}

fn void? solve_b(String input)
{
	Grid{Symbol} g = parse_input(input)!;
	g.fill_obvious();
	g.fill_snake();
	g.dump(pretty: true);
	io::printn(g.printing_cost());
}
