// "sonyctl autoeq": adapt the headphones' equalizer to what is playing.
//
// Captures the default PipeWire output (the sound sent to the headphones, not
// the microphone) with pw-record, measures its tonal balance, and nudges the
// equalizer a step at a time through sonyd. Audio stays in memory.

#include "AutoEqCommand.h"

#include "sony/core/AutoEq.h"
#include "sony/core/IpcClient.h"
#include "sony/core/JsonProtocol.h"

#include <algorithm>
#include <atomic>
#include <chrono>
#include <csignal>
#include <cstdio>
#include <fstream>
#include <cstring>
#include <iostream>
#include <optional>
#include <spawn.h>
#include <stdexcept>
#include <string>
#include <sys/wait.h>
#include <poll.h>
#include <unistd.h>
#include <vector>

extern char** environ;

namespace {

using Json = sony::core::JsonProtocol::Json;
using Clock = std::chrono::steady_clock;
namespace autoeq = sony::core::autoeq;

constexpr double SampleRate = 48000;
constexpr auto ChangeInterval = std::chrono::seconds(5);

std::atomic<bool> g_stop{false};
void onSignal(int) { g_stop.store(true); }

Json call(sony::core::IpcClient& client, const char* method, Json params = Json::object()) {
    const Json request{{"version", sony::core::JsonProtocol::Version}, {"id", 1}, {"method", method}, {"params", std::move(params)}};
    const auto reply = Json::parse(client.request(request.dump(), std::chrono::seconds(10)));
    if (!reply.value("ok", false)) throw std::runtime_error(reply["error"].value("message", "sonyd refused the request"));
    return reply["data"];
}

// pw-record writing mono 32-bit float samples of the default output to a pipe.
struct Capture {
    pid_t pid{-1};
    int fd{-1};
    Capture() {
        int pipeFds[2];
        if (::pipe(pipeFds) != 0) throw std::runtime_error("Cannot create a pipe for audio capture");
        posix_spawn_file_actions_t actions;
        posix_spawn_file_actions_init(&actions);
        posix_spawn_file_actions_adddup2(&actions, pipeFds[1], STDOUT_FILENO);
        posix_spawn_file_actions_addclose(&actions, pipeFds[0]);
        std::vector<std::string> args{"pw-record", "--raw", "--format", "f32", "--channels", "1", "--rate", "48000",
            "-P", "{ stream.capture.sink=true node.name=sony-auto-eq media.name=\"Sony auto EQ\" }", "-"};
        std::vector<char*> argv;
        for (auto& a : args) argv.push_back(a.data());
        argv.push_back(nullptr);
        const int rc = ::posix_spawnp(&pid, "pw-record", &actions, nullptr, argv.data(), environ);
        posix_spawn_file_actions_destroy(&actions);
        ::close(pipeFds[1]);
        if (rc != 0) {
            ::close(pipeFds[0]);
            throw std::runtime_error("Cannot start pw-record (part of PipeWire): " + std::string(std::strerror(rc)));
        }
        fd = pipeFds[0];
    }
    ~Capture() {
        ::close(fd);
        ::kill(pid, SIGTERM);
        ::waitpid(pid, nullptr, 0);
    }
    Capture(const Capture&) = delete;
    Capture& operator=(const Capture&) = delete;
};

// The equalizer as found when auto EQ took over, and what it has written since.
struct Session {
    bool tenBand{};
    std::vector<int> base;      // device values in write order (Clear Bass first on 5-band devices)
    int startPreset{};
    Json expected;              // equalizer state to compare with; null right after a write
    std::vector<int> offsets;
    bool wrote{false};
};

// After a reconnect sonyd reports an empty equalizer until it has read the
// headphones again; treat only a confirmed reading as the equalizer.
bool equalizerKnown(const Json& snap) {
    return snap.value("connected", false) && snap["capabilities"].value("equalizer", false)
        && snap["features"].value("equalizer", Json::object()).value("availability", "") == "valid";
}

std::optional<Session> startSession(const Json& snap) {
    if (!equalizerKnown(snap)) return std::nullopt;
    Session s;
    s.tenBand = snap["capabilities"].value("tenBandEqualizer", false);
    const auto& eq = snap["equalizer"];
    if (!s.tenBand) s.base.push_back(eq.value("clearBass", 0));
    for (int v : eq["bands"]) s.base.push_back(v);
    if (s.base.size() != autoeq::bandCenters(s.tenBand).size())
        throw std::runtime_error("The headphones reported an unexpected number of equalizer bands");
    s.startPreset = eq.value("preset", 0);
    s.expected = eq;
    s.offsets.assign(s.base.size(), 0);
    return s;
}

// The curve auto EQ started from, for the app to draw next to the adapted one.
std::string basePath(const std::string& socketPath) { return socketPath + ".autoeq.json"; }

void saveBase(const std::string& path, const Session& s) {
    const Json base = s.tenBand ? Json{{"clearBass", nullptr}, {"bands", s.base}}
        : Json{{"clearBass", s.base[0]}, {"bands", std::vector<int>(s.base.begin() + 1, s.base.end())}};
    { std::ofstream(path + ".tmp") << base.dump() << "\n"; }
    std::rename((path + ".tmp").c_str(), path.c_str());
}

Json write(sony::core::IpcClient& client, const Session& s, const std::vector<int>& values) {
    if (s.tenBand) return call(client, "eqCustom", {{"bands", values}});
    return call(client, "eqCustom", {{"clearBass", values[0]}, {"bands", std::vector<int>(values.begin() + 1, values.end())}});
}

void restore(sony::core::IpcClient& client, const Session& s) {
    // Custom writes land in one preset slot. If the listener started in that
    // slot, put its bands back; otherwise switch back to the preset they had.
    const int current = call(client, "snapshot")["equalizer"].value("preset", -1);
    if (s.startPreset == current) write(client, s, s.base);
    else call(client, "eqPreset", {{"preset", s.startPreset}});
}

} // namespace

