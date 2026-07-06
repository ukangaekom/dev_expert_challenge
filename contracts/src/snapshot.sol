// SPDX-License-Identifier: MIT
pragma solidity ^0.8.34;

interface ISnapshot {
    struct Record {
        string token;
        uint256 price;
        uint256 blockNumber;
        uint256 timestamp;
    }
}

contract Snapshot is ISnapshot {
    // ==============EVENTS =====================================
    // @dev The timestamp, blockNumber, price, token and tokenAddress are entirely dependent on Chainlink Price Feed, hence it is trusted.
    event SnapshotUpdated(
        address indexed tokenAddress,
        string token,
        uint256 price,
        uint256 blockNumber,
        uint256 timestamp
    );

    // ==============STATE VARIABLES =====================================
    address public forwarder;

    mapping(address => Snapshot.Record) public marketRecords;

    // ==============ERRORS =====================================
    error InvalidForwarderAddress();
    error UnauthorizedCaller();

    // ==============CONSTRUCTOR =====================================
    constructor(address _forwarder) {
        require(_forwarder != address(0), InvalidForwarderAddress());
        forwarder = _forwarder;
    }

    // ==============MODIFIDERS =====================================
    modifier onlyForwarder() {
        require(msg.sender == forwarder, UnauthorizedCaller());
        _;
    }

    // ==============INTERNAL FUNCTIONS =====================================
    function _snapshot(address token, Record calldata record) internal {
        marketRecords[token] = record;
        emit SnapshotUpdated(
            token,
            record.token,
            record.price,
            record.blockNumber,
            record.timestamp
        );
    }

    function _readSnapShot(
        address token
    ) internal view returns (Record memory) {
        return marketRecords[token];
    }

    // ==============EXTERNAL FUNCTIONS =====================================
    function snapshot(
        address token,
        Record calldata record
    ) external onlyForwarder {
        _snapshot(token, record);
    }

    function getLatestRecord(
        address token
    ) external view returns (Record memory) {
        return _readSnapShot(token);
    }
}
