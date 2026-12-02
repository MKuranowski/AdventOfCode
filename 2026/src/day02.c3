// SPDX-FileCopyrightText: 2026 Mikołaj Kuranowski
// SPDX-License-Identifier: MIT

module aoc2026::day02;
import aoc2026::util;
import std::collections::list, std::collections::enummap, std::io;

enum Waypoint : (char letter)
{
	RED    { 'r' },
	ORANGE { 'o' },
	YELLOW { 'y' },
	GREEN  { 'g' },
	BLUE   { 'b' },
	VIOLET { 'v' },
}

fn uint dist(Waypoint src, Waypoint dst)
{
	uint d = (uint)util::emod((int)dst - (int)src, (int)Waypoint::len);
	return d == 0 ? Waypoint::len : d;
}

fn Waypoint Waypoint.next(self)
{
	return Waypoint::from_ordinal((self.ordinal + 1) % (int)Waypoint::len);
}

fn Waypoint Waypoint.previous(self)
{
	return Waypoint::from_ordinal(util::emod(self.ordinal - 1, Waypoint::len));
}


fn List{Waypoint}? parse_input(String input)
{
	List{Waypoint} waypoints;
	waypoints.tinit(input.len);

	foreach (c : input)
	{
		if (try w = Waypoint::lookup_field(letter, c))
		{
			waypoints.push(w);
		}
	}

	return waypoints;
}

fn void? solve_a(String input)
{
	List{Waypoint} waypoints = parse_input(input)!;
	Waypoint current         = RED;
	uint distance            = 0;

	foreach (waypoint : waypoints.array_view())
	{
		distance += dist(current, waypoint);
		current = waypoint;
	}

	io::printn(distance);
}

fn void? solve_b(String input)
{
	EnumMap{Waypoint, uint} available;
	foreach (w : parse_input(input)!.array_view()) available[w] += 1;

	Waypoint current = RED;
	uint distance    = 0;
	bool done        = false;
	while (!done)
	{
		// Try to loop around the current waypoint, as that gives the largest step
		distance += available[current] * (uint)Waypoint::len;
		available[current] = 0;

		// Try to go to the furthest waypoint
		done = true;
		for (Waypoint candidate = current.previous(); done && candidate != current; candidate = candidate.previous())
		{
			if (available[candidate] > 0)
			{
				available[candidate] -= 1;
				distance += dist(current, candidate);

				current = candidate;
				done = false;
			}
		}
	}

	io::printn(distance);
}
