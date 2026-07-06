// SPDX-License-Identifier: MIT
pragma solidity ^0.8.34;

import {Script, console} from "forge-std/Script.sol";
import {Snapshot} from "../src/snapshot.sol";

contract SnapshotScript is Script {
    function setUp() public {}

    function run() public {
        address forwarder = vm.envAddress("FORWARDER_ADDRESS");

        vm.startBroadcast();

        Snapshot snapshot = new Snapshot(forwarder);
        console.log("Snapshot contract deployed at:", address(snapshot));

        vm.stopBroadcast();
    }
}
