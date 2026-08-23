// SPDX-License-Identifier: MIT
pragma solidity ^0.8.34;

import {ReceiverTemplate} from "./interfaces/ReceiverTemplate.sol";

contract Snapshot is ReceiverTemplate {

    // ============== STRUCT ====================================
    struct Record {
        string token;
        uint256 price;
        uint256 blockNumber;
        uint256 timestamp;
    }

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

    mapping(address => Record) public marketRecords;

    // ==============ERRORS =====================================
    error UnauthorizedCaller();

    // ==============CONSTRUCTOR =====================================
    constructor(address _forwarder) ReceiverTemplate(_forwarder) {}

    // ==============MODIFIERS =====================================
  

    // ==============EXTERNAL FUNCTIONS =====================================
    
    function getLatestRecord(
        address token
    ) external view returns (Record memory) {
        return _readSnapShot(token);
    }

    // ---------------------- CRE Report Function ---------------------------
    function _processReport(bytes calldata report) internal override {
        (address token, string memory tokenName, uint256 price, uint256 blockNumber, uint256 timestamp) = abi.decode(report, (address, string, uint256, uint256, uint256));

        // Implementation of Core Update Logic
        _snapshot(token, Record({ token: tokenName, price: price, blockNumber: blockNumber, timestamp: timestamp }));
    }

    // ==============INTERNAL FUNCTIONS =====================================
    function _snapshot(address token, Record memory record) internal {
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
}

