// SPDX-FileCopyrightText: 2026 Mikołaj Kuranowski
// SPDX-License-Identifier: MIT
// cSpell: words insn

module aoc2026::day11;
import aoc2026::util;
import std::collections, std::io, std::sort;

enum Operation
{
	ADD,
	SUB,
}

fn long Operation.execute(self, long acc, long arg)
{
	switch (self)
	{
		case ADD: return acc + arg;
		case SUB: return arg - acc;
	}
}

enum Condition
{
	NONE,
	GREATER_THAN,
	LESS_THAN,
}

fn bool Condition.check(self, long acc, long arg)
{
	switch (self)
	{
		case NONE:         return true;
		case GREATER_THAN: return acc > arg;
		case LESS_THAN:    return acc < arg;
	}
}

struct Instruction (Printable)
{
	long arg;
	long check;
	Operation op;
	Condition cond;
}

fn long Instruction.execute(self, long acc)
{
	return self.cond.check(acc, self.check) ? self.op.execute(acc, self.arg) : acc;
}

excuse INVALID_INSTRUCTION;

fn Instruction? parse_instruction(String line)
{
	defer catch io::eprintfn("failed to parse instruction: %s", line);

	@pool(String::size * 16)
	{
		String[] parts = line.tsplit(" ");
		Instruction insn;

		if (parts.len != 5 && parts.len != 9) return INVALID_INSTRUCTION~;
		if (parts[0] != "acc") return INVALID_INSTRUCTION~;
		if (parts[1] != "=") return INVALID_INSTRUCTION~;

		if (parts[3] == "+")
		{
			if (parts[2] != "acc") return INVALID_INSTRUCTION~;
			insn.op = ADD;
			insn.arg = parts[4].to_long()!;
		}
		else if (parts[3] == "-")
		{
			if (parts[4] != "acc") return INVALID_INSTRUCTION~;
			insn.op = SUB;
			insn.arg = parts[2].to_long()!;
		}

		if (parts.len == 9)
		{
			if (parts[5] != "if") return INVALID_INSTRUCTION~;
			if (parts[6] != "acc") return INVALID_INSTRUCTION~;

			if (parts[7] == "<")
			{
				insn.cond = LESS_THAN;
			}
			else if (parts[7] == ">")
			{
				insn.cond = GREATER_THAN;
			}
			else
			{
				return INVALID_INSTRUCTION~;
			}

			insn.check = parts[8].to_long()!;
		}
		else
		{
			insn.cond = NONE;
		}

		return insn;
	};
}

fn List{Instruction}? parse_input(String input)
{
	List{Instruction} program;
	program.tinit(200);

	Splitter lines = input.tokenize("\n");
	while (try line = lines.next())
	{
		program.push(parse_instruction(line)!);
	}

	return program;
}

fn void? solve_a(String input)
{
	List{Instruction} program = parse_input(input)!;
	long acc                  = 2026;
	foreach (insn : program) acc = insn.execute(acc);
	io::printn(acc);
}

fn void? solve_b(String input)
{
	List{Instruction} program = parse_input(input)!;

	List{Range} ranges;
	ranges.init(mem);
	defer ranges.free();
	ranges.push({ 2026, 2026 });

	foreach_r (insn : program)
	{
		List{Range} new_ranges;
		new_ranges.init(mem);
		defer new_ranges.free();

		// Expand each output range into a possibly larger input range(s)
		foreach (r : ranges)
		{
			// Input range which runs the operation (passes the check)
			Range n = {
				.start = insn.op == ADD ? r.start - insn.arg : insn.arg - r.end,
				.end = insn.op == ADD ? r.end - insn.arg : insn.arg - r.start,
			};

			switch (insn.cond) // clamp to the condition range
			{
				case NONE:         (void);
				case LESS_THAN:    n.end = min(n.end, insn.check - 1);
				case GREATER_THAN: n.start = max(n.start, insn.check + 1);
			}

			if (!n.is_empty()) new_ranges.push(n);

			// Input range which doesn't run the operation (fails the check)
			switch (insn.cond)
			{
				case NONE:         n = { 1, 0 }; // invalid range
				case LESS_THAN:    n = { .start = max(r.start, insn.check), .end = r.end };
				case GREATER_THAN: n = { .start = r.start, .end = min(r.end, insn.check) };
			}

			if (!n.is_empty()) new_ranges.push(n);
		}

		// Collapse overlapping ranges
		quicksort(new_ranges.array_view());
		for (sz i = 0; i + 1 < new_ranges.len();)
		{
			if (new_ranges[i + 1].start <= new_ranges[i].end + 1)
			{
				new_ranges[i].end = max(new_ranges[i].end, new_ranges[i + 1].end);
				new_ranges.remove_at(i + 1);
			}
			else
			{
				++i;
			}
		}

		// Remember the range for the next iteration
		@swap(ranges, new_ranges);
	}

	sz result;
	foreach (r : ranges) result += r.len();
	io::printn(result);
}
