// SPDX-FileCopyrightText: 2026 Mikołaj Kuranowski
// SPDX-License-Identifier: MIT

module aoc2026::util;
import std::collections::pair, std::math;

<*
 Returns the Euclidean modulus from dividing x by y.

 @require types::is_numerical($Typeof(x))
 @require types::is_numerical($Typeof(y))
 @require $defined(x % y)
 @require y != 0
 @ensure return >= 0
*>
macro emod(x, y)
{
	var r = x % y;
	return r >= 0 ? r : r + math::abs(y);
}

<*
 Split the string at the first occurrence of `sep` and return a pair
 of parts before and after the separator. If separator is not found,
 returns the string itself followed by an empty string.

 @param [in] self
 @param [in] sep
*>
fn Pair{String, String} String.partition(self, String sep)
{
	sz? i = self.index_of(sep);
	if (catch err = i) return { self, "" };
	return { self[0:i], self[i + sep.len..] };
}
