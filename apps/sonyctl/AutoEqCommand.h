#pragma once

#include <string>

// Runs the adaptive equalizer until SIGINT/SIGTERM, then restores the
// equalizer it found. Needs sonyd and PipeWire's pw-record. Returns an exit code.
int runAutoEq(const std::string& socketPath, int strength);
