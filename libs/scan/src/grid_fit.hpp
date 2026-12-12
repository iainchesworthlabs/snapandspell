// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

// Fitting a board's grid to the dice that were seen: the finder's own header.

#include <cstddef>
#include <optional>
#include <span>
#include <vector>

#include "sns/scan/geometry.hpp"
#include "sns/scan/image.hpp"

namespace sns::scan::detail {

// A die-shaped blob: its middle, and the length of a side of it.
struct DieSpot {
    Point centre;
    double side = 0.0;
};

// A square grid of dice found in a picture.
struct Grid {
    // Dice along a side.
    std::size_t cells = 0;
    // The outer corners of the outermost dice, clockwise from the one whose first
    // edge runs most nearly along +x.
    Quad corners{};
    // The dice that were seen on the grid, and the median side of them.
    std::size_t dice = 0;
    double die_side = 0.0;
    // A die's side as a share of the distance from one die's middle to the next.
    double die_share = 0.0;
    // The share of the grid's places that look like a die, from 0 to 1.
    double filled = 0.0;
};

// The grid of dice among the candidates, or nothing. Those with nothing printed
// on them are left out first. A perspective lattice is grown
// from die to neighbouring die and fitted to their middles, so that it reaches
// places where a highlight or a shadow hid a die; the board is then the square of
// places in it that look most like dice in `image`. Spots that are not on the
// lattice (a sheet of paper, say) are left out too.
[[nodiscard]] std::optional<Grid> fit_grid(const GrayImage& image,
                                           std::span<const DieSpot> candidates,
                                           std::size_t min_size, std::size_t max_size);

}  // namespace sns::scan::detail
