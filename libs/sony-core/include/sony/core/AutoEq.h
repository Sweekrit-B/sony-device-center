#pragma once

// Spectral analysis for the adaptive equalizer ("sonyctl autoeq").
//
// The idea: measure how loud each equalizer band is in what is playing,
// compare that balance with a typical music balance, and nudge each band a
// few steps the other way. Pure functions with no I/O, so they can be tested.

#include <cstddef>
#include <span>
#include <vector>

namespace sony::core::autoeq {

// Samples per analysis block (mono). About 0.17 s at 48 kHz.
inline constexpr std::size_t BlockSize = 8192;

// Centre frequency of each writable band, in the order the device takes them.
// Legacy layout: Clear Bass first, then 400 Hz to 16 kHz. Ten-band layout
// (WH-1000XM6): 31 Hz to 16 kHz.
[[nodiscard]] std::vector<double> bandCenters(bool tenBand);

// Level of each band in dB per octave for one block, so wide and narrow bands
// compare fairly. `block` must hold BlockSize samples.
[[nodiscard]] std::vector<double> bandLevels(std::span<const float> block, double sampleRate,
                                             const std::vector<double>& centers);

// Assumed level of typical music at a frequency, dB per octave, relative to 1 kHz.
[[nodiscard]] double referenceLevel(double hz);

// Change per band in device steps (unrounded, within +-strength) that moves
// the measured balance towards the reference. The mean change is about zero, so
// the overall loudness stays about the same.
[[nodiscard]] std::vector<double> targetOffsets(const std::vector<double>& levels,
                                                const std::vector<double>& centers, int strength);

// Moves each offset at most one step towards the target. Differences under
// 0.6 of a step are ignored, so the curve does not flicker.
[[nodiscard]] std::vector<int> stepToward(const std::vector<int>& current, const std::vector<double>& target);

} // namespace sony::core::autoeq
