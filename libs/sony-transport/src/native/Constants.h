#pragma once

inline constexpr auto MAC_ADDR_STR_SIZE = 17;

// First-generation Sony protocol RFCOMM service UUID, as bytes.
inline unsigned char SERVICE_UUID_IN_BYTES[] = {
	0x96, 0xcc, 0x20, 0x3e, 0x50, 0x68, 0x46, 0xad,
	0xb3, 0x2d, 0xe3, 0x16, 0xf5, 0xe0, 0x69, 0xba
};

// Second-generation Sony protocol (WH-CH720N, WF/WH-1000XM5, newer XM4/WF-C700N units, etc).
inline constexpr auto SERVICE_UUID_V2 = "956C7B26-D49A-4BA8-B03F-B17D393CB6E2";
inline unsigned char SERVICE_UUID_V2_IN_BYTES[] = { // this is SERVICE_UUID_V2 in bytes
	0x95, 0x6c, 0x7b, 0x26, 0xd4, 0x9a, 0x4b, 0xa8,
	0xb0, 0x3f, 0xb1, 0x7d, 0x39, 0x3c, 0xb6, 0xe2
};

enum class SonyProtocolVersion : signed char
{
	V1 = 0,
	V2 = 1
};
