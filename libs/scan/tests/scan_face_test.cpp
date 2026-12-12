// SPDX-License-Identifier: GPL-3.0-or-later
// The typefaces' outlines and what the glyph reader does with real lettering: a
// die drawn from an outline, at each quarter turn, with and without the line some
// dice print under M, W, N and Z.

#include <algorithm>
#include <array>
#include <catch2/catch_test_macros.hpp>
#include <chrono>
#include <cmath>
#include <filesystem>
#include <fstream>
#include <numbers>
#include <string>
#include <vector>

#include "sns/scan/glyph_reader.hpp"
#include "sns/scan/outline_face.hpp"
#include "sns/scan/stroke_font.hpp"
#include "tray_scene.hpp"

namespace {

using namespace sns::scan;

const std::array<const OutlineFace*, 3>& reader_faces() {
    static const std::array<const OutlineFace*, 3> faces{&face_grotesque(), &face_rounded(),
                                                         &face_humanist()};
    return faces;
}

struct Drawing {
    bool underline = false;
    double turn = 0.0;  // degrees clockwise
    double off_x = 0.0;
    double off_y = 0.0;
};

// A cell of 100 x 100 pixels with a die in it (cream, 89 pixels a side) and the
// glyph on it, its capitals 55% of the die high.
GrayImage die(const OutlineFace& face, std::size_t glyph, const Drawing& drawing = {}) {
    constexpr int kRaster = 200;
    constexpr double kCap = 0.55 * 89.0;
    std::vector<float> ink(static_cast<std::size_t>(kRaster) * kRaster);
    fill_glyph(face, glyph, {kRaster / 2.0, kRaster / 2.0, kCap}, drawing.underline, kRaster,
               kRaster, ink);
    GrayImage image(100, 100, 40);
    const double radians = drawing.turn * std::numbers::pi / 180.0;
    for (int y = 0; y < 100; ++y) {
        for (int x = 0; x < 100; ++x) {
            const double dx = x + 0.5 - 50.0;
            const double dy = y + 0.5 - 50.0;
            if (std::abs(dx) > 44.5 || std::abs(dy) > 44.5) {
                continue;
            }
            const double lx = dx - drawing.off_x;
            const double ly = dy - drawing.off_y;
            const double ux = lx * std::cos(radians) + ly * std::sin(radians);
            const double uy = -lx * std::sin(radians) + ly * std::cos(radians);
            const int rx = static_cast<int>(std::floor(ux + kRaster / 2.0));
            const int ry = static_cast<int>(std::floor(uy + kRaster / 2.0));
            double covered = 0.0;
            if (rx >= 0 && ry >= 0 && rx < kRaster && ry < kRaster) {
                covered = static_cast<double>(
                    ink[static_cast<std::size_t>(ry) * kRaster + static_cast<std::size_t>(rx)]);
            }
            image.at(x, y) = static_cast<std::uint8_t>(215.0 * (1.0 - covered) + 40.0 * covered);
        }
    }
    return image;
}

GlyphRead read(const GrayImage& cell) {
    return GlyphReader::standard().read(cell, {50.0, 50.0}, 34.0, 24.0);
}

std::string letters_of(const GlyphRead& result) {
    return result.has_ink ? std::string(stroke_font()[result.best[0].glyph].letters) : "";
}

}  // namespace

TEST_CASE("every face has all 27 glyphs, and each stays within its points", "[scan][face]") {
    for (const OutlineFace* face : {&face_grotesque(), &face_rounded(), &face_humanist(),
                                    &face_unseen_lato(), &face_unseen_andika()}) {
        INFO(face->name);
        for (const OutlineGlyph& glyph : face->glyphs) {
            REQUIRE(glyph.count > 0);
            REQUIRE(static_cast<std::size_t>(glyph.first) + glyph.count <= face->contours.size());
        }
        for (const OutlineContour& contour : face->contours) {
            CHECK(contour.count >= 3);
            REQUIRE(static_cast<std::size_t>(contour.first) + contour.count <= face->points.size());
        }
    }
}

TEST_CASE("a glyph is filled inside its outline, and an underline adds a bar below it",
          "[scan][face]") {
    constexpr int kSide = 64;
    const std::size_t i = glyph_index("I").value();
    std::vector<float> plain(static_cast<std::size_t>(kSide) * kSide);
    std::vector<float> lined = plain;
    fill_glyph(face_grotesque(), i, {32.0, 28.0, 32.0}, false, kSide, kSide, plain);
    fill_glyph(face_grotesque(), i, {32.0, 28.0, 32.0}, true, kSide, kSide, lined);
    const auto at = [&](const std::vector<float>& image, int x, int y) {
        return image[static_cast<std::size_t>(y) * kSide + static_cast<std::size_t>(x)];
    };
    CHECK(at(plain, 32, 28) == 1.0F);  // the middle of an I is ink
    CHECK(at(plain, 5, 28) == 0.0F);
    CHECK(at(plain, 32, 50) == 0.0F);  // nothing under it
    CHECK(at(lined, 32, 50) > 0.9F);   // 0.7 of a cap below the middle
    for (const float v : lined) {
        CHECK(v >= 0.0F);
        CHECK(v <= 1.0F);
    }
}