int runAutoEq(const std::string& socketPath, int strength) {
    std::cout << std::unitbuf;  // show progress at once in journalctl, not at exit
    sony::core::IpcClient client(socketPath);
    if (!client.isDaemonRunning()) {
        std::cerr << "Error: autoeq needs sonyd. Start sonyd first.\n";
        return 1;
    }
    std::signal(SIGINT, onSignal);
    std::signal(SIGTERM, onSignal);

    std::optional<Capture> capture;
    try { capture.emplace(); }
    catch (const std::exception& ex) { std::cerr << "Error: " << ex.what() << "\n"; return 1; }
    std::cout << "Auto EQ on (strength " << strength << "). Press Ctrl+C to stop and restore the equalizer.\n";

    std::optional<Session> session;
    std::vector<float> samples;
    std::vector<double> average;
    std::vector<char> pending;  // bytes of a sample split across reads
    auto now = Clock::now();
    auto nextAnalysis = now, nextChange = now, lastSound = now - std::chrono::hours(1);
    int exitCode = 0;
    bool restoreOnExit = true;

    try {
        while (!g_stop.load()) {
            pollfd pfd{capture->fd, POLLIN, 0};
            if (::poll(&pfd, 1, 100) > 0) {
                char buf[16384];
                const auto n = ::read(capture->fd, buf, sizeof buf);
                if (n <= 0) throw std::runtime_error("Audio capture stopped");
                pending.insert(pending.end(), buf, buf + n);
                const std::size_t whole = pending.size() / sizeof(float);
                const std::size_t old = samples.size();
                samples.resize(old + whole);
                std::memcpy(samples.data() + old, pending.data(), whole * sizeof(float));
                pending.erase(pending.begin(), pending.begin() + static_cast<long>(whole * sizeof(float)));
                if (samples.size() > autoeq::BlockSize)
                    samples.erase(samples.begin(), samples.end() - autoeq::BlockSize);
            }
            now = Clock::now();

            if (now >= nextAnalysis && samples.size() == autoeq::BlockSize && session) {
                nextAnalysis = now + std::chrono::milliseconds(250);
                double energy = 0;
                for (float v : samples) energy += double(v) * v;
                if (energy / autoeq::BlockSize > 1e-6) {  // skip near silence
                    lastSound = now;
                    const auto levels = autoeq::bandLevels(samples, SampleRate, autoeq::bandCenters(session->tenBand));
                    if (average.empty()) average = levels;
                    // Running average over roughly the last 25 seconds; shorter
                    // windows follow single notes and make bands flip back and forth.
                    for (std::size_t i = 0; i < levels.size(); ++i) average[i] += (levels[i] - average[i]) * 0.01;
                }
            }

            if (now < nextChange) continue;
            nextChange = now + ChangeInterval;
            const auto snap = call(client, "snapshot");
            if (!equalizerKnown(snap)) continue;  // keep the base curve across reconnects
            if (!session) {
                session = startSession(snap);
                if (session) saveBase(basePath(socketPath), *session);
                average.clear();
                continue;
            }
            if (session->expected.is_null()) {
                // Headphones may report a write slightly differently from the
                // request, so the first report after a write is the new baseline.
                session->expected = snap["equalizer"];
            } else if (snap["equalizer"] != session->expected) {
                // Someone changed the equalizer (app, phone or CLI). Respect it.
                std::cout << "Equalizer changed elsewhere; auto EQ stopped. Expected " << session->expected.dump()
                          << ", found " << snap["equalizer"].dump() << "\n";
                restoreOnExit = false;
                break;
            }
            if (average.empty() || now - lastSound > std::chrono::seconds(2)) continue;

            const auto offsets = autoeq::stepToward(session->offsets, autoeq::targetOffsets(average, autoeq::bandCenters(session->tenBand), strength));
            if (offsets == session->offsets) continue;
            const int lo = session->tenBand ? 0 : -10, hi = session->tenBand ? 12 : 10;
            std::vector<int> values(offsets.size());
            for (std::size_t i = 0; i < values.size(); ++i) values[i] = std::clamp(session->base[i] + offsets[i], lo, hi);
            write(client, *session, values);
            session->expected = nullptr;
            session->offsets = offsets;
            session->wrote = true;
            std::cout << "Offsets:";
            for (int v : offsets) std::cout << ' ' << (v > 0 ? "+" : "") << v;
            std::cout << "\n";
        }
    } catch (const std::exception& ex) {
        std::cerr << "Error: " << ex.what() << "\n";
        exitCode = 1;
    }

    if (restoreOnExit && session && session->wrote) {
        try {
            restore(client, *session);
            std::cout << "Equalizer restored.\n";
        } catch (const std::exception& ex) {
            std::cerr << "Could not restore the equalizer: " << ex.what() << "\n";
        }
    }
    std::remove(basePath(socketPath).c_str());
    return exitCode;
}
