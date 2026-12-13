// SPDX-License-Identifier: GPL-3.0-or-later
// The reader on the benchmark's trays (libs/scan/tests/synth/tray_scene.hpp):
// drawn dice in real typefaces. The floors here are a regression gate, set under
// what the reader measured when they were written; the full report is
// sns_scan_bench's (docs/design/scanner.md, "The benchmark").

#include <algorithm>
#include <catch2/catch_test_macros.hpp>
#include <chrono>
#include <cmath>
#include <filesystem>
#include <fstream>
#include <sstream>
#include <string>
#include <thread>
#include <vector>

#include "bench.hpp"
#include "png.hpp"
#include "sns/scan/board_finder.hpp"
#include "sns/scan/reader.hpp"
#include "tray_scene.hpp"

namespace {

using namespace sns::scan;
using namespace sns::scan::synth;

const volatile bool kOptimised = SNS_SCAN_OPTIMISED != 0;

bool optimised_build() {
    return kOptimised;
}

double share(std::size_t part, std::size_t whole) {
    return whole == 0 ? 0.0 : static_cast<double>(part) / static_cast<double>(whole);
}

Rendered clean_tray(std::size_t size, unsigned index) {
    const std::vector<TrayFace> faces = tray_faces();
    return render_tray({TrayCondition::clean, TraySplit::tuning, size, index, faces[0]});
}

// Paints out the die at (row, column), as a highlight or a hand would.
void hide_die(Rendered& frame, std::size_t row, std::size_t column, std::uint8_t value) {
    const double length =
        static_cast<double>(frame.size) + static_cast<double>(frame.size - 1) * frame.gap;
    const auto at = [&](double u, double v) {
        const Point top = frame.corners[0] * (1.0 - u) + frame.corners[1] * u;
        const Point bottom = frame.corners[3] * (1.0 - u) + frame.corners[2] * u;
        return top * (1.0 - v) + bottom * v;
    };
    const auto along = [&](std::size_t k) {
        return (0.5 + static_cast<double>(k) * (1.0 + frame.gap)) / length;
    };
    const Point centre = at(along(column), along(row));
    const double radius = 0.75 * distance(frame.corners[0], frame.corners[1]) / length;
    for (int y = 0; y < frame.image.height; ++y) {
        for (int x = 0; x < frame.image.width; ++x) {
            if (distance({x + 0.5, y + 0.5}, centre) < radius) {
                frame.image.at(x, y) = value;
            }
        }
    }
}

}  // namespace

TEST_CASE("drawn trays of real lettering are read to the benchmark's floors",
          "[scan][corpus][bench]") {
    if (!optimised_build()) {
        SKIP("the benchmark's floors are held in an optimised build");
    }
    // 108 boards of the held-out split: three of each condition at each size.
    const std::vector<BoardResult> results =
        run_trays(tray_corpus(TraySplit::check, 3, tray_faces()), ReadOptions{},
                  std::min(4U, std::max(1U, std::thread::hardware_concurrency())));
    const BenchStats stats = stats_of(results);
    INFO("boards " << stats.boards << ", found " << stats.found << ", tiles " << stats.cells
                   << ", right " << stats.correct << ", ringed " << stats.flagged
                   << ", wrong and not ringed " << stats.silent << ", sure and wrong "
                   << stats.sure_wrong << ", safe boards " << stats.safe);
    CHECK(share(stats.found, stats.boards) >= 0.96);
    CHECK(share(stats.correct, stats.cells) >= 0.98);
    CHECK(share(stats.exact, stats.boards) >= 0.82);
    CHECK(share(stats.safe, stats.boards) >= 0.94);
    CHECK(share(stats.silent, stats.cells) <= 0.006);
    CHECK(share(stats.sure_wrong, stats.cells) <= 0.003);
    CHECK(share(stats.flagged, stats.cells) <= 0.06);
    CHECK(stats.turned_wrong == 0);
}

TEST_CASE("a tray of each size is read, in any build", "[scan][smoke][bench]") {
    for (const std::size_t size : {std::size_t{3}, std::size_t{4}}) {
        const Rendered frame = clean_tray(size, 1);
        const BoardResult result = bench_reading(frame, read_board(frame.image.view()));
        INFO(size << "x" << size << ": " << result.failure);
        REQUIRE(result.found);
        BenchStats stats;
        stats.add(result);
        CHECK(stats.correct + 1 >= stats.cells);
    }
}

