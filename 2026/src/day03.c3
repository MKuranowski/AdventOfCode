// SPDX-FileCopyrightText: 2026 Mikołaj Kuranowski
// SPDX-License-Identifier: MIT

module aoc2026::day03;
import std::collections::list, std::io, std::sort;

typedef Tree = int[<2>];

fn bool Tree.less_than(self, Tree other) @operator(<)
{
	return self[0] < other[0] || (self[0] == other[0] && self[1] < other[1]);
}

fn List{Tree} parse_input(String input)
{
	List{Tree} trees;
	trees.tinit(2048);

	Tree pos = { 0, 0 };
	foreach (c : input)
	{
		switch (c)
		{
			case '#':
				trees.push(pos);
				pos = pos + { 0, 1 };

			case '\n':
				pos = { pos[0] + 1, 0 };

			default:
				pos = pos + { 0, 1 };
		}
	}

	return trees;
}

fn bool forest_has(Tree[] forest, Tree tree)
{
	sz idx = sort::binarysearch(forest, tree);
	return idx < forest.len && forest[idx] == tree;
}

fn void? solve_a(String input)
{
	Tree[] forest = parse_input(input).array_view();
	uint count;

	foreach (i, topleft : forest)
	{
		for (sz j = i + 1; j < forest.len && topleft.x == forest[j].x; ++j)
		{
			Tree topright    = forest[j];
			Tree down        = { topright.y - topleft.y, 0 };
			Tree bottomleft  = topleft + down;
			Tree bottomright = topright + down;

			if (forest_has(forest, bottomleft) && forest_has(forest, bottomright))
			{
				count += 1;
			}
		}
	}

	io::printn(count);
}

fn void? solve_b(String input)
{
	Tree[] forest = parse_input(input).array_view();
	uint count;

	foreach (i, first : forest)
	{
		foreach (second : forest[i + 1..])
		{
			Tree delta  = second - first;
			Tree third  = first + { delta.y, -delta.x };
			Tree fourth = third + delta;

			if (forest_has(forest, third) && forest_has(forest, fourth))
			{
				count += 1;
			}
		}
	}

	io::printn(count / 2);
}
