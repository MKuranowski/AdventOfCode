// SPDX-FileCopyrightText: 2026 Mikołaj Kuranowski
// SPDX-License-Identifier: MIT

module aoc2026::util;
import std::math;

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