TEST_CASE("a tile is doubtful exactly when its confidence is under one half, on a tray",
          "[scan][bench]") {
    const std::vector<TrayFace> faces = tray_faces();
    const Rendered frame = render_tray({TrayCondition::mixed, TraySplit::tuning, 4, 2, faces[3]});
    const auto reading = read_board(frame.image.view());
    REQUIRE(reading.has_value());
    for (const TileReading& tile : reading->tiles) {
        INFO(tile.letters << " " << tile.confidence);
        CHECK(tile.doubtful == (tile.confidence < 0.5));
    }
}

TEST_CASE("a board is counted right when dice at its corner and edge are hidden",
          "[scan][finder][bench]") {
    // The outline of the dice that are left is not the board's: the grid fitted
    // to them is what says where the hidden ones were.
    Rendered frame = clean_tray(4, 2);
    hide_die(frame, 0, 0, 225);
    hide_die(frame, 2, 3, 225);
    const auto reading = read_board(frame.image.view());
    REQUIRE(reading.has_value());
    CHECK(reading->rows == 4);
    const BoardResult result = bench_reading(frame, reading);
    BenchStats stats;
    stats.add(result);
    CHECK(stats.correct >= 13);
    // And neither hidden tile is passed off as read.
    CHECK(stats.silent == 0);
}

TEST_CASE("a checked cloth with no dice on it is not a board", "[scan][finder][bench]") {
    GrayImage cloth(960, 720);
    for (int y = 0; y < cloth.height; ++y) {
        for (int x = 0; x < cloth.width; ++x) {
            const bool light = ((x / 70) + (y / 70)) % 2 == 0;
            const bool gap = x % 70 < 6 || y % 70 < 6;
            cloth.at(x, y) = static_cast<std::uint8_t>(gap ? 40 : (light ? 215 : 90));
        }
    }
    CHECK_FALSE(read_board(cloth.view()).has_value());
}

TEST_CASE("the benchmark's trays are the same pictures every time", "[scan][bench]") {
    const Rendered first = clean_tray(3, 0);
    const Rendered second = clean_tray(3, 0);
    CHECK(first.image.pixels == second.image.pixels);
    CHECK(first.letters == second.letters);
}

TEST_CASE("a photograph with its letters beside it is read and judged at any quarter turn",
          "[scan][bench]") {
    const std::filesystem::path directory =
        std::filesystem::temp_directory_path() /
        ("sns_scan_photos_selftest_" +
         std::to_string(std::chrono::steady_clock::now().time_since_epoch().count()));
    std::filesystem::create_directories(directory);
    const Rendered frame = clean_tray(3, 1);
    REQUIRE(write_pgm(directory / "kitchen.pgm", frame.image));
    REQUIRE(write_pgm(directory / "no_letters_given.pgm", frame.image));
    {
        // The letters as the board was shaken, which is some quarter turn of the
        // picture, written a row a line with the comment a person might add.
        std::ofstream truth(directory / "kitchen.txt");
        truth << "# condition: daylight\n";
        for (std::size_t i = 0; i < frame.letters.size(); ++i) {
            truth << frame.letters[i] << (i % 3 == 2 ? "\n" : " ");
        }
    }
    std::ostringstream log;
    const std::vector<BoardResult> results = run_photos(directory, ReadOptions{}, log);
    std::filesystem::remove_all(directory);
    INFO(log.str());
    REQUIRE(results.size() == 1);
    CHECK(results[0].name == "kitchen");
    CHECK(results[0].condition == "daylight");
    REQUIRE(results[0].found);
    CHECK(stats_of(results).correct >= 8);
    CHECK(log.str().find("no_letters_given") != std::string::npos);
}

TEST_CASE("a small board on a checked cloth is not lost to the cloth's own squares",
          "[scan][finder][bench]") {
    // The cloth's squares make a bigger lattice than a 3x3's nine dice, and a
    // fainter one. This tray was read from the cloth until the lattices were
    // weighed against each other.
    for (const TraySpec& spec : tray_corpus(TraySplit::check, 10, tray_faces())) {
        if (spec.condition != TrayCondition::busy || spec.size != 3 || spec.index != 9) {
            continue;
        }
        const Rendered frame = render_tray(spec);
        const BoardResult result = bench_reading(frame, read_board(frame.image.view()));
        REQUIRE(result.found);
        BenchStats stats;
        stats.add(result);
        CHECK(stats.correct >= 8);
    }
}
