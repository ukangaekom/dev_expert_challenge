// SPDX-License-Identifier: MIT
pragma solidity ^0.8.34;

import {Test, console} from "forge-std/Test.sol";
import {Snapshot, ISnapshot} from "../src/snapshot.sol";

contract SnapshotTest is Test {
    Snapshot public snapshot;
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

        snapshot = new Snapshot(forwarder);
    }

    // ==========================================
    // CONSTRUCTOR TESTS
    // ==========================================

    function test_RevertIf_ConstructorForwarderIsZero() public {
        vm.expectRevert(Snapshot.InvalidForwarderAddress.selector);
        new Snapshot(address(0));
    }

    function test_ConstructorSetsForwarder() public view {
        assertEq(snapshot.forwarder(), forwarder);
    }

    // ==========================================
    // SNAPSHOT TESTS (ACCESS CONTROL)
    // ==========================================

    function test_RevertIf_SnapshotCalledByNonForwarder(address randomCaller) public {
        vm.assume(randomCaller != forwarder);
        
        ISnapshot.Record memory record = ISnapshot.Record({
            token: "ETH",
            price: 3000 * 10 ** 8,
            blockNumber: 123456,
            timestamp: block.timestamp
        });

        vm.prank(randomCaller);
        vm.expectRevert(Snapshot.UnauthorizedCaller.selector);
        address tokenAddress = makeAddr("token");
        snapshot.snapshot(tokenAddress, record);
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

        ISnapshot.Record memory record = ISnapshot.Record({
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
        snapshot.snapshot(tokenAddress, record);

        // Verify state is updated
        ISnapshot.Record memory latest = snapshot.getLatestRecord(tokenAddress);
        
        assertEq(latest.token, tokenSymbol);
        assertEq(latest.price, price);
        assertEq(latest.blockNumber, blockNumber);
        assertEq(latest.timestamp, timestamp);
    }

    function test_UpdateExistingSnapshot() public {
        address tokenAddress = makeAddr("LINK");
        
        // Initial Snapshot
        ISnapshot.Record memory record1 = ISnapshot.Record({
            token: "LINK",
            price: 15 * 10 ** 8,
            blockNumber: 100,
            timestamp: 1000
        });

        vm.prank(forwarder);
        snapshot.snapshot(tokenAddress, record1);

        // Second Snapshot (Update)
        ISnapshot.Record memory record2 = ISnapshot.Record({
            token: "LINK",
            price: 20 * 10 ** 8, // Price changed
            blockNumber: 105,
            timestamp: 1100
        });

        vm.prank(forwarder);
        snapshot.snapshot(tokenAddress, record2);

        // Verify state reflects the second snapshot
        ISnapshot.Record memory latest = snapshot.getLatestRecord(tokenAddress);
        
        assertEq(latest.price, 20 * 10 ** 8);
        assertEq(latest.blockNumber, 105);
        assertEq(latest.timestamp, 1100);
    }

    function test_MultipleTokensSnapshot() public {
        address linkAddress = makeAddr("LINK");
        address ethAddress = makeAddr("ETH");

        ISnapshot.Record memory linkRecord = ISnapshot.Record({
            token: "LINK",
            price: 15 * 10 ** 8,
            blockNumber: 100,
            timestamp: 1000
        });

        ISnapshot.Record memory ethRecord = ISnapshot.Record({
            token: "ETH",
            price: 3000 * 10 ** 8,
            blockNumber: 100,
            timestamp: 1000
        });

        vm.startPrank(forwarder);
        snapshot.snapshot(linkAddress, linkRecord);
        snapshot.snapshot(ethAddress, ethRecord);
        vm.stopPrank();

        // Verify state
        ISnapshot.Record memory latestLink = snapshot.getLatestRecord(linkAddress);
        ISnapshot.Record memory latestEth = snapshot.getLatestRecord(ethAddress);
        
        assertEq(latestLink.price, 15 * 10 ** 8);
        assertEq(latestEth.price, 3000 * 10 ** 8);
    }

    // ==========================================
    // GETTER TESTS
    // ==========================================

    function test_ReadNonExistentSnapshot() public {
        address nonExistentToken = makeAddr("UNKNOWN");
        
        ISnapshot.Record memory latest = snapshot.getLatestRecord(nonExistentToken);
        
        assertEq(bytes(latest.token).length, 0);
        assertEq(latest.price, 0);
        assertEq(latest.blockNumber, 0);
        assertEq(latest.timestamp, 0);
    }
}
