// SPDX-FileCopyrightText: 2026 Mikołaj Kuranowski
// SPDX-License-Identifier: MIT

module aoc2026::day08;
import aoc2026::util;
import std::collections::pair, std::io, std::math;

excuse INVALID_INPUT;

struct PasswordGenerator (Printable)
{
	String seed;
	ulong start;
	ulong len;
}

fn PasswordGenerator? parse_input(String input)
{
	PasswordGenerator generator;
	Splitter lines = input.tokenize("\n");
	while (try line = lines.next())
	{
		Pair{String, String} parts = line.partition(": ");
		if (parts.first.compare_to_ignore_case("seed") == 0)
		{
			generator.seed = parts.second;
		}
		else if (parts.first.compare_to_ignore_case("password start") == 0)
		{
			generator.start = parts.second.to_ulong()!;
		}
		else if (parts.first.compare_to_ignore_case("password length") == 0)
		{
			generator.len = parts.second.to_ulong()!;
		}
	}

	if (generator.seed.len == 0 || generator.start == 0 || generator.len == 0) return INVALID_INPUT~;
	return generator;
}

fn void? solve_a(String input)
{
	PasswordGenerator generator = parse_input(input)!;
	sz target_len               = (sz)(generator.start - 1 + generator.len);
	DString extended;
	extended.tinit(target_len);
	extended.append(generator.seed);

	for (ulong step = 1; extended.len() < target_len; ++step)
	{
		String substr = extended.str_view()[step - 1:step];
		foreach_r (c : substr) extended.append(c);
	}

	String password = extended.str_view()[generator.start - 1:generator.len];
	io::printn(password);
}

fn char PasswordGenerator.get_zero_based(&self, ulong idx)
{
	// Base recursion case
	if (idx < self.seed.len) return self.seed[idx];

	// Inside the extension, need to figure out to which character we refer to.
	// Notice how the referent depends on the step, and the position within the step (offset):
	// (assuming seed of length 5, abcde)
	// | idx | n  | referent | step | run=step-1 | offset |
	// | 0   | -  |          |      |            |        |
	// | 1   | -  |          |      |            |        |
	// | 2   | -  |          |      |            |        |
	// | 3   | -  |          |      |            |        |
	// | 4   | -  |          |      |            |        |
	// | 5   | 0  | 0        | 1    | 0          | 0      |
	// | 6   | 1  | 2        | 2    | 1          | 1      |
	// | 7   | 2  | 1        | 2    | 1          | 0      |
	// | 8   | 3  | 4        | 3    | 2          | 2      |
	// | 9   | 4  | 3        | 3    | 2          | 1      |
	// | 10  | 5  | 2        | 3    | 2          | 0      |
	// | 11  | 6  | 6        | 4    | 3          | 3      |
	// | 12  | 7  | 5        | 4    | 3          | 2      |
	// | 13  | 8  | 4        | 4    | 3          | 1      |
	// | 14  | 9  | 3        | 4    | 3          | 0      |
	// | 15  | 10 | 8        | 5    | 4          | 4      |
	// And how: referent = step - 1 + offset
	// step, run and offset are both well-known integer sequences with established formulas.
	// step: https://oeis.org/A002024 (inverse of triangle numbers)
	// run: https://oeis.org/A003056
	// offset: https://oeis.org/A025581
	// run and offset are computed based on the step.

	double n        = (double)(idx - self.seed.len);
	double step     = math::floor((1 + math::sqrt(1 + 8 * n)) * 0.5);
	double run      = step - 1;
	double offset   = run * (step * 0.5 + 1) - n;
	double referent = run + offset;
	double ref_int  = referent.nearbyint();

	assert(math::is_approx(referent, ref_int, 1e-6));
	assert(ref_int >= 0);
	return self.get_zero_based((ulong)ref_int);
}

<*
 @require idx > 0
*>
fn char PasswordGenerator.get_one_based(&self, ulong idx) @inline
{
	return self.get_zero_based(idx - 1);
}

fn void? solve_b(String input)
{
	PasswordGenerator generator = parse_input(input)!;
	generator.start += 100000000000000;

	DString password;
	password.tinit((sz)generator.len);
	for (ulong i = 0; i < generator.len; ++i) password.append(generator.get_one_based(generator.start + i));
	io::printn(password);
}
