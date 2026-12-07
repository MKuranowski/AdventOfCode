// SPDX-FileCopyrightText: 2026 Mikołaj Kuranowski
// SPDX-License-Identifier: MIT

module aoc2026::day07a;
import std::collections::map, std::io;

alias Coords = int[<2>];
alias LocationID = char[8];

fn LocationID lid(String in)
{
	assert(in.len <= LocationID::len);
	LocationID id;
	id[0:in.len] = in[..];
	return id;
}

fn String lid_str(LocationID* id) => (String)(*id)[0:array::index_of(*id, (char)0) ?? LocationID::len];

struct Resolver
{
	HashMap{LocationID, Rule} rules;
	HashMap{LocationID, Coords} cached_locations;
}

fn void Resolver.init(&self, Allocator allocator)
{
	self.rules.init(allocator);
	self.cached_locations.init(allocator);
}

fn void Resolver.tinit(&self)
{
	self.init(tmem) @inline;
}

fn void Resolver.free(&self)
{
	self.rules.free();
	self.cached_locations.free();
}

fn void Resolver.push_rule(&self, LocationID dst, Rule rule)
{
	self.rules[dst] = rule;
}

fn Coords Resolver.resolve(&self, LocationID location)
{
	if (try cached = self.cached_locations[location]) return cached;

	Rule? rule = self.rules[location];
	if (catch err = rule)
	{
		io::eprintfn("missing rule for %s", lid_str(&location));
		unreachable("missing rule");
	}

	Coords coords = rule.apply(self);
	self.cached_locations[location] = coords;
	return coords;
}

excuse INVALID_RULE;

interface Rule
{
	fn Coords apply(Resolver* r);
}

struct ExplicitRule (Rule)
{
	Coords location;
}

fn Coords ExplicitRule.apply(&self, Resolver* r) @dynamic
{
	return self.location;
}

struct ShiftRule (Rule)
{
	LocationID base;
	Coords shift;
}

fn Coords ShiftRule.apply(&self, Resolver* r) @dynamic
{
	return r.resolve(self.base) + self.shift;
}

struct HalfwayRule (Rule)
{
	LocationID a;
	LocationID b;
}

fn Coords HalfwayRule.apply(&self, Resolver* r) @dynamic
{
	Coords a = r.resolve(self.a);
	Coords b = r.resolve(self.b);
	return a + (b - a) / 2;
}

fn Coords? parse_coords(String pair)
{
	sz comma = pair.index_of_char(',')!;
	int x    = pair[0:comma].trim_left("+").to_int()!;
	int y    = pair[comma + 1..].trim_left("+").to_int()!;
	return { x, y };
}

fn Rule parse_rule(String line, LocationID* id)
{
	Allocator outer = tmem;

	@pool(line.len)
	{
		String[] parts = line.trim().tsplit(" ");
		assert(parts.len >= 4);
		assert(parts[0].len <= LocationID::len);

		if (id != null) *id = lid(parts[0]);

		assert(parts[1] == "is");
		if (parts[2] == "at")
		{
			assert(parts.len == 4);
			Coords location = parse_coords(parts[3])!!;
			return alloc::new(outer, ExplicitRule, { .location = location });
		}
		else if (parts[2] == "between")
		{
			assert(parts.len == 6);
			assert(parts[4] == "and");

			LocationID a = lid(parts[3]);
			LocationID b = lid(parts[5]);
			return alloc::new(outer, HalfwayRule, { .a = a, .b = b });
		}
		else if (parts[3] == "from")
		{
			assert(parts.len == 5);

			LocationID base = lid(parts[4]);
			Coords shift    = parse_coords(parts[2])!!;
			return alloc::new(outer, ShiftRule, { .base = base, .shift = shift });
		}
	};

	io::eprintfn("failed to parse rule: %s", line.trim());
	unreachable("invalid rule");
}

fn Resolver parse_input(String input)
{
	Resolver r;
	r.tinit();

	Splitter lines = input.tokenize("\n");
	while (try line = lines.next())
	{
		LocationID id;
		Rule rule = parse_rule(line, &id);
		r.push_rule(id, rule);
	}

	return r;
}

fn void? solve(String input)
{
	Resolver r      = parse_input(input);
	LocationID dst  = lid("SHOVEL");
	Coords location = r.resolve(dst);
	io::printfn("%s,%s", location.x, location.y);
}