TEST_CASE("filling into too small a buffer, or a glyph there is not, writes no ink",
          "[scan][face]") {
    std::vector<float> small(10, 0.5F);
    fill_glyph(face_grotesque(), 0, {8.0, 8.0, 10.0}, false, 16, 16, small);
    CHECK(small == std::vector<float>(10, 0.5F));
    std::vector<float> image(256, 0.5F);
    fill_glyph(face_grotesque(), kGlyphCount, {8.0, 8.0, 10.0}, false, 16, 16, image);
    CHECK(image == std::vector<float>(256, 0.0F));
}

TEST_CASE("the reader's typefaces are read at every quarter turn", "[scan][face]") {
    std::size_t reads = 0;
    std::size_t right = 0;
    for (const OutlineFace* face : reader_faces()) {
        for (std::size_t g = 0; g < kGlyphCount; ++g) {
            const std::string truth(stroke_font()[g].letters);
            // M and W, N and Z are each other turned over: with no underline only
            // their shapes tell them apart, which the next case does not need.
            if (truth == "M" || truth == "W" || truth == "N" || truth == "Z") {
                continue;
            }
            for (const double turn : {0.0, 90.0, 180.0, 270.0}) {
                ++reads;
                right += letters_of(read(die(*face, g, {.turn = turn}))) == truth ? 1U : 0U;
            }
        }
    }
    INFO(right << " of " << reads);
    CHECK(right * 100 >= reads * 98);
}

TEST_CASE("an underline says which way up M, W, N and Z are", "[scan][face]") {
    for (const OutlineFace* face : reader_faces()) {
        for (const char* letters : {"M", "W", "N", "Z"}) {
            const std::size_t g = glyph_index(letters).value();
            for (const double turn : {0.0, 90.0, 180.0, 270.0}) {
                const GlyphRead result = read(die(*face, g, {.underline = true, .turn = turn}));
                INFO(face->name << " " << letters << " turned " << turn);
                CHECK(result.underlined);
                CHECK(letters_of(result) == letters);
                CHECK(std::abs(std::remainder(result.best[0].rotation_degrees - turn, 360.0)) <=
                      16.0);
            }
        }
    }
}

TEST_CASE("a letter off the middle of its die is still read", "[scan][face]") {
    for (const char* letters : {"A", "E", "R", "T", "QU"}) {
        const std::size_t g = glyph_index(letters).value();
        for (const Drawing drawing : {Drawing{.off_x = 8.0}, Drawing{.off_y = -8.0},
                                      Drawing{.off_x = -6.0, .off_y = 6.0}}) {
            INFO(letters << " moved " << drawing.off_x << ", " << drawing.off_y);
            CHECK(letters_of(read(die(face_grotesque(), g, drawing))) == letters);
        }
    }
}

TEST_CASE("the gap or tray along a side of the cell is not taken for part of the letter",
          "[scan][face]") {
    GrayImage cell = die(face_grotesque(), glyph_index("L").value());
    // A dark strip along the left, as a die seen off its middle shows.
    for (int y = 0; y < 100; ++y) {
        for (int x = 0; x < 14; ++x) {
            cell.at(x, y) = 40;
        }
    }
    CHECK(letters_of(read(cell)) == "L");
}

TEST_CASE("a preferred typeface outranks a close match from another", "[scan][face]") {
    GlyphRead result;
    result.has_ink = true;
    for (auto& face : result.by_face) {
        face.fill(0.1F);
    }
    result.by_face[1][0] = 0.90F;  // an A, in face 1
    result.by_face[2][1] = 0.92F;  // a B, in face 2
    rank_glyphs(result, std::nullopt, 0.0);
    CHECK(result.best[0].glyph == 1);
    CHECK(result.best[1].glyph == 0);
    rank_glyphs(result, 1, 0.05);
    CHECK(result.best[0].glyph == 0);
    CHECK(result.found == 3);
}

TEST_CASE("a face file is loaded only if it holds every glyph", "[scan][face][synth]") {
    const std::filesystem::path path =
        std::filesystem::temp_directory_path() /
        ("sns_scan_face_selftest_" +
         std::to_string(std::chrono::steady_clock::now().time_since_epoch().count()));
    const auto write = [&](std::size_t glyphs) {
        std::ofstream file(path);
        file << "face made-up\n";
        for (std::size_t g = 0; g < glyphs; ++g) {
            file << "glyph " << stroke_font()[g].letters
                 << "\ncontour -300 -500 300 -500 300 500 -300 500\n";
        }
    };
    write(kGlyphCount);
    const auto whole = synth::load_face(path);
    REQUIRE(whole != nullptr);
    CHECK(whole->outlines.name == "made-up");
    CHECK(whole->outlines.contours.size() == kGlyphCount);
    write(kGlyphCount - 1);
    CHECK(synth::load_face(path) == nullptr);
    std::ofstream(path) << "face bad\nglyph A\ncontour 0 0 99999 0 0 9\n";
    CHECK(synth::load_face(path) == nullptr);
    std::filesystem::remove(path);
    CHECK(synth::load_face(path) == nullptr);
}
