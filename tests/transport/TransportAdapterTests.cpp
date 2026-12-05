#include <catch2/catch_test_macros.hpp>
#include "sony/transport/FakeTransport.h"
#include "sony/transport/BluetoothConnectorTransport.h"
#include "IBluetoothConnector.h"

#include <algorithm>
#include <array>

using namespace sony::transport;
using namespace sony;

namespace {

class MockConnector final : public IBluetoothConnector {
public:
    int send(char* buf, size_t length) override {
        if (!_connected) throw RecoverableException("Not connected", true);
        sent.assign(buf, buf + length);
        return static_cast<int>(length);
    }

    int recv(char* buf, size_t length) override {
        if (!_connected) throw RecoverableException("Not connected", true);
        if (incoming.empty()) throw RecoverableException("No data", false);
        size_t toCopy = std::min(length, incoming.size());
        std::copy_n(incoming.data(), toCopy, buf);
        incoming.erase(incoming.begin(), incoming.begin() + toCopy);
        return static_cast<int>(toCopy);
    }

    void connect(const std::string& addrStr) override {
        connectedAddr = addrStr;
        _connected = true;
    }

    void disconnect() noexcept override {
        _connected = false;
    }

    bool isConnected() noexcept override {
        return _connected;
    }

    std::vector<BluetoothDevice> getConnectedDevices() override {
        return devices;
    }

    SonyProtocolVersion getProtocolVersion() noexcept override {
        return version;
    }

    bool _connected{false};
    std::string connectedAddr;
    std::vector<char> sent;
    std::vector<char> incoming;
    std::vector<BluetoothDevice> devices;
    SonyProtocolVersion version{SonyProtocolVersion::V2};
};

} // namespace

TEST_CASE("BluetoothConnectorTransport wraps an IBluetoothConnector as ITransport", "[transport][adapter]")
{
    auto mock = std::make_unique<MockConnector>();
    MockConnector* rawMock = mock.get();

    BluetoothConnectorTransport transport(std::move(mock));
    REQUIRE_FALSE(transport.isConnected());

    transport.connect(DeviceAddress("AA:BB:CC:DD:EE:FF"));
    REQUIRE(transport.isConnected());
    REQUIRE(rawMock->connectedAddr == "AA:BB:CC:DD:EE:FF");

    // Test send
    std::vector<std::byte> out = {std::byte{0x3e}, std::byte{0x0c}, std::byte{0x3c}};
    size_t sent = transport.send(out);
    REQUIRE(sent == 3);
    REQUIRE(rawMock->sent.size() == 3);
    REQUIRE(static_cast<uint8_t>(rawMock->sent[0]) == 0x3e);

    // Test receive
    rawMock->incoming = {'H', 'e', 'l', 'l', 'o'};
    std::array<std::byte, 10> inBuf{};
    size_t recvd = transport.receive(inBuf);
    REQUIRE(recvd == 5);
    REQUIRE(static_cast<char>(inBuf[0]) == 'H');

    // Test discovery adapter
    rawMock->devices = {{"WH-1000XM4", "11:22:33:44:55:66"}};
    BluetoothConnectorDiscovery discovery(rawMock);
    auto discovered = discovery.discover();
    REQUIRE(discovered.size() == 1);
    REQUIRE(discovered[0].name == "WH-1000XM4");
    REQUIRE(discovered[0].address.str() == "11:22:33:44:55:66");

    transport.disconnect();
    REQUIRE_FALSE(transport.isConnected());
}
