#include "sony/core/IpcProtocol.h"
#include "sony/core/JsonProtocol.h"
#include "sony/protocol/EqualizerPresets.h"
#include <algorithm>
#include <charconv>
#include <optional>
#include <sstream>

namespace sony::core {

namespace {

std::vector<std::string> splitTokens(std::string_view str) {
    std::vector<std::string> tokens;
    std::string cur;
    for (char c : str) {
        if (std::isspace(static_cast<unsigned char>(c))) {
            if (!cur.empty()) {
                tokens.push_back(std::move(cur));
                cur.clear();
            }
        } else {
            cur += c;
        }
    }
    if (!cur.empty()) {
        tokens.push_back(std::move(cur));
    }
    return tokens;
}

std::string toLower(std::string_view s) {
    std::string res(s);
    std::transform(res.begin(), res.end(), res.begin(), [](unsigned char c) {
        return std::tolower(c);
    });
    return res;
}

int parsePresetName(std::string_view name) {
    return protocol::equalizerPresetFromName(name);
}

std::string presetToString(int preset) {
    return protocol::equalizerPresetName(preset);
}

std::optional<int> parseInt(const std::string& text) {
    int value{};
    const auto* end = text.data() + text.size();
    auto [ptr, ec] = std::from_chars(text.data(), end, value);
    if (ec != std::errc{} || ptr != end) return std::nullopt;
    return value;
}

// "on", "auto" or no argument enable; "off" disables; anything else is an error.
std::optional<bool> parseSwitch(const std::vector<std::string>& args) {
    if (args.empty()) return true;
    auto arg = toLower(args[0]);
    if (arg == "on" || arg == "auto") return true;
    if (arg == "off") return false;
    return std::nullopt;
}

// Text write commands go through JsonProtocol so sonyctl and the GUI share
// one set of argument range and device capability checks.
IpcResponse executeJson(IDeviceService& service, const char* method, JsonProtocol::Json params, std::string okMessage) {
    auto reply = JsonProtocol::execute({{"version", JsonProtocol::Version}, {"id", 0},
                                        {"method", method}, {"params", std::move(params)}}, service);
    if (reply.value("ok", false)) return {true, std::move(okMessage), {}};
    return {false, reply["error"].value("message", std::string("Command failed")), {}};
}

} // namespace

std::string IpcProtocol::executeLine(std::string_view line, IDeviceService& service) {
    auto start = line.find_first_not_of(" \r\t");
    if (start != std::string_view::npos && (line[start] == '{' || line[start] == '[')) return JsonProtocol::executeLine(line, service);
    return serializeResponse(execute(parseCommand(line), service));
}

IpcCommand IpcProtocol::parseCommand(std::string_view line) {
    IpcCommand cmd;
    cmd.raw = std::string(line);
    auto tokens = splitTokens(line);
    if (tokens.empty()) {
        return cmd;
    }

    std::string verb = toLower(tokens[0]);
    if (verb == "devices") {
        cmd.type = IpcCommandType::Devices;
    } else if (verb == "info") {
        cmd.type = IpcCommandType::Info;
    } else if (verb == "battery") {
        cmd.type = IpcCommandType::Battery;
    } else if (verb == "anc") {
        cmd.type = IpcCommandType::Anc;
    } else if (verb == "ambient") {
        cmd.type = IpcCommandType::Ambient;
    } else if (verb == "eq") {
        if (tokens.size() > 1 && toLower(tokens[1]) == "get") {
            cmd.type = IpcCommandType::EqGet;
        } else if (tokens.size() > 1 && toLower(tokens[1]) == "preset") {
            cmd.type = IpcCommandType::EqPreset;
        } else if (tokens.size() > 1 && toLower(tokens[1]) == "custom") {
            cmd.type = IpcCommandType::EqCustom;
        } else {
            cmd.type = IpcCommandType::EqPreset;
        }
    } else if (verb == "dsee") {
        cmd.type = IpcCommandType::Dsee;
    } else if (verb == "autopoweroff" || verb == "apo") {
        cmd.type = IpcCommandType::AutoPowerOff;
    } else if (verb == "status") {
        cmd.type = IpcCommandType::Status;
    }

    if (tokens.size() > 1) {
        cmd.args.assign(tokens.begin() + 1, tokens.end());
    }

    return cmd;
}

std::string IpcProtocol::serializeResponse(const IpcResponse& response) {
    std::string encodedData = response.data;
    for (char& c : encodedData) {
        if (c == '\n') c = '\x1e';
    }
    std::ostringstream oss;
    oss << (response.success ? "OK" : "ERR") << "|"
        << response.message << "|"
        << encodedData << "\n";
    return oss.str();
}

IpcResponse IpcProtocol::parseResponse(std::string_view line) {
    IpcResponse resp;
    while (!line.empty() && (line.back() == '\n' || line.back() == '\r')) {
        line.remove_suffix(1);
    }
    size_t firstPipe = line.find('|');
    if (firstPipe == std::string_view::npos) {
        resp.success = false;
        resp.message = std::string(line);
        return resp;
    }

    auto status = line.substr(0, firstPipe);
    resp.success = (status == "OK");

    size_t secondPipe = line.find('|', firstPipe + 1);
    if (secondPipe == std::string_view::npos) {
        resp.message = std::string(line.substr(firstPipe + 1));
    } else {
        resp.message = std::string(line.substr(firstPipe + 1, secondPipe - firstPipe - 1));
        std::string rawData = std::string(line.substr(secondPipe + 1));
        for (char& c : rawData) {
            if (c == '\x1e') c = '\n';
        }
        resp.data = std::move(rawData);
    }

    return resp;
}

IpcResponse IpcProtocol::execute(const IpcCommand& cmd, IDeviceService& service) {
    IpcResponse resp;

    if (cmd.type == IpcCommandType::Devices) {
        auto devs = service.discoverDevices();
        std::ostringstream oss;
        for (size_t i = 0; i < devs.size(); ++i) {
            oss << devs[i].name << " [" << devs[i].address << "]";
            if (i + 1 < devs.size()) oss << "\n";
        }
        resp.success = true;
        resp.message = std::to_string(devs.size()) + " devices found";
        resp.data = oss.str();
        return resp;
    }

    auto* dev = service.activeDevice();
    if (cmd.type == IpcCommandType::Status) {
        resp.success = service.isConnected();
        resp.message = resp.success ? "Connected" : dev ? "Device disconnected" : "No device selected";
        if (dev) resp.data = "model=" + dev->name();
        return resp;
    }
    if (!dev || !dev->isConnected()) {
        resp.success = false;
        resp.message = "No device connected";
        return resp;
    }

    auto snap = dev->snapshot();

    try {
        switch (cmd.type) {
        case IpcCommandType::Info: {
            std::ostringstream oss;
            oss << dev->name() << "\n\n"
                << "Protocol: " << (dev->protocolVersion() == SonyProtocolVersion::V1 ? "v1" : "v2") << "\n"
                << "Firmware: " << (snap->firmware.empty() ? "Unknown" : snap->firmware) << "\n"
                << "Codec: " << (snap->codec.empty() ? "Unknown" : snap->codec) << "\n";
            if (snap->battery.main.has_value()) {
                oss << "Battery: " << *snap->battery.main << "%\n";
            }
            if (snap->battery.left) oss << "Left: " << *snap->battery.left << "%\n";
            if (snap->battery.right) oss << "Right: " << *snap->battery.right << "%\n";
            if (snap->battery.caseBattery) oss << "Case: " << *snap->battery.caseBattery << "%\n";
            oss << "\nNoise Control:\n  ";
            if (snap->noiseControl.mode == protocol::NoiseControlMode::NoiseCancelling) {
                oss << "Noise Cancelling\n";
            } else if (snap->noiseControl.mode == protocol::NoiseControlMode::Ambient) {
                oss << "Ambient (Level " << snap->noiseControl.ambientLevel << ")\n";
            } else {
                oss << "Off\n";
            }

            oss << "\nCapabilities:\n";
            const auto& caps = dev->capabilities();
            if (caps.noiseCancelling) oss << "  ANC\n";
            if (caps.ambientSound) oss << "  Ambient Sound\n";
            if (caps.equalizer) oss << (caps.tenBandEqualizer ? "  Equalizer (10-band)\n" : "  Equalizer\n");
            if (caps.clearBass) oss << "  Clear Bass\n";
            if (caps.dsee) oss << "  DSEE\n";
            if (caps.speakToChat) oss << "  Speak-to-Chat\n";
            if (caps.adaptiveVolume) oss << "  Adaptive Volume\n";

            resp.success = true;
            resp.message = dev->name();
            resp.data = oss.str();
            return resp;
        }

        case IpcCommandType::Battery: {
            std::ostringstream oss;
            if (snap->battery.left.has_value() && snap->battery.right.has_value()) {
                oss << "Left: " << *snap->battery.left << "%, Right: " << *snap->battery.right << "%";
                if (snap->battery.caseBattery.has_value()) {
                    oss << ", Case: " << *snap->battery.caseBattery << "%";
                }
            } else if (snap->battery.main.has_value()) {
                oss << "Battery: " << *snap->battery.main << "%";
            } else {
                oss << "Battery: Unknown";
            }
            if (snap->battery.charging) {
                oss << " (Charging)";
            }
            resp.success = true;
            resp.message = "Battery status";
            resp.data = oss.str();
            return resp;
        }

        case IpcCommandType::Anc: {
            auto on = parseSwitch(cmd.args);
            if (!on) return {false, "Expected on or off", {}};
            return executeJson(service, "anc", {{"enabled", *on}}, *on ? "ANC enabled" : "ANC disabled");
        }

        case IpcCommandType::Ambient: {
            if (!cmd.args.empty() && toLower(cmd.args[0]) == "off") {
                return executeJson(service, "anc", {{"enabled", false}}, "Ambient sound disabled");
            }
            int level = 10;
            if (!cmd.args.empty()) {
                auto parsed = parseInt(cmd.args[0]);
                if (!parsed) return {false, "Expected an ambient level 1-20 or off", {}};
                level = *parsed;
            }
            return executeJson(service, "ambient", {{"level", level}},
                               "Ambient sound set to level " + std::to_string(level));
        }

        case IpcCommandType::EqGet: {
            std::ostringstream oss;
            oss << "Preset: " << presetToString(snap->equalizer.preset) << "\n";
            if (!dev->capabilities().tenBandEqualizer) {
                oss << "Clear Bass: " << snap->equalizer.clearBass << "\n";
            }
            oss << "Bands: [";
            for (size_t i = 0; i < snap->equalizer.bands.size(); ++i) {
                oss << snap->equalizer.bands[i];
                if (i + 1 < snap->equalizer.bands.size()) oss << ", ";
            }
            oss << "]";
            resp.success = true;
            resp.message = "Equalizer state";
            resp.data = oss.str();
            return resp;
        }

        case IpcCommandType::EqPreset: {
            std::string presetName = cmd.args.empty() ? "off" : cmd.args[0];
            if (presetName == "preset" && cmd.args.size() > 1) {
                presetName = cmd.args[1];
            }
            int preset = parsePresetName(presetName);
            if (preset < 0 || preset > 255) {
                resp.success = false;
                resp.message = "Unknown preset: " + presetName;
                return resp;
            }
            return executeJson(service, "eqPreset", {{"preset", preset}},
                               "Equalizer set to preset " + presetToString(preset));
        }

        case IpcCommandType::EqCustom: {
            size_t startIdx = (!cmd.args.empty() && toLower(cmd.args[0]) == "custom") ? 1 : 0;
            std::vector<int> values;
            for (size_t i = startIdx; i < cmd.args.size(); ++i) {
                auto parsed = parseInt(cmd.args[i]);
                if (!parsed) return {false, "Expected a number: " + cmd.args[i], {}};
                values.push_back(*parsed);
            }
            JsonProtocol::Json params;
            if (dev->capabilities().tenBandEqualizer) {
                // 10-band devices (e.g. WH-1000XM6) have no separate Clear
                // Bass slot: args are the 10 raw band values directly,
                // "eq custom <b1> ... <b10>". Sound Connect's dB mapping for
                // this scale hasn't been reverse-engineered, so all 10 must
                // be given explicitly rather than defaulting unset ones to
                // an unverified "flat" value -- see issue #10.
                if (values.size() != 10) {
                    return {false, "This device has a 10-band equalizer with no Clear Bass "
                                   "control: eq custom <b1> ... <b10> (raw 0-12 each)", {}};
                }
                params = {{"bands", values}};
            } else {
                if (values.size() != 6) {
                    return {false, "Usage: eq custom <clearBass> <b1> ... <b5> (-10..10 each)", {}};
                }
                params = {{"clearBass", values[0]}, {"bands", std::vector<int>(values.begin() + 1, values.end())}};
            }
            return executeJson(service, "eqCustom", std::move(params), "Custom EQ applied");
        }

        case IpcCommandType::Dsee: {
            auto on = parseSwitch(cmd.args);
            if (!on) return {false, "Expected on, off or auto", {}};
            return executeJson(service, "dsee", {{"enabled", *on}}, *on ? "DSEE enabled" : "DSEE disabled");
        }

        case IpcCommandType::AutoPowerOff: {
            auto idx = cmd.args.empty() ? std::nullopt : parseInt(cmd.args[0]);
            if (!idx) return {false, "Expected an auto power off index 0-5", {}};
            return executeJson(service, "autoPowerOff", {{"index", *idx}},
                               "Auto power off set to index " + std::to_string(*idx));
        }

        case IpcCommandType::Status: {
            resp.success = true;
            resp.message = "Connected";
            resp.data = "model=" + dev->name();
            return resp;
        }

        default:
            resp.success = false;
            resp.message = "Unknown command: " + cmd.raw;
            return resp;
        }
    } catch (const std::exception& ex) {
        resp.success = false;
        resp.message = "Command failed: " + std::string(ex.what());
        return resp;
    }
}

} // namespace sony::core
