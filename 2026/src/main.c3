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
	DAY_04A { "04a", &day04::solve_a },
	DAY_04B { "04b", &day04::solve_b },
	DAY_05A { "05a", &day05::solve_a },
	DAY_05B { "05b", &day05::solve_b },
	DAY_06A { "06a", &day06::solve_a },
	DAY_06B { "06b", &day06::solve_b },
	DAY_07A { "07a", &day07a::solve },
	DAY_08A { "08a", &day08::solve_a },
	DAY_08B { "08b", &day08::solve_b },
	DAY_09A { "09a", &day09::solve_a },
	DAY_09B { "09b", &day09::solve_b },
	DAY_10A { "10a", &day10::solve_a },
	DAY_10B { "10b", &day10::solve_b },
	DAY_11A { "11a", &day11::solve_a },
	DAY_11B { "11b", &day11::solve_b },
	DAY_12A { "12a", &day12::solve_a },
}

fn String? load_input(Solution s, bool test = false)
{
	Allocator outer = tmem;
	@pool()
	{
		// Try part-specific file (e.g. "input/04a-test")
		String filename = string::tformat("input/%s%s", s.name, test ? "-test" : "");
		if (try content = io::file::load(outer, filename)) return (String)content;

		// Generic file (e.g. "input/01")
		filename = string::tformat("input/%s%s", s.name[:2], test ? "-test" : "");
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
