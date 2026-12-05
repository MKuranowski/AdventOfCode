// SPDX-FileCopyrightText: 2026 Mikołaj Kuranowski
// SPDX-License-Identifier: MIT

module aoc2026::day05;
import aoc2026::util;
import std::collections::list, std::collections::set, std::io;

const LIMIT = 9999;
excuse INVALID_BUTTON;

enum ButtonKind
{
	APPEND,
	MULTIPLY,
	DIVIDE,
	REPLACE,
	OCTAL,
	BACKSPACE,
}

struct Button (Printable)
{
	ButtonKind kind;
	uint a;
	uint b;
}

fn sz? Button.to_format(&self, io::Formatter* f) @dynamic
{
	switch (self.kind)
	{
		case APPEND:
			return f.printf("[%d]", self.a);
		case MULTIPLY:
			return f.printf("[*%d]", self.a);
		case DIVIDE:
			return f.printf("[/%d]", self.a);
		case REPLACE:
			return f.printf("[%d->%d]", self.a, self.b);
		case OCTAL:
			return f.print("[oct]");
		case BACKSPACE:
			return f.print("[bksp]");
	}
}

fn Button? parse_button(String input)
{
	if (input.len < 2 || input[0] != '[' || input[input.len - 1] != ']') return INVALID_BUTTON~;
	String content = input[1..input.len - 2];

	if (content == "bksp")
	{
		return { .kind = BACKSPACE };
	}
	else if (content == "oct")
	{
		return { .kind = OCTAL };
	}
	else if (content.len == 4 && content[1] == '-' && content[2] == '>')
	{
		return {
			.kind = REPLACE,
			.a = content[0:1].to_uint()!,
			.b = content[3:1].to_uint()!,
		};
	}
	else if (content[0] == '/')
	{
		return { .kind = DIVIDE, .a = content[1..].to_uint()! };
	}
	else if (content[0] == '*')
	{
		return { .kind = MULTIPLY, .a = content[1..].to_uint()! };
	}
	else
	{
		return { .kind = APPEND, .a = content.to_uint()! };
	}
}

fn uint Button.press(&self, uint display, uint limit = LIMIT)
{
	uint result;
	switch (self.kind)
	{
		case APPEND:
			result = display * 10 + self.a;

		case MULTIPLY:
			result = display * self.a;

		case DIVIDE:
			result = display / self.a;

		case REPLACE:
			if (display == 0 && self.a == 0)
			{
				result = self.b; // empty screen edge case
			}
			else
			{
				uint display_slice = display;
				uint multiplier    = 1;

				while (display_slice > 0)
				{
					uint digit = display_slice % 10;
					display_slice /= 10;

					result += (digit == self.a ? self.b : digit) * multiplier;
					multiplier *= 10;
				}

				return result;
			}


		case OCTAL:
			uint display_slice = display;
			uint multiplier = 1;

			while (display_slice > 0)
			{
				uint digit = display_slice & 7;
				display_slice >>= 3;

				result += digit * multiplier;
				multiplier *= 10;
			}

		case BACKSPACE:
			result = display / 10;
	}
	return result <= limit ? result : display;
}

fn List{Button}? parse_input(String input)
{
	List{Button} buttons;
	buttons.tinit(16);

	input = input.trim_right();
	Splitter strings = input.tokenize(" ");
	while (try s = strings.next())
	{
		buttons.push(parse_button(s)!);
	}
	return buttons;
}

fn void? solve_a(String input)
{
	List{Button} buttons = parse_input(input)!;

	HashSet{uint} values;
	values.tinit();
	values.add(0);

	foreach (button_a : buttons)
	{
		uint display_a = button_a.press(0);
		values.add(display_a);

		foreach (button_b : buttons)
		{
			uint display_b = button_b.press(display_a);
			values.add(display_b);

			foreach (button_c : buttons)
			{
				uint display_c = button_c.press(display_b);
				values.add(display_c);
			}
		}
	}

	uint result;
	values.@each(; value)
	{
		result += value;
	};

	io::printn(result);
}

fn void? solve_b(String input)
{
	List{Button} buttons = parse_input(input)!;

	List{uint} queue;
	queue.tinit();
	queue.push(0);

	HashSet{uint} visited;
	visited.tinit();

	while (try display = queue.pop())
	{
		bool new = visited.add(display);
		if (!new) continue;

		foreach (button : buttons)
		{
			queue.push(button.press(display));
		}
	}

	uint result;
	visited.@each(; value)
	{
		result += value;
	};

	io::printn(result);
}
