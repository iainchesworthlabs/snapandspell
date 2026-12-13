// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

// The benchmark's trays: boards of dice drawn to look more like a photograph of
// a real set than the corpus of scene.hpp does (docs/design/scanner.md, "The
// benchmark"). The letters are those of real typefaces, the dice are the
// project's dice (data/dice) with their sides, dishes, shadows and underlines,
// and the picture has the faults a phone in a living room gives. It is still a
// drawing: it says how the reader does on these, not on a photograph.

#include <cstddef>
#include <filesystem>
#include <memory>
#include <optional>
#include <string>
#include <vector>

#include "scene.hpp"
#include "sns/scan/outline_face.hpp"

namespace sns::scan::synth {

enum class TrayCondition {
    // Near overhead, even light, a plain table.
    clean,
    // Tilted 15 to 35 degrees.
    angled,
    // A strong gradient of light and a soft shadow across the board.
    shadow,
    // Highlights and a streak on the glossy dice.
    glare,
    // Out of focus, or moved while it was taken.
    blur,
    // A dim room: a dark, noisy picture.
    dim,
    // A patterned table with bright things on it.
    busy,
    // The board small in the picture.
    far,
    // A little of everything at once.
    mixed,
};
inline constexpr std::size_t kTrayConditionCount = 9;

[[nodiscard]] const char* name(TrayCondition condition) noexcept;

// Which seeds a tray is drawn from. The reader is developed and its thresholds
// chosen on `tuning`; `check` is for reporting how that generalises.
enum class TraySplit { tuning, check };

// A typeface the trays can be drawn in.
struct TrayFace {
    const OutlineFace* outlines = nullptr;
    // Whether the reader has templates of this face. One it has not is the nearer
    // guess at how it does on a set of dice it has never seen.
    bool known_to_reader = false;
};

// The faces compiled in: the reader's three, then two it has no templates of.
[[nodiscard]] std::vector<TrayFace> tray_faces();

struct TraySpec {
    TrayCondition condition = TrayCondition::clean;
    TraySplit split = TraySplit::tuning;
    // The board's side in dice: 3 to 6.
    std::size_t size = 4;
    unsigned index = 0;
    TrayFace face{};
};

// Draws a tray. The same spec is the same picture on every run.
[[nodiscard]] Rendered render_tray(const TraySpec& spec);

// The benchmark's trays: `per_cell` boards of each condition at each size from 3
// to 6, the faces taken in turn.
[[nodiscard]] std::vector<TraySpec> tray_corpus(TraySplit split, unsigned per_cell,
                                                const std::vector<TrayFace>& faces);

// A face read from the text form tools/scan/make_faces.py writes, for a font
// that is not in the repository.
struct LoadedFace {
    std::string name;
    std::vector<OutlinePoint> points;
    std::vector<OutlineContour> contours;
    OutlineFace outlines{};
};

// Nothing if the file is not a whole face of 27 glyphs.
[[nodiscard]] std::unique_ptr<LoadedFace> load_face(const std::filesystem::path& path);

// The faces the reader has no templates of (libs/scan/tests/synth/faces).
}  // namespace sns::scan::synth

namespace sns::scan {
[[nodiscard]] const OutlineFace& face_unseen_lato() noexcept;
[[nodiscard]] const OutlineFace& face_unseen_andika() noexcept;
}  // namespace sns::scan
