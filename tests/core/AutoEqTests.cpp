#include "sony/core/AutoEq.h"

#include <catch2/catch_test_macros.hpp>

#include <algorithm>
#include <cmath>
#include <numbers>
#include <numeric>
#include <vector>

using namespace sony::core::autoeq;

namespace {
std::vector<float> tone(double hz) {
    std::vector<float> s(BlockSize);
    for (std::size_t i = 0; i < s.size(); ++i) s[i] = static_cast<float>(std::sin(2 * std::numbers::pi * hz * i / 48000.0));
    return s;
}
std::size_t loudest(const std::vector<double>& levels) {
    return static_cast<std::size_t>(std::max_element(levels.begin(), levels.end()) - levels.begin());
}
}

TEST_CASE("Auto EQ finds a tone in the band that contains it", "[autoeq]") {
    for (bool tenBand : {false, true}) {
        const auto centers = bandCenters(tenBand);
        for (std::size_t b = 0; b < centers.size(); ++b)
            CHECK(loudest(bandLevels(tone(centers[b]), 48000, centers)) == b);
    }
}

TEST_CASE("Auto EQ leaves typical music alone and keeps loudness", "[autoeq]") {
    const auto centers = bandCenters(false);
    std::vector<double> typical;
    for (double c : centers) typical.push_back(referenceLevel(c) - 30);  // overall level must not matter
    for (double v : targetOffsets(typical, centers, 3)) CHECK(std::abs(v) < 1e-9);

    std::vector<double> bassHeavy = typical;
    bassHeavy[0] += 15;
    const auto offsets = targetOffsets(bassHeavy, centers, 2);
    CHECK(offsets[0] < -1);                         // cut the bass that is too strong
    CHECK(std::all_of(offsets.begin(), offsets.end(), [](double v) { return std::abs(v) <= 2; }));
    CHECK(std::abs(std::accumulate(offsets.begin(), offsets.end(), 0.0)) / offsets.size() < 0.25);  // loudness about the same
}

TEST_CASE("Auto EQ moves one step at a time and ignores small differences", "[autoeq]") {
    CHECK(stepToward({0, 0, 0, 1, -1, 0, 0}, {2, -2, 0.4, 1.5, 0, 0, 0.7}) == std::vector<int>{1, -1, 0, 1, 0, 0, 0});
}
