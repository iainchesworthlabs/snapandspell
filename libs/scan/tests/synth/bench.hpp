// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

// The scanner's measuring stick: reads rendered trays, or photographs with their
// truth beside them, and counts what came out (docs/design/scanner.md, "The
// benchmark").

#include <cstddef>
#include <expected>
#include <filesystem>
#include <ostream>
#include <string>
#include <vector>

#include "evaluate.hpp"
#include "sns/scan/reader.hpp"
#include "tray_scene.hpp"

namespace sns::scan::synth {

// A wrong tile at this confidence or more is one the reader was sure of.
inline constexpr double kSureConfidence = 0.8;

struct CellResult {
    std::string truth;
    std::string read;
    double confidence = 0.0;
    double score = 0.0;
    double margin = 0.0;
    bool doubtful = true;
    bool offered = false;

    [[nodiscard]] bool correct() const { return read == truth; }
};

struct BoardResult {
    std::string name;
    std::string condition;
    std::string face;
    bool known_face = false;
    std::size_t size = 0;
    // The reader returned a board of the right size.
    bool found = false;
    // What it returned instead, when it did not.
    std::string failure;
    bool turned_wrong = false;
    std::vector<CellResult> cells;
};

struct BenchStats {
    std::size_t boards = 0;
    std::size_t found = 0;
    // Found with every tile right.
    std::size_t exact = 0;
    // Found with no tile both wrong and trusted: what the grown-up can put right
    // by looking only at the ringed tiles.
    std::size_t safe = 0;
    // The tiles of the boards found.
    std::size_t cells = 0;
    std::size_t correct = 0;
    std::size_t flagged = 0;
    std::size_t silent = 0;
    std::size_t sure_wrong = 0;
    std::size_t offered = 0;
    std::size_t turned_wrong = 0;
    // Every tile of every board, found or not.
    std::size_t all_cells = 0;

    void add(const BoardResult& board);
};

// A picture and its truth.
[[nodiscard]] BoardResult bench_reading(const Rendered& frame,
                                        const std::expected<BoardReading, ReadError>& reading);

// Draws and reads the trays, on `jobs` threads. The results are in the order of
// the specs and do not depend on the number of threads.
[[nodiscard]] std::vector<BoardResult> run_trays(const std::vector<TraySpec>& specs,
                                                 const ReadOptions& options, unsigned jobs);

// Reads every <name>.pgm in a directory that has a <name>.txt beside it: the
// true board, a row a line or rows separated by '/', as the picture shows it.
// Lines starting '#' are comments; "# condition: glare" groups the report. A
// picture may be any quarter turn from its truth: the best is taken.
[[nodiscard]] std::vector<BoardResult> run_photos(const std::filesystem::path& directory,
                                                  const ReadOptions& options, std::ostream& log);

[[nodiscard]] BenchStats stats_of(const std::vector<BoardResult>& results);

// The report: overall, by condition, by size and by face, the confusion list and
// the calibration of the confidence.
void print_report(const std::vector<BoardResult>& results, std::ostream& out);

}  // namespace sns::scan::synth
