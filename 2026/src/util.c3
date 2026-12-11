// SPDX-FileCopyrightText: 2026 Mikołaj Kuranowski
// SPDX-License-Identifier: MIT

module aoc2026::util;
import std::collections::pair, std::math, std::math::vector;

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

<*
 Type expected for a predicate function on array elements.
*>
macro typeid @predicate_fn(#array) @const
{
	return $Typeof(fn bool ($Typeof(#array[0]) element) => true);
}

<*
 Executes the provided body with index in array where predicate returns true.
*>
macro void @foreach_match(array, #predicate; @body(index, element))
{
	$Typefrom(@predicate_fn(array)) $predicate = #predicate;
	foreach (index, element : array)
	{
		if ($predicate(element))
		{
			@body(index, element);
		}
	}
}

<*
 2D grid view over a flat row-major array.

 As an invariant, `entries.len` must be a multiple of `stride`.
*>
struct Grid<Type>
{
	Allocator allocator;
	Type[] entries;
	sz stride;
}

<*
 Initializes a zero-initialized Grid of the given row-major size.

 @require size[0] >= 0 : `Size can't be negative`
 @require size[1] >= 0 : `Size can't be negative`
*>
fn void Grid.init(&self, Allocator allocator, sz[<2>] size)
{
	self.allocator = allocator;
	self.entries = mem::new_array(Type, size.product());
	self.stride = size[1];
}

<*
 Takes ownership of a flat array of elements allocated with the given allocator
 into a grid. Array must be stored in row-major order, and stride is the number of elements in each row.

 @require stride > 0 : `Size can't be negative`
 @require entries.len % stride == 0 : `Flat entries array size must be a multiple of stride`
*>
fn void Grid.init_wrapping_array(&self, Allocator allocator, Type[] entries, sz stride)
{
	self.allocator = allocator;
	self.entries = entries;
	self.stride = stride;
}

fn void Grid.tinit(&self, sz[<2>] size)
{
	self.init(tmem, size) @inline;
}

fn void Grid.free(&self)
{
	mem::free(self.entries.ptr);
}

fn Grid{Type} Grid.duplicate(&self, Allocator allocator)
{
	Grid{Type} new;
	new.allocator = allocator;
	new.entries = mem::new_array(Type, self.entries.len);
	new.entries[..] = self.entries[..];
	new.stride = self.stride;
	return new;
}

<*
 Counts the number of rows in this grid.
*>
fn sz Grid.rows(&self) @inline => self.entries.len / self.stride;

<*
 Counts the number of columns in this grid.
*>
fn sz Grid.cols(&self) @inline => self.stride;

<*
 Counts the number of entries in this grid.
*>
fn sz Grid.len(&self) @inline => self.entries.len;

<*
 Returns the size of this grid.
*>
fn sz[<2>] Grid.size(&self) @inline => { self.rows(), self.cols() };

<*
 Checks if the provided index can be safely used to index this grid.
*>
fn bool Grid.is_valid_index(
	&self,
	sz[<2>] index
) => index[0] >= 0 && index[1] >= 0 && index[0] < self.rows() && index[1] < self.cols();

<*
 Flattens a 2D row-major index into an offset into `entries`.

 @require index[1] < self.stride, index[1] >= 0 : `Access out of bounds`
 @require index[0] >= 0 : `Access out of bounds`
 @ensure return < self.entries.len : `Access out of bounds`
*>
fn sz Grid.to_offset(&self, sz[<2>] index) @inline => index[0] * self.stride + index[1];

<*
 Converts an offset into the flat array of `entries` into a 2D row-major index.

 @require offset >= 0, offset < self.entries.len : `Access out of bounds`
*>
fn sz[<2>] Grid.to_index(&self, sz offset) => { offset / self.stride, offset % self.stride };

<*
 Gets the element at given index, stored in row-major order.
*>
fn Type Grid.get(&self, sz[<2>] index) @inline @operator([]) => self.entries[self.to_offset(index)];

<*
 Gets the element at given index (stored in row-major order) if it's valid,
 and fallback (default to zero-initialized) otherwise.
*>
fn Type Grid.get_or(&self, sz[<2>] index, Type fallback = { })
{
	if (index[0] < 0 || index[1] < 0 || index[1] >= self.stride) return fallback;
	sz offset = (index * { self.stride, 1 }).sum();
	if (offset >= self.entries.len) return fallback;
	return self.entries[offset];
}

<*
 Gets the pointer to the element at the provided index, stored in row-major order.
*>
fn Type* Grid.get_ref(&self, sz[<2>] index) @inline @operator(&[]) => &self.entries[self.to_offset(index)];

<*
 Sets the element at the provided index, stored in row-major order.
*>
fn void Grid.set(&self, sz[<2>] index, Type new_val) @operator([]=) => *self.get_ref(index) = new_val;

<*
 Returns a view over the rows of this grid, allowing for iteration over rows.
*>
fn GridRows{Type} Grid.row_view(&self) @inline => { .entries = self.entries, .stride = self.stride };

<*
 Returns a view over the underlying flat array, allowing for iteration over all elements.
*>
fn Type[] Grid.array_view(&self) @inline => self.entries;

<*
 View of `Grid`, where indexing and iterating yields individual rows.
*>
struct GridRows<Type>
{
	Type[] entries;
	sz stride;
}

fn sz GridRows.len(&self) @operator(len) => self.entries.len / self.stride;

<*
 @require row >= 0, row * self.stride < self.entries.len : `Access out of bounds`
*>
fn Type[] GridRows.get(&self, sz row) @operator([]) => self.entries[row * self.stride:self.stride];

<*
 @require row >= 0, row * self.stride < self.entries.len : `Access out of bounds`
 @require new_val.len == self.stride : `Row length mismatch`
*>
fn void GridRows.set(&self, sz row, Type[] new_val) @operator([]=)
{
	self.entries[row * self.stride:self.stride] = new_val[..];
}

<*
 Range of integers, inclusive on both ends. Assumed empty if `end < start`.
*>
struct Range
{
	long start;
	long end;
}

fn bool Range.equals(self, Range other) @inline @operator(==) => self.start == other.start && self.end == other.end;

fn bool Range.less(
	self,
	Range other
) @inline @operator(<) => self.start < other.start || (self.start == other.start && self.end < other.end);

macro uint Range.hash(self) => ((long[<2>]) { self.start, self.end }).hash();

fn sz Range.len(self) @inline @operator(len) => max((sz)self.end - (sz)self.start + 1, 0);

<*
 @require [i] self.start + i <= self.end : "Access out of bounds"
*>
fn long Range.get(self, sz i) @inline @operator([]) => self.start + i;

fn bool Range.is_empty(self) @inline => self.end < self.start;
