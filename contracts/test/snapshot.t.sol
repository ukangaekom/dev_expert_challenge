// SPDX-License-Identifier: MIT
pragma solidity ^0.8.34;

import {Test, console} from "forge-std/Test.sol";
import {Snapshot} from "../src/snapshot.sol";
import {ReceiverTemplate} from "../src/interfaces/ReceiverTemplate.sol";



contract SnapshotHarness is Snapshot {

     constructor(address _forwarder) Snapshot(_forwarder) {}

    function update_snapshot(address token, Snapshot.Record memory record) external returns (Snapshot.Record memory) {
        super._snapshot(token, record);
        return record;
    }
}


contract SnapshotTest is Test {
    SnapshotHarness public snapshot;
    address public forwarder;
    address public nonForwarder;

    event SnapshotUpdated(
        address indexed tokenAddress,
        string token,
        uint256 price,
        uint256 blockNumber,
        uint256 timestamp
    );

    function setUp() public {
        forwarder = makeAddr("forwarder");
        nonForwarder = makeAddr("nonForwarder");

        snapshot = new SnapshotHarness(forwarder);
    }

    // ==========================================
    // CONSTRUCTOR TESTS
    // ==========================================

    function test_RevertIf_ConstructorForwarderIsZero() public {
        vm.expectRevert(ReceiverTemplate.InvalidForwarderAddress.selector);
        new Snapshot(address(0));
    }



    // ==========================================
    // SNAPSHOT TESTS (ACCESS CONTROL)
    // ==========================================

    function test_RevertIf_SnapshotCalledByNonForwarder(address randomCaller) public {
        vm.assume(randomCaller != forwarder);
        
        Snapshot.Record memory record = Snapshot.Record({
            token: "ETH",
            price: 3000 * 10 ** 8,
            blockNumber: 123456,
            timestamp: block.timestamp
        });

        vm.prank(randomCaller);
        vm.expectRevert(Snapshot.UnauthorizedCaller.selector);
        address tokenAddress = makeAddr("token");
        snapshot.update_snapshot(tokenAddress, record);
    }

    // ==========================================
    // SNAPSHOT TESTS (FUNCTIONALITY & FUZZING)
    // ==========================================

    function test_Fuzz_SnapshotCalledByForwarder(
        address tokenAddress,
        string memory tokenSymbol,
        uint256 price,
        uint256 blockNumber,
        uint256 timestamp
    ) public {
        vm.assume(tokenAddress != address(0));

        Snapshot.Record memory record = Snapshot.Record({
            token: tokenSymbol,
            price: price,
            blockNumber: blockNumber,
            timestamp: timestamp
        });

        vm.prank(forwarder);
        vm.expectEmit(true, true, true, true);
        emit SnapshotUpdated(
            tokenAddress,
            record.token,
            record.price,
            record.blockNumber,
            record.timestamp
        );
        snapshot.update_snapshot(tokenAddress, record);

        // Verify state is updated
        Snapshot.Record memory latest = snapshot.getLatestRecord(tokenAddress);
        
        assertEq(latest.token, tokenSymbol);
        assertEq(latest.price, price);
        assertEq(latest.blockNumber, blockNumber);
        assertEq(latest.timestamp, timestamp);
    }

    function test_UpdateExistingSnapshot() public {
        address tokenAddress = makeAddr("LINK");
        
        // Initial Snapshot
        Snapshot.Record memory record1 = Snapshot.Record({
            token: "LINK",
            price: 15 * 10 ** 8,
            blockNumber: 100,
            timestamp: 1000
        });

        vm.prank(forwarder);
        snapshot.update_snapshot(tokenAddress, record1);

        // Second Snapshot (Update)
        Snapshot.Record memory record2 = Snapshot.Record({
            token: "LINK",
            price: 20 * 10 ** 8, // Price changed
            blockNumber: 105,
            timestamp: 1100
        });

        vm.prank(forwarder);
        snapshot.update_snapshot(tokenAddress, record2);

        // Verify state reflects the second snapshot
        Snapshot.Record memory latest = snapshot.getLatestRecord(tokenAddress);
        
        assertEq(latest.price, 20 * 10 ** 8);
        assertEq(latest.blockNumber, 105);
        assertEq(latest.timestamp, 1100);
    }

    function test_MultipleTokensSnapshot() public {
        address linkAddress = makeAddr("LINK");
        address ethAddress = makeAddr("ETH");

        Snapshot.Record memory linkRecord = Snapshot.Record({
            token: "LINK",
            price: 15 * 10 ** 8,
            blockNumber: 100,
            timestamp: 1000
        });

        Snapshot.Record memory ethRecord = Snapshot.Record({
            token: "ETH",
            price: 3000 * 10 ** 8,
            blockNumber: 100,
            timestamp: 1000
        });

        vm.startPrank(forwarder);
        snapshot.update_snapshot(linkAddress, linkRecord);
        snapshot.update_snapshot(ethAddress, ethRecord);
        vm.stopPrank();

        // Verify state
        Snapshot.Record memory latestLink = snapshot.getLatestRecord(linkAddress);
        Snapshot.Record memory latestEth = snapshot.getLatestRecord(ethAddress);
        
        assertEq(latestLink.price, 15 * 10 ** 8);
        assertEq(latestEth.price, 3000 * 10 ** 8);
    }

    // ==========================================
    // GETTER TESTS
    // ==========================================

    function test_ReadNonExistentSnapshot() public {
        address nonExistentToken = makeAddr("UNKNOWN");
        
        Snapshot.Record memory latest = snapshot.getLatestRecord(nonExistentToken);
        
        assertEq(bytes(latest.token).length, 0);
        assertEq(latest.price, 0);
        assertEq(latest.blockNumber, 0);
        assertEq(latest.timestamp, 0);
    }
}
