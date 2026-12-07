# SPDX-FileCopyrightText: 2026 Mikołaj Kuranowski
# SPDX-License-Identifier: MIT

from collections import defaultdict
from collections.abc import Sequence, Generator
from dataclasses import dataclass
from fileinput import FileInput
from typing import Self

import sympy

type Coords = tuple[int, int]
type Rule = ExplicitRule | ShiftRule | HalfwayRule


@dataclass
class ExplicitRule:
    id: str
    loc: Coords

    def all_nodes(self) -> Generator[str]:
        yield self.id

    @classmethod
    def parse(cls, line: list[str]) -> Self:
        assert len(line) == 4
        return cls(id=line[0], loc=_parse_coords(line[3]))


@dataclass
class ShiftRule:
    id: str
    base: str
    delta: Coords

    def all_nodes(self) -> Generator[str]:
        yield self.id
        yield self.base

    @classmethod
    def parse(cls, line: list[str]) -> Self:
        assert len(line) == 5
        return cls(
            id=line[0],
            base=line[4],
            delta=_parse_coords(line[2]),
        )


@dataclass
class HalfwayRule:
    id: str
    a: str
    b: str

    def all_nodes(self) -> Generator[str]:
        yield self.id
        yield self.a
        yield self.b

    @classmethod
    def parse(cls, line: list[str]) -> Self:
        assert len(line) == 6
        return cls(id=line[0], a=line[3], b=line[5])


def _parse_rule(line: str) -> Rule:
    parts = line.strip().split()
    if "at" in line:
        return ExplicitRule.parse(parts)
    elif "from" in line:
        return ShiftRule.parse(parts)
    elif "between" in line:
        return HalfwayRule.parse(parts)
    raise ValueError(f"invalid rule: {line!r}")


def _parse_coords(pair: str) -> Coords:
    xs, _, ys = pair.partition(",")
    return int(xs), int(ys)


def solve_for(rules: Sequence[Rule], target: str) -> tuple[sympy.Expr, sympy.Expr]:
    nodes = sorted({i for r in rules for i in r.all_nodes()})
    node_to_idx = {name: i for i, name in enumerate(nodes)}
    idx_to_symbol = [sympy.Symbol(name) for name in nodes]

    m_entries: defaultdict[tuple[int, int], int] = defaultdict(int)
    bx_entries: dict[tuple[int, int], int] = {}
    by_entries: dict[tuple[int, int], int] = {}

    for row, rule in enumerate(rules):
        dst = node_to_idx[rule.id]
        if isinstance(rule, ExplicitRule):
            m_entries[(row, dst)] += 1
            bx_entries[(row, 0)] = rule.loc[0]
            by_entries[(row, 0)] = rule.loc[1]
        elif isinstance(rule, ShiftRule):
            m_entries[(row, dst)] += 1
            m_entries[(row, node_to_idx[rule.base])] -= 1
            bx_entries[(row, 0)] = rule.delta[0]
            by_entries[(row, 0)] = rule.delta[1]
        else:
            assert isinstance(rule, HalfwayRule)
            m_entries[(row, dst)] += 2
            m_entries[(row, node_to_idx[rule.a])] -= 1
            m_entries[(row, node_to_idx[rule.b])] -= 1

    m = sympy.SparseMatrix(len(rules), len(nodes), m_entries)
    bx = sympy.SparseMatrix(len(rules), 1, bx_entries)
    by = sympy.SparseMatrix(len(rules), 1, by_entries)

    x_sol = next(iter(sympy.linsolve((m, bx), idx_to_symbol)))  # type: ignore
    y_sol = next(iter(sympy.linsolve((m, by), idx_to_symbol)))  # type: ignore

    target_idx = node_to_idx[target]
    return x_sol[target_idx], y_sol[target_idx]  # type: ignore


def main() -> None:
    with FileInput() as input:
        rules = [_parse_rule(line) for line in input]

    x, y = solve_for(rules, "X")
    print(f"{x},{y}")


if __name__ == "__main__":
    main()
