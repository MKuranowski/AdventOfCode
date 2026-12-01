// SPDX-FileCopyrightText: 2026 Mikołaj Kuranowski
// SPDX-License-Identifier: MIT

module aoc2026::day01;
import std::collections::list;
import std::io;

fn void? solve_a(String input)
{
	uint[1000] counts;

	Splitter lines = input.tokenize("\n");
	while (try line = lines.next())
	{
		uint number = line.to_uint()!;
		assert(number < counts.len);
		counts[number] += 1;
	}

	uint[3] best;
	uint[3] best_counts;

	foreach (num, count : counts)
	{
		if (count >= best_counts[0])
		{
			best[2] = best[1];
			best_counts[2] = best_counts[1];

			best[1] = best[0];
			best_counts[1] = best_counts[0];

			best[0] = (uint)num;
			best_counts[0] = count;
		}
		else if (count >= best_counts[1])
		{
			best[2] = best[1];
			best_counts[2] = best_counts[1];

			best[1] = (uint)num;
			best_counts[1] = count;
		}
		else if (count >= best_counts[2])
		{
			best[2] = (uint)num;
			best_counts[2] = count;
		}
	}

	io::eprintn(best);
	io::eprintn(best_counts);
	io::printn(best[0] * best[1] * best[2]);
}

fn void? solve_b(String input)
{
	uint[1000] counts;

	Splitter lines = input.tokenize("\n");
	while (try line = lines.next())
	{
		uint number = line.to_uint()!;
		assert(number < counts.len);
		counts[number] += 1;
	}

	uint[3] best;
	uint[3] best_counts = { uint::max, uint::max, uint::max };

	foreach (num, count : counts)
	{
		if (count == 0) continue;

		if (count <= best_counts[0])
		{
			best[2] = best[1];
			best_counts[2] = best_counts[1];

			best[1] = best[0];
			best_counts[1] = best_counts[0];

			best[0] = (uint)num;
			best_counts[0] = count;
		}
		else if (count <= best_counts[1])
		{
			best[2] = best[1];
			best_counts[2] = best_counts[1];

			best[1] = (uint)num;
			best_counts[1] = count;
		}
		else if (count <= best_counts[2])
		{
			best[2] = (uint)num;
			best_counts[2] = count;
		}
	}

	io::eprintn(best);
	io::eprintn(best_counts);
	io::printn(best[0] * best[1] * best[2]);
}
