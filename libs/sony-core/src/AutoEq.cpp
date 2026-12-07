#include "sony/core/AutoEq.h"

#include <algorithm>
#include <cmath>
#include <complex>
#include <numbers>
#include <numeric>
#include <stdexcept>

namespace sony::core::autoeq {
namespace {

// How much of the measured imbalance to correct, in device steps per dB.
// A partial correction keeps the result close to the listener's own curve.
constexpr double StepsPerDb = 0.35;

void fft(std::vector<std::complex<double>>& a) {
    const std::size_t n = a.size();
    for (std::size_t i = 1, j = 0; i < n; ++i) {
        std::size_t bit = n >> 1;
        for (; j & bit; bit >>= 1) j ^= bit;
        j ^= bit;
        if (i < j) std::swap(a[i], a[j]);
    }
    for (std::size_t len = 2; len <= n; len <<= 1) {
        const auto w = std::polar(1.0, -2 * std::numbers::pi / static_cast<double>(len));
        for (std::size_t i = 0; i < n; i += len) {
            std::complex<double> wk = 1;
            for (std::size_t k = 0; k < len / 2; ++k, wk *= w) {
                const auto even = a[i + k], odd = a[i + k + len / 2] * wk;
                a[i + k] = even + odd;
                a[i + k + len / 2] = even - odd;
            }
        }
    }
}

} // namespace

std::vector<double> bandCenters(bool tenBand) {
    if (tenBand) return {31.5, 63, 125, 250, 500, 1000, 2000, 4000, 8000, 16000};
    return {63, 400, 1000, 2500, 6300, 16000};
}

std::vector<double> bandLevels(std::span<const float> block, double sampleRate, const std::vector<double>& centers) {
    if (block.size() != BlockSize) throw std::invalid_argument("autoeq block must hold BlockSize samples");
    std::vector<std::complex<double>> spectrum(BlockSize);
    for (std::size_t i = 0; i < BlockSize; ++i) {
        const double hann = 0.5 - 0.5 * std::cos(2 * std::numbers::pi * static_cast<double>(i) / BlockSize);
        spectrum[i] = block[i] * hann;
    }
    fft(spectrum);

    std::vector<double> levels;
    for (std::size_t b = 0; b < centers.size(); ++b) {
        // Bands meet halfway (on a log scale) between neighbouring centres.
        const double low = b == 0 ? 20.0 : std::sqrt(centers[b - 1] * centers[b]);
        const double high = b + 1 == centers.size() ? 20000.0 : std::sqrt(centers[b] * centers[b + 1]);
        const auto bin = [&](double hz) {
            return std::clamp<std::size_t>(static_cast<std::size_t>(std::lround(hz * BlockSize / sampleRate)), 1, BlockSize / 2);
        };
        double power = 0;
        for (std::size_t k = bin(low); k < bin(high); ++k) power += std::norm(spectrum[k]);
        levels.push_back(10 * std::log10(power / std::log2(high / low) + 1e-12));
    }
    return levels;
}

double referenceLevel(double hz) {
    // Long-term music spectra fall a few dB per octave above the low mids and
    // level off in the bass. Tune here if the result sounds too bright or dull.
    return std::min(6.0, -4.0 * std::log2(hz / 1000.0));
}

std::vector<double> targetOffsets(const std::vector<double>& levels, const std::vector<double>& centers, int strength) {
    if (levels.size() != centers.size() || levels.empty()) throw std::invalid_argument("autoeq level and band counts differ");
    const double limit = strength;
    std::vector<double> diff(levels.size());
    for (std::size_t i = 0; i < levels.size(); ++i) diff[i] = levels[i] - referenceLevel(centers[i]);
    const double mean = std::accumulate(diff.begin(), diff.end(), 0.0) / static_cast<double>(diff.size());

    std::vector<double> out(diff.size());
    for (std::size_t i = 0; i < diff.size(); ++i) out[i] = std::clamp(-(diff[i] - mean) * StepsPerDb, -limit, limit);
    // Clamping can shift the average; re-centre so the loudness stays put.
    const double drift = std::accumulate(out.begin(), out.end(), 0.0) / static_cast<double>(out.size());
    for (auto& v : out) v = std::clamp(v - drift, -limit, limit);
    return out;
}

std::vector<int> stepToward(const std::vector<int>& current, const std::vector<double>& target) {
    std::vector<int> out(current);
    for (std::size_t i = 0; i < out.size() && i < target.size(); ++i) {
        if (target[i] - out[i] > 0.8) ++out[i];
        else if (out[i] - target[i] > 0.8) --out[i];
    }
    return out;
}

} // namespace sony::core::autoeq
