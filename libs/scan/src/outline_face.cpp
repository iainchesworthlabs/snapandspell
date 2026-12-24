// SPDX-License-Identifier: GPL-3.0-or-later
#include "sns/scan/outline_face.hpp"

#include <algorithm>
#include <cmath>
#include <vector>

namespace sns::scan {

namespace {

struct Edge {
    double x0;
    double y0;
    double x1;
    double y1;
};

// The bar of an underlined letter, in outline units: under the baseline, a
// little narrower than the glyph.
constexpr double kUnderlineTop = 630.0;
constexpr double kUnderlineBottom = 760.0;
constexpr double kUnderlineShare = 0.90;

}  // namespace

void fill_glyph(const OutlineFace& face, std::size_t glyph, const GlyphPlacement& placement,
                bool underline, int width, int height, std::span<float> out, int samples) {
    const std::size_t pixels = static_cast<std::size_t>(std::max(width, 0)) *
                               static_cast<std::size_t>(std::max(height, 0));
    if (out.size() < pixels) {
        return;
    }
    std::ranges::fill(out.first(pixels), 0.0F);
    if (glyph >= face.glyphs.size() || pixels == 0 || samples < 1) {
        return;
    }

    const double scale = placement.cap_pixels / kOutlineCapHeight;
    std::vector<Edge> edges;
    double widest = 0.0;
    const OutlineGlyph& shape = face.glyphs[glyph];
    for (std::size_t c = shape.first; c < static_cast<std::size_t>(shape.first) + shape.count;
         ++c) {
        const OutlineContour& contour = face.contours[c];
        for (std::size_t k = 0; k < contour.count; ++k) {
            const OutlinePoint a = face.points[contour.first + k];
            const OutlinePoint b = face.points[contour.first + (k + 1) % contour.count];
            widest = std::max(widest, std::abs(static_cast<double>(a.x)));
            edges.push_back({placement.centre_x + a.x * scale, placement.centre_y + a.y * scale,
                             placement.centre_x + b.x * scale, placement.centre_y + b.y * scale});
        }
    }
    if (underline) {
        const double half = widest * kUnderlineShare * scale;
        const double left = placement.centre_x - half;
        const double right = placement.centre_x + half;
        const double top = placement.centre_y + kUnderlineTop * scale;
        const double bottom = placement.centre_y + kUnderlineBottom * scale;
        // Two upright sides, wound opposite ways: the only edges a scan line crosses.
        edges.push_back({left, bottom, left, top});
        edges.push_back({right, top, right, bottom});
    }

    struct Crossing {
        double x;
        int direction;
    };
    std::vector<Crossing> crossings;
    const float weight = 1.0F / static_cast<float>(samples);
    for (int y = 0; y < height; ++y) {
        float* row = out.data() + static_cast<std::size_t>(y) * static_cast<std::size_t>(width);
        for (int s = 0; s < samples; ++s) {
            const double line = y + (s + 0.5) / samples;
            crossings.clear();
            for (const Edge& e : edges) {
                const bool down = e.y0 <= line && e.y1 > line;
                const bool up = e.y1 <= line && e.y0 > line;
                if (down || up) {
                    const double t = (line - e.y0) / (e.y1 - e.y0);
                    crossings.push_back({e.x0 + t * (e.x1 - e.x0), down ? 1 : -1});
                }
            }
            std::ranges::sort(crossings, {}, &Crossing::x);
            int winding = 0;
            double from = 0.0;
            for (const Crossing& crossing : crossings) {
                const int before = winding;
                winding += crossing.direction;
                if (before == 0 && winding != 0) {
                    from = crossing.x;
                } else if (before != 0 && winding == 0) {
                    const double a = std::clamp(from, 0.0, static_cast<double>(width));
                    const double b = std::clamp(crossing.x, 0.0, static_cast<double>(width));
                    for (int x = static_cast<int>(a); x < width && x < b; ++x) {
                        const double covered =
                            std::min(b, x + 1.0) - std::max(a, static_cast<double>(x));
                        if (covered > 0.0) {
                            row[x] += weight * static_cast<float>(covered);
                        }
                    }
                }
            }
        }
        for (int x = 0; x < width; ++x) {
            row[x] = std::min(row[x], 1.0F);
        }
    }
}

}  // namespace sns::scan
