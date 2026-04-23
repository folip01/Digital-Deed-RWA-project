// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script} from "forge-std/Script.sol";
import {DigitalDeed} from "../src/DigitalDeed.sol";
import {Allowlist} from "../src/Allowlist.sol";

contract DeployDigitalDeed is Script {
    function run() external returns (DigitalDeed, Allowlist) {
        vm.startBroadcast();

        // Deploy Allowlist first
        Allowlist allowlist = new Allowlist();

        // Deploy DigitalDeed with Allowlist address
        DigitalDeed deed = new DigitalDeed(address(allowlist));

        vm.stopBroadcast();

        return (deed, allowlist);
    }
}
