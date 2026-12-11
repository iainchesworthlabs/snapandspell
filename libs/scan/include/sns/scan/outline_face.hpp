// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

// The letters of a typeface as polygons: what the reader draws its templates
// from, beside the project's own stroke font, and what the benchmark draws its
// dice with (docs/design/scanner.md, "Typefaces"). The tables are made from free
// fonts by tools/scan/make_faces.py, each file carrying its font's licence.

#include <array>
#include <cstddef>
#include <cstdint>
#include <span>
#include <string_view>

#include "sns/scan/stroke_font.hpp"

namespace sns::scan {

// A point of an outline, in thousandths of the cap height from the middle of the
// glyph's bounding box, y down.
struct OutlinePoint {
    std::int16_t x = 0;
    std::int16_t y = 0;
};

// A closed polygon: `count` points from `first`.
struct OutlineContour {
    std::uint16_t first = 0;
    std::uint16_t count = 0;
};

// A glyph: `count` contours from `first`.
struct OutlineGlyph {
    std::uint16_t first = 0;
    std::uint16_t count = 0;
};

inline constexpr double kOutlineCapHeight = 1000.0;

struct OutlineFace {
    std::string_view name;
    std::span<const OutlinePoint> points;
    std::span<const OutlineContour> contours;
    // In the order of stroke_font(): A to Z, then Qu.
    std::array<OutlineGlyph, kGlyphCount> glyphs{};
};

// A bold grotesque sans, a rounded sans and a wide humanist sans.
[[nodiscard]] const OutlineFace& face_grotesque() noexcept;
[[nodiscard]] const OutlineFace& face_rounded() noexcept;
[[nodiscard]] const OutlineFace& face_humanist() noexcept;

// How a glyph is placed on a raster: the point (0, 0) of the outline goes to
// (centre_x, centre_y) in pixels, and the cap height becomes `cap_pixels`.
struct GlyphPlacement {
    double centre_x = 0.0;
    double centre_y = 0.0;
    double cap_pixels = 1.0;
};

// Fills `out` (width x height, row-major) with how much of each pixel the glyph
// covers, from 0 to 1, by the non-zero winding rule, `samples` scan lines a
// pixel. An `underline` adds the bar some dice print under M, W, N and Z so that
// they can be told apart however the die lies. Pixels outside the glyph are 0.
void fill_glyph(const OutlineFace& face, std::size_t glyph, const GlyphPlacement& placement,
                bool underline, int width, int height, std::span<float> out, int samples = 4);

}  // namespace sns::scan
