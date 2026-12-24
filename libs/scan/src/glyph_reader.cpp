// SPDX-License-Identifier: GPL-3.0-or-later
#include "sns/scan/glyph_reader.hpp"

#include <algorithm>
#include <cmath>
#include <numbers>
#include <optional>
#include <span>
#include <utility>
#include <vector>

#include "sns/scan/outline_face.hpp"
#include "sns/scan/stroke_font.hpp"
#include "sns/scan/work.hpp"

namespace sns::scan {

namespace {

constexpr int kPatch = 24;
constexpr std::size_t kPatchPixels = static_cast<std::size_t>(kPatch) * kPatch;
constexpr int kAngles = 48;
constexpr double kAngleStep = 360.0 / kAngles;
// How far from the way an underline says a die is turned a letter is looked for.
constexpr double kUnderlineSlack = 16.0;
// Half-sides of the patch a unit of the stroke box spans: the box is 6 units
// tall, so a glyph is 1.45 half-sides high, which is 55% of a die when the
// patch's half-side is 0.38 of the die.
constexpr double kBoxUnit = 0.2417;
// The share of the cell's darkest pixels (by depth below the plane) taken as
// the ink's depth.
constexpr double kInkPercentile = 0.92;

// Less ink than this is none, whatever contrast was asked for: the ink map is
// made by dividing by the ink's depth.
constexpr double kMinInkDepth = 1e-6;

// The window a cell's letter is cut out of: this many pixels a side, covering
// this many half-sides of the patch each way from the cell's middle, which is the
// die and a little of what is round it.
constexpr int kWindow = 48;
constexpr std::size_t kWindowPixels = static_cast<std::size_t>(kWindow) * kWindow;
constexpr double kWindowReach = 1.30;
// Window pixels to a half-side.
constexpr double kPerHalfSide = kWindow / (2.0 * kWindowReach);
// Ink is darker than the die by at least this share of the ink's depth.
constexpr double kInkThreshold = 0.45;
// A dark shape with more than this many pixels on the window's edge is the gap
// or the tray, not part of a letter.
constexpr int kMostOnEdge = 8;
// A dark shape smaller than this is a speck.
constexpr int kSpeck = 7;
// And one further from the middle than this, in half-sides, is not the letter's.
constexpr double kFarthest = 1.05;

using PatchMap = std::array<float, kPatchPixels>;
using WindowMap = std::array<float, kWindowPixels>;

// What one cell's read works in, in fixed arrays: on the stack that is a frame
// large enough for the analyser to object to (C6262), and it is not allocated per
// cell either way: this is one set per thread, so reads on two threads do not
// touch. Each array is written in full before it is read.
struct Work {
    WindowMap grey;
    WindowMap depth;
    WindowMap map;
    std::array<double, kWindowPixels> sorted;
    std::array<double, kWindowPixels> pu;
    std::array<double, kWindowPixels> pv;
    std::array<double, kWindowPixels> pz;
    // 0: not ink; otherwise the number of the shape the pixel belongs to.
    std::array<std::uint16_t, kWindowPixels> label;
    std::array<std::uint16_t, kWindowPixels> stack;
    std::array<std::uint8_t, kWindowPixels> mask;
    PatchMap ink;
    std::array<float, kPatchPixels> turned;
};

Work& thread_work() noexcept {
    static thread_local Work work{};
    return work;
}

// The pixels of the patch inside its inscribed circle, and where they are, with
// the patch's half-side as the unit. There are at most kPatchPixels of them, so
// the per-cell work below can keep its values in fixed arrays instead of
// allocating a handful of vectors a cell.
struct Circle {
    std::vector<std::size_t> pixel;
    std::vector<double> u;
    std::vector<double> v;
};

Circle make_circle() {
    Circle circle;
    for (int j = 0; j < kPatch; ++j) {
        for (int i = 0; i < kPatch; ++i) {
            const double u = (i + 0.5) * 2.0 / kPatch - 1.0;
            const double v = (j + 0.5) * 2.0 / kPatch - 1.0;
            if (u * u + v * v <= 1.0) {
                circle.pixel.push_back(static_cast<std::size_t>(j) * kPatch +
                                       static_cast<std::size_t>(i));
                circle.u.push_back(u);
                circle.v.push_back(v);
            }
        }
    }
    return circle;
}

const Circle& circle() {
    static const Circle c = make_circle();
    return c;
}

// The cosine and sine of each turn, computed once: the same values the reader
// used to compute for every angle of every cell (96 trigonometic calls a cell).
struct Trig {
    double cos = 0.0;
    double sin = 0.0;
};

const std::array<Trig, kAngles>& turns() {
    static const std::array<Trig, kAngles> table = [] {
        std::array<Trig, kAngles> t{};
        for (int k = 0; k < kAngles; ++k) {
            const double radians = k * kAngleStep * std::numbers::pi / 180.0;
            t[static_cast<std::size_t>(k)] = {std::cos(radians), std::sin(radians)};
        }
        return t;
    }();
    return table;
}

// A 3 x 3 box blur of a patch map, its edge repeated.
void blur3(PatchMap& map) {
    PatchMap out{};
    for (int j = 0; j < kPatch; ++j) {
        for (int i = 0; i < kPatch; ++i) {
            float sum = 0.0F;
            for (int dj = -1; dj <= 1; ++dj) {
                for (int di = -1; di <= 1; ++di) {
                    const int x = std::clamp(i + di, 0, kPatch - 1);
                    const int y = std::clamp(j + dj, 0, kPatch - 1);
                    sum += map[static_cast<std::size_t>(y) * kPatch + static_cast<std::size_t>(x)];
                }
            }
            out[static_cast<std::size_t>(j) * kPatch + static_cast<std::size_t>(i)] = sum / 9.0F;
        }
    }
    map = out;
}

// Takes the mean out of the values and scales them to a length of 1. False if
// they have no variation to speak of.
bool normalise(std::span<float> values) {
    double sum = 0.0;
    for (const float x : values) {
        sum += static_cast<double>(x);
    }
    const double mean = sum / static_cast<double>(values.size());
    double squares = 0.0;
    for (float& x : values) {
        const double centred = static_cast<double>(x) - mean;
        x = static_cast<float>(centred);
        squares += centred * centred;
    }
    if (squares < 1e-9) {
        return false;
    }
    const auto scale = static_cast<float>(1.0 / std::sqrt(squares));
    for (float& x : values) {
        x *= scale;
    }
    return true;
}

float dot(std::span<const float> a, std::span<const float> b) {
    float s0 = 0.0F;
    float s1 = 0.0F;
    float s2 = 0.0F;
    float s3 = 0.0F;
    const std::size_t n = a.size();
    std::size_t i = 0;
    for (; i + 4 <= n; i += 4) {
        s0 += a[i] * b[i];
        s1 += a[i + 1] * b[i + 1];
        s2 += a[i + 2] * b[i + 2];
        s3 += a[i + 3] * b[i + 3];
    }
    for (; i < n; ++i) {
        s0 += a[i] * b[i];
    }
    return (s0 + s1) + (s2 + s3);
}

// Blurred, cut to the circle, and made ready to correlate. Twice, where a cell is
// blurred once: a cell comes already softened by the lens and by being resampled.
std::vector<float> finish_template(PatchMap& ink) {
    blur3(ink);
    blur3(ink);
    const Circle& c = circle();
    std::vector<float> values(c.pixel.size());
    for (std::size_t m = 0; m < values.size(); ++m) {
        values[m] = ink[c.pixel[m]];
    }
    normalise(std::span<float>(values));
    return values;
}

// Where the middle of a patch's ink is, in pixels from the patch's middle. A
// glyph is placed by this, in the template as in the picture, so that a letter
// printed off the middle of its die is still compared like with like.
Point ink_middle(const PatchMap& ink) {
    double weight = 0.0;
    Point sum{0.0, 0.0};
    for (int j = 0; j < kPatch; ++j) {
        for (int i = 0; i < kPatch; ++i) {
            const auto w = static_cast<double>(
                ink[static_cast<std::size_t>(j) * kPatch + static_cast<std::size_t>(i)]);
            weight += w;
            sum.x += w * (i + 0.5 - kPatch / 2.0);
            sum.y += w * (j + 0.5 - kPatch / 2.0);
        }
    }
    return weight > 0.0 ? Point{sum.x / weight, sum.y / weight} : Point{0.0, 0.0};
}

// A glyph of the stroke font drawn upright into a patch: the anti-aliased
// coverage of its strokes at the nominal weight, its ink in the middle.
std::vector<float> render_template(const StrokeGlyph& glyph) {
    PatchMap ink{};
    const double half_width = kNominalStrokeWidth / 2.0;
    const double pixel = (2.0 / kPatch) / kBoxUnit;
    const auto draw = [&](Point shift) {
        for (int j = 0; j < kPatch; ++j) {
            for (int i = 0; i < kPatch; ++i) {
                const double u = (i + 0.5 + shift.x) * 2.0 / kPatch - 1.0;
                const double v = (j + 0.5 + shift.y) * 2.0 / kPatch - 1.0;
                const Point box{2.0 + u / kBoxUnit, 3.0 + v / kBoxUnit};
                const double d = distance_to_strokes(glyph.strokes, box);
                ink[static_cast<std::size_t>(j) * kPatch + static_cast<std::size_t>(i)] =
                    static_cast<float>(std::clamp((half_width - d) / pixel + 0.5, 0.0, 1.0));
            }
        }
    };
    draw({0.0, 0.0});
    draw(ink_middle(ink));
    return finish_template(ink);
}

// The same from a typeface's outline: the cap height at the height the stroke
// font's box has.
std::vector<float> render_template(const OutlineFace& face, std::size_t glyph) {
    PatchMap ink{};
    constexpr double kCapPixels = kGlyphHeight * kBoxUnit * kPatch / 2.0;
    fill_glyph(face, glyph, {kPatch / 2.0, kPatch / 2.0, kCapPixels}, false, kPatch, kPatch, ink);
    const Point off = ink_middle(ink);
    fill_glyph(face, glyph, {kPatch / 2.0 - off.x, kPatch / 2.0 - off.y, kCapPixels}, false, kPatch,
               kPatch, ink);
    return finish_template(ink);
}

// A plane z = a + b u + c v through the points, least squares.
struct Plane {
    double a = 0.0;
    double b = 0.0;
    double c = 0.0;

