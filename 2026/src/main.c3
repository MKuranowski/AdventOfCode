// SPDX-FileCopyrightText: 2026 Mikołaj Kuranowski
// SPDX-License-Identifier: MIT

module aoc2026;
import std::io;

alias Solver = fn void?(String);

enum Solution : (String name, Solver solver)
{
	DAY_01A { "01a", &day01::solve_a },
	DAY_01B { "01b", &day01::solve_b },
	DAY_02A { "02a", &day02::solve_a },
	DAY_02B { "02b", &day02::solve_b },
	DAY_03A { "03a", &day03::solve_a },
	DAY_03B { "03b", &day03::solve_b },
}

fn String? load_input(Solution s, bool test = false)
{
	Allocator outer = tmem;
	@pool()
	{
		String filename = string::tformat("input/%s%s", s.name[:2], test ? "-test" : "");
		return (String)io::file::load(outer, filename);
	};
}

fn int main(String[] args)
{
	if (args.len != 2 && args.len != 3)
	{
		io::eprintn("Usage: c3c run -- DAY [test]");
		return 2;
	}

	String day = args[1].to_lower_tcopy();
	bool test  = args.len == 3 && args[2].compare_to_ignore_case("test") == 0;

	Solution? solution = Solution::lookup_field(name, day);
	if (catch err = solution)
	{
		io::eprintfn("No solver for day %s", args[1]);
		return 2;
	}

	String? input = load_input(solution, test);
	if (catch err = input)
	{
		io::eprintfn("Failed to load input: %s", err);
		return 2;
	}

	if (catch err = solution.solver(input))
	{
		io::eprintfn("Solver %s failed: %s", solution.name, err);
		return 1;
	}

	return 0;
}
