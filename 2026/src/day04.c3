// SPDX-FileCopyrightText: 2026 Mikołaj Kuranowski
// SPDX-License-Identifier: MIT

module aoc2026::day04;
import std::io;

const MAX_INSTRUCTION_LEN = 2048;

fn bool check_instruction(String barcode, String instruction)
{
	assert(instruction.len <= MAX_INSTRUCTION_LEN);
	char[MAX_INSTRUCTION_LEN] substitutions;

	for (uint i = instruction.len; i < barcode.len; ++i)
	{
		uint instruction_idx = i % instruction.len;
		char expected        = instruction[instruction_idx];
		char got             = barcode[i];

		// Apply any '?' substitutions
		if (expected == '?' && substitutions[instruction_idx] != 0)
		{
			expected = substitutions[instruction_idx];
		}

		// Fail a match
		if (got != '?' && expected != '?' && got != expected)
		{
			return false;
		}

		// Force substitutions
		if (expected == '?' && got != '?')
		{
			substitutions[instruction_idx] = got;
		}
	}

	return true;
}

fn uint find_shortest_instruction(String barcode)
{
	for (uint i = 0; i < barcode.len; ++i)
	{
		String instruction = barcode[0..i];
		if (check_instruction(barcode, instruction))
		{
			return instruction.len;
		}
	}

	return barcode.len;
}

fn void? solve_a(String input)
{
	uint result = 0;

	Splitter lines = input.tokenize("\n");
	while (try barcode = lines.next())
	{
		result += find_shortest_instruction(barcode);
	}

	io::printn(result);
}

fn void? solve_b(String input)
{
	String barcode = input.treplace("\n", "");
	uint result    = find_shortest_instruction(barcode);
	io::printn(result);
}
