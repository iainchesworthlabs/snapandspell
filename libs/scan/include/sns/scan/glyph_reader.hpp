// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <array>
#include <cstddef>
#include <cstdint>
#include <optional>
#include <vector>

#include "sns/scan/geometry.hpp"
#include "sns/scan/image.hpp"
#include "sns/scan/stroke_font.hpp"

namespace sns::scan {

// One glyph class's best match in a cell.
struct GlyphScore {
    // An index into stroke_font().
    std::size_t glyph = 0;
    // The normalised correlation of the cell with the glyph's template at its best
    // turn, from -1 to 1; a clean match of a clean drawing is above 0.9.
    double score = 0.0;
    // How far the glyph is turned clockwise from upright, in degrees, at that best.
    double rotation_degrees = 0.0;
};

// The typefaces the reader has templates of: the project's stroke font, and the
// three of sns/scan/outline_face.hpp.
inline constexpr std::size_t kTemplateFaces = 4;

// What one cell of the board holds.
struct GlyphRead {
    // False if the cell has no glyph worth the name: the picture inside it has
    // no ink, or less than `min_contrast` grey levels of it (a blank die, or a
    // highlight that has washed the letter out).
    bool has_ink = false;
    // The grey levels between the die and the ink.
    double contrast = 0.0;
    // The three glyph classes that match best, best first; `found` of them are set.
    std::array<GlyphScore, 3> best{};
    std::size_t found = 0;
    // The die has a line under its letter, which said which way up it is.
    bool underlined = false;
    // The best correlation of each glyph with each typeface's template of it, and
    // the turn that gave it (in steps of 7.5 degrees).
    std::array<std::array<float, kGlyphCount>, kTemplateFaces> by_face{};
    std::array<std::array<std::uint8_t, kGlyphCount>, kTemplateFaces> turn_by_face{};
};

// Sets `read.best` from its scores. With a `face` given, the typeface the board
// is printed in, a template of any other face counts for `others_cost` less: all
// the dice of a set are printed alike, so a cell is not free to choose its own.
void rank_glyphs(GlyphRead& read, std::optional<std::size_t> face, double others_cost);

// Reads the one glyph in a cell, whatever its turn, by comparing the cell's ink
// with templates drawn from the project's stroke font (sns/scan/stroke_font.hpp)
// and from three typefaces' outlines (sns/scan/outline_face.hpp).
//
// The letter is first cut out of the die: its ink is the darkness below a plane
// fitted to the lighter half of the cell, so a gradient of light across a die is
// not ink; of the dark shapes, those near the middle that do not run along the
// cell's edge are the letter, and a long thin one beside it is an underline,
// which says which way up the die is. What is left is centred on its ink,
// sampled to a circular patch of 24 x 24, turned through 48 angles, every 7.5
// degrees, and compared with each template by normalised correlation. The
// templates keep the glyphs' size, not stretched to a box, so N turned a quarter
// and Z differ in proportion as well as shape.
//
// Template matching here can be replaced: a bank drawn from the real dice font,
// or a trained classifier, would take its place behind this class without the
// rest of the reader knowing.
class GlyphReader {
public:
    // The reader. Its templates are built on first use (a few milliseconds); safe
    // to call from any thread.
    [[nodiscard]] static const GlyphReader& standard();

    // Reads the cell centred at `centre` in `board`, a square of side
    // 2 * half_side pixels (the circle inside it is what counts). The glyphs of
    // the stroke font are 55% of a die high: a cell's half_side should be about
    // 0.34 of a cell for them.
    [[nodiscard]] GlyphRead read(const GrayImage& board, Point centre, double half_side,
                                 double min_contrast) const;

    GlyphReader(const GlyphReader&) = delete;
    GlyphReader& operator=(const GlyphReader&) = delete;
    GlyphReader(GlyphReader&&) = delete;
    GlyphReader& operator=(GlyphReader&&) = delete;
    ~GlyphReader() = default;

private:
    GlyphReader();

    // A template: the glyph it is of, and the values of the patch's pixels inside
    // its circle, blurred, with the mean taken out and scaled to a length of 1.
    struct Template {
        std::size_t glyph;
        std::size_t face;
        std::vector<float> values;
    };
    std::vector<Template> templates_;
};

}  // namespace sns::scan