    [[nodiscard]] double at(double u, double v) const noexcept { return a + b * u + c * v; }
};

Plane fit_plane(const double* u, const double* v, const double* z, std::size_t n) {
    double count = 0.0;
    double su = 0.0;
    double sv = 0.0;
    double suu = 0.0;
    double suv = 0.0;
    double svv = 0.0;
    double sz = 0.0;
    double suz = 0.0;
    double svz = 0.0;
    for (std::size_t k = 0; k < n; ++k) {
        count += 1.0;
        su += u[k];
        sv += v[k];
        suu += u[k] * u[k];
        suv += u[k] * v[k];
        svv += v[k] * v[k];
        sz += z[k];
        suz += u[k] * z[k];
        svz += v[k] * z[k];
    }
    if (count < 3.0) {
        return {count > 0.0 ? sz / count : 0.0, 0.0, 0.0};
    }
    const double det =
        count * (suu * svv - suv * suv) - su * (su * svv - suv * sv) + sv * (su * suv - suu * sv);
    if (std::abs(det) < 1e-9) {
        return {sz / count, 0.0, 0.0};
    }
    // Cramer's rule on [[n su sv] [su suu suv] [sv suv svv]] (a b c) = (sz suz svz).
    const double da =
        sz * (suu * svv - suv * suv) - su * (suz * svv - suv * svz) + sv * (suz * suv - suu * svz);
    const double db =
        count * (suz * svv - suv * svz) - sz * (su * svv - suv * sv) + sv * (su * svz - suz * sv);
    const double dc =
        count * (suu * svz - suz * suv) - su * (su * svz - suz * sv) + sz * (su * suv - suu * sv);
    return {da / det, db / det, dc / det};
}

// A connected dark shape in a cell's window.
struct Shape {
    int area = 0;
    int on_edge = 0;
    double x = 0.0;  // the middle, in window pixels
    double y = 0.0;
    double xx = 0.0;  // the spread about it
    double xy = 0.0;
    double yy = 0.0;
};

// The shapes of the pixels deeper than `threshold`, 8-connected, labelled from 1.
std::vector<Shape> find_shapes(Work& work, float threshold) {
    work.label.fill(0);
    std::vector<Shape> shapes;
    for (std::size_t start = 0; start < kWindowPixels; ++start) {
        if (work.label[start] != 0 || !(work.depth[start] > threshold)) {
            continue;
        }
        const auto name = static_cast<std::uint16_t>(shapes.size() + 1);
        Shape shape;
        double sx = 0.0;
        double sy = 0.0;
        double sxx = 0.0;
        double sxy = 0.0;
        double syy = 0.0;
        std::size_t top = 0;
        work.stack[top++] = static_cast<std::uint16_t>(start);
        work.label[start] = name;
        while (top > 0) {
            const int at = work.stack[--top];
            const int x = at % kWindow;
            const int y = at / kWindow;
            ++shape.area;
            shape.on_edge += (x == 0 || y == 0 || x == kWindow - 1 || y == kWindow - 1) ? 1 : 0;
            sx += x;
            sy += y;
            sxx += static_cast<double>(x) * x;
            sxy += static_cast<double>(x) * y;
            syy += static_cast<double>(y) * y;
            for (int dy = -1; dy <= 1; ++dy) {
                for (int dx = -1; dx <= 1; ++dx) {
                    const int nx = x + dx;
                    const int ny = y + dy;
                    if (nx < 0 || ny < 0 || nx >= kWindow || ny >= kWindow) {
                        continue;
                    }
                    const std::size_t next =
                        static_cast<std::size_t>(ny) * kWindow + static_cast<std::size_t>(nx);
                    if (work.label[next] == 0 && work.depth[next] > threshold) {
                        work.label[next] = name;
                        work.stack[top++] = static_cast<std::uint16_t>(next);
                    }
                }
            }
        }
        const double n = shape.area;
        shape.x = sx / n;
        shape.y = sy / n;
        shape.xx = sxx / n - shape.x * shape.x;
        shape.xy = sxy / n - shape.x * shape.y;
        shape.yy = syy / n - shape.y * shape.y;
        shapes.push_back(shape);
    }
    return shapes;
}

// Whether `bar` is the line some dice print under a letter: long, thin, beside
// the letter and lying across the way to it.
bool underlines(const Shape& bar, const Shape& letter) {
    if (bar.area >= letter.area) {
        return false;
    }
    const double middle = (bar.xx + bar.yy) / 2.0;
    const double spread = std::hypot((bar.xx - bar.yy) / 2.0, bar.xy);
    const double longer = middle + spread;
    const double shorter = std::max(middle - spread, 0.05);
    const double length = std::sqrt(12.0 * longer);
    if (longer < 8.0 * shorter || length < 0.55 * kPerHalfSide) {
        return false;
    }
    const double dx = bar.x - letter.x;
    const double dy = bar.y - letter.y;
    const double apart = std::hypot(dx, dy);
    if (apart < 0.65 * kPerHalfSide) {
        return false;
    }
    const double angle = 0.5 * std::atan2(2.0 * bar.xy, bar.xx - bar.yy);
    return std::abs((std::cos(angle) * dx + std::sin(angle) * dy) / apart) < 0.4;
}

// A window map at a place in window pixels; nothing outside it.
float window_at(const WindowMap& map, double x, double y) {
    // Asked this way round, so that a place that is not a number is outside too.
    const bool inside = x >= 0.0 && y >= 0.0 && x < kWindow - 1 && y < kWindow - 1;
    if (!inside) {
        return 0.0F;
    }
    const auto x0 = static_cast<int>(x);
    const auto y0 = static_cast<int>(y);
    const auto tx = static_cast<float>(x - x0);
    const auto ty = static_cast<float>(y - y0);
    const auto at = [&](int cx, int cy) {
        return map[static_cast<std::size_t>(cy) * kWindow + static_cast<std::size_t>(cx)];
    };
    const float top = at(x0, y0) * (1.0F - tx) + at(x0 + 1, y0) * tx;
    const float bottom = at(x0, y0 + 1) * (1.0F - tx) + at(x0 + 1, y0 + 1) * tx;
    return top * (1.0F - ty) + bottom * ty;
}

// What was cut out of a cell.
struct Cut {
    double contrast = 0.0;
    bool has_ink = false;
    // The turn the underline says the die has, in degrees clockwise, if there is one.
    std::optional<double> underline_turn;
};

// Finds the letter in the cell centred at `centre` and draws it, alone and in the
// middle, into work.ink.
Cut cut_letter(Work& work, const GrayImage& board, Point centre, double half_side,
               double min_contrast) {
    Cut cut;
    const double step = half_side / kPerHalfSide;  // board pixels to a window pixel
    for (int j = 0; j < kWindow; ++j) {
        for (int i = 0; i < kWindow; ++i) {
            double sum = 0.0;
            for (int sy = 0; sy < 2; ++sy) {
                for (int sx = 0; sx < 2; ++sx) {
                    sum += sample(board, centre.x + (i + 0.25 + 0.5 * sx - kWindow / 2.0) * step,
                                  centre.y + (j + 0.25 + 0.5 * sy - kWindow / 2.0) * step);
                }
            }
            work.grey[static_cast<std::size_t>(j) * kWindow + static_cast<std::size_t>(i)] =
                static_cast<float>(sum / 4.0);
        }
    }

    // The pixels of the circle a glyph can turn in, in half-sides from the middle.
    const auto place = [](int i) { return (i + 0.5 - kWindow / 2.0) / kPerHalfSide; };
    std::size_t count = 0;
    for (int j = 0; j < kWindow; ++j) {
        for (int i = 0; i < kWindow; ++i) {
            const double u = place(i);
            const double v = place(j);
            if (u * u + v * v <= 1.0) {
                work.sorted[count++] = static_cast<double>(
                    work.grey[static_cast<std::size_t>(j) * kWindow + static_cast<std::size_t>(i)]);
            }
        }
    }
    const std::span<double> circle = std::span(work.sorted).first(count);
    const auto halfway = circle.begin() + static_cast<std::ptrdiff_t>(count / 2);
    std::ranges::nth_element(circle, halfway);
    const double median = *halfway;

    // The die's own light: a plane through the brighter half of the circle. The
    // glyph is well under half of it, so that half is die.
    std::size_t bright = 0;
    for (int j = 0; j < kWindow; ++j) {
        for (int i = 0; i < kWindow; ++i) {
            const double u = place(i);
            const double v = place(j);
            const auto value = static_cast<double>(
                work.grey[static_cast<std::size_t>(j) * kWindow + static_cast<std::size_t>(i)]);
            if (u * u + v * v <= 1.0 && value >= median) {
                work.pu[bright] = u;
                work.pv[bright] = v;
                work.pz[bright] = value;
                ++bright;
            }
        }
    }
    const Plane light = fit_plane(work.pu.data(), work.pv.data(), work.pz.data(), bright);

    // How deep each pixel is below that light, and how deep the ink is.
    count = 0;
    for (int j = 0; j < kWindow; ++j) {
        for (int i = 0; i < kWindow; ++i) {
            const double u = place(i);
            const double v = place(j);
            const std::size_t k =
                static_cast<std::size_t>(j) * kWindow + static_cast<std::size_t>(i);
            work.depth[k] = static_cast<float>(light.at(u, v) - static_cast<double>(work.grey[k]));
            if (u * u + v * v <= 1.0) {
                work.sorted[count++] = static_cast<double>(work.depth[k]);
            }
        }
    }
    const auto rank = static_cast<std::size_t>(kInkPercentile * static_cast<double>(count - 1));
    const std::span<double> depths = std::span(work.sorted).first(count);
    const auto inkiest = depths.begin() + static_cast<std::ptrdiff_t>(rank);
    std::ranges::nth_element(depths, inkiest);
    const double ink_depth = *inkiest;
    cut.contrast = std::max(ink_depth, 0.0);
    // A contrast of zero asked for would let a patch with no ink in it through to
    // divide by its depth; there is no glyph in a patch that is flat.
    if (!(cut.contrast >= min_contrast) || !(ink_depth >= kMinInkDepth)) {
        return cut;
    }

    // The letter is the dark shapes near the middle that do not run along the
    // window's edge.
    const std::vector<Shape> shapes =
        find_shapes(work, static_cast<float>(kInkThreshold * ink_depth));
    std::vector<std::uint8_t> keep(shapes.size() + 1, 0);
    std::size_t largest = shapes.size();
    for (std::size_t s = 0; s < shapes.size(); ++s) {
        const Shape& shape = shapes[s];
        const double far =
            std::hypot(shape.x + 0.5 - kWindow / 2.0, shape.y + 0.5 - kWindow / 2.0) / kPerHalfSide;
        if (shape.area < kSpeck || shape.on_edge > kMostOnEdge || far > kFarthest) {
            continue;
        }
        keep[s + 1] = 1;
        if (largest == shapes.size() || shape.area > shapes[largest].area) {
            largest = s;
        }
    }
    if (largest == shapes.size()) {
        return cut;
    }
    for (std::size_t s = 0; s < shapes.size(); ++s) {
        if (s != largest && keep[s + 1] != 0 && underlines(shapes[s], shapes[largest])) {
            keep[s + 1] = 0;
            const double dx = shapes[s].x - shapes[largest].x;
            const double dy = shapes[s].y - shapes[largest].y;
            cut.underline_turn = std::atan2(-dx, dy) * 180.0 / std::numbers::pi;
        }
    }

    // The ink of the kept shapes and the soft edge two pixels round them.
    for (std::size_t k = 0; k < kWindowPixels; ++k) {
        work.mask[k] = keep[work.label[k]] != 0 && work.label[k] != 0 ? 1 : 0;
    }
    for (int pass = 1; pass <= 2; ++pass) {
        for (int j = 0; j < kWindow; ++j) {
            for (int i = 0; i < kWindow; ++i) {
                const std::size_t k =
                    static_cast<std::size_t>(j) * kWindow + static_cast<std::size_t>(i);
                if (work.mask[k] != 0 || work.label[k] != 0) {
                    continue;
                }
                const auto set = [&](int x, int y) {
                    if (x < 0 || y < 0 || x >= kWindow || y >= kWindow) {
                        return false;
                    }
                    const std::uint8_t m = work.mask[static_cast<std::size_t>(y) * kWindow +
                                                     static_cast<std::size_t>(x)];
                    return m != 0 && std::cmp_less_equal(m, pass);
                };
                if (set(i - 1, j) || set(i + 1, j) || set(i, j - 1) || set(i, j + 1)) {
                    work.mask[k] = static_cast<std::uint8_t>(pass + 1);
                }
            }
        }
    }
    double weight = 0.0;
    double mx = 0.0;
    double my = 0.0;
    for (int j = 0; j < kWindow; ++j) {
        for (int i = 0; i < kWindow; ++i) {
            const std::size_t k =
                static_cast<std::size_t>(j) * kWindow + static_cast<std::size_t>(i);
            const double value =
                work.mask[k] != 0
                    ? std::clamp(static_cast<double>(work.depth[k]) / ink_depth, 0.0, 1.0)
                    : 0.0;
            work.map[k] = static_cast<float>(value);
            weight += value;
            mx += value * i;
            my += value * j;
        }
    }
    if (!(weight > 0.0)) {
        return cut;
    }
    mx /= weight;
    my /= weight;

    // The patch, centred on the letter's ink.
    for (int j = 0; j < kPatch; ++j) {
        for (int i = 0; i < kPatch; ++i) {
            float sum = 0.0F;
            for (int sy = 0; sy < 2; ++sy) {
                for (int sx = 0; sx < 2; ++sx) {
                    const double u = (i + 0.25 + 0.5 * sx) * 2.0 / kPatch - 1.0;
                    const double v = (j + 0.25 + 0.5 * sy) * 2.0 / kPatch - 1.0;
                    sum += window_at(work.map, mx + u * kPerHalfSide, my + v * kPerHalfSide);
                }
            }
            work.ink[static_cast<std::size_t>(j) * kPatch + static_cast<std::size_t>(i)] =
                sum / 4.0F;
        }
    }
    cut.has_ink = true;
    return cut;
}

float bilinear(const PatchMap& map, double iu, double iv) {
    const double x = std::clamp(iu, 0.0, kPatch - 1.0);
    const double y = std::clamp(iv, 0.0, kPatch - 1.0);
    const auto x0 = static_cast<int>(x);
    const auto y0 = static_cast<int>(y);
    const int x1 = std::min(x0 + 1, kPatch - 1);
    const int y1 = std::min(y0 + 1, kPatch - 1);
    const auto tx = static_cast<float>(x - x0);
    const auto ty = static_cast<float>(y - y0);
    const auto at = [&](int cx, int cy) {
        return map[static_cast<std::size_t>(cy) * kPatch + static_cast<std::size_t>(cx)];
    };
    const float top = at(x0, y0) * (1.0F - tx) + at(x1, y0) * tx;
    const float bottom = at(x0, y1) * (1.0F - tx) + at(x1, y1) * tx;
    return top * (1.0F - ty) + bottom * ty;
}

}  // namespace

GlyphReader::GlyphReader() {
    const auto& font = stroke_font();
    const std::array<const OutlineFace*, kTemplateFaces - 1> faces{
        &face_grotesque(), &face_rounded(), &face_humanist()};
    templates_.reserve(font.size() * kTemplateFaces);
    for (std::size_t g = 0; g < font.size(); ++g) {
        templates_.push_back({g, 0, render_template(font[g])});
        for (std::size_t f = 0; f < faces.size(); ++f) {
            templates_.push_back({g, f + 1, render_template(*faces[f], g)});
        }
    }
}

const GlyphReader& GlyphReader::standard() {
    static const GlyphReader reader;
    return reader;
}

GlyphRead GlyphReader::read(const GrayImage& board, Point centre, double half_side,
                            double min_contrast) const {
    Work& work = thread_work();
    GlyphRead result;
    ++detail::scan_tally().cells_read;

    const Cut cut = cut_letter(work, board, centre, half_side, min_contrast);
    result.contrast = cut.contrast;
    if (!cut.has_ink) {
        return result;
    }
    result.has_ink = true;
    result.underlined = cut.underline_turn.has_value();

    PatchMap& ink = work.ink;
    blur3(ink);

    // The ink at each of the turns, against each template. An underline says
    // which way up the die is, so only the turns near that are tried.
    const Circle& c = circle();
    const std::size_t count = c.pixel.size();
    for (auto& face : result.by_face) {
        face.fill(-2.0F);
    }
    auto& turned = work.turned;
    std::uint64_t compared = 0;
    const std::array<Trig, kAngles>& table = turns();
    for (int k = 0; k < kAngles; ++k) {
        if (cut.underline_turn && std::abs(std::remainder(k * kAngleStep - *cut.underline_turn,
                                                          360.0)) > kUnderlineSlack) {
            continue;
        }
        const double cos_a = table[static_cast<std::size_t>(k)].cos;
        const double sin_a = table[static_cast<std::size_t>(k)].sin;
        for (std::size_t m = 0; m < count; ++m) {
            // The template at p is the observed ink at the point p turned by the angle.
            const double qu = c.u[m] * cos_a - c.v[m] * sin_a;
            const double qv = c.u[m] * sin_a + c.v[m] * cos_a;
            turned[m] =
                bilinear(ink, (qu + 1.0) * kPatch / 2.0 - 0.5, (qv + 1.0) * kPatch / 2.0 - 0.5);
        }
        const std::span<float> span(turned.data(), count);
        if (!normalise(span)) {
            continue;
        }
        for (const Template& candidate : templates_) {
            const float score = dot(span, std::span<const float>(candidate.values));
            if (score > result.by_face[candidate.face][candidate.glyph]) {
                result.by_face[candidate.face][candidate.glyph] = score;
                result.turn_by_face[candidate.face][candidate.glyph] = static_cast<std::uint8_t>(k);
            }
        }
        compared += templates_.size();
    }
    if (compared == 0) {
        // No turn of the ink had any variation to compare: nothing was read, and the
        // scores would be the starting value of every glyph, in no order.
        result.has_ink = false;
        return result;
    }
    detail::scan_tally().comparisons += compared;
    rank_glyphs(result, std::nullopt, 0.0);
    return result;
}

void rank_glyphs(GlyphRead& read, std::optional<std::size_t> face, double others_cost) {
    if (!read.has_ink) {
        return;
    }
    std::array<GlyphScore, kGlyphCount> all{};
    for (std::size_t g = 0; g < kGlyphCount; ++g) {
        GlyphScore best{g, -2.0, 0.0};
        for (std::size_t f = 0; f < kTemplateFaces; ++f) {
            const double cost = face && f != *face ? others_cost : 0.0;
            const double score = static_cast<double>(read.by_face[f][g]) - cost;
            if (score > best.score) {
                best.score = score;
                best.rotation_degrees = read.turn_by_face[f][g] * kAngleStep;
            }
        }
        all[g] = best;
    }
    std::ranges::partial_sort(all, all.begin() + static_cast<std::ptrdiff_t>(read.best.size()),
                              [](const GlyphScore& a, const GlyphScore& b) {
                                  return a.score != b.score ? a.score > b.score : a.glyph < b.glyph;
                              });
    for (std::size_t r = 0; r < read.best.size(); ++r) {
        read.best[r] = all[r];
    }
    read.found = read.best.size();
}

}  // namespace sns::scan
