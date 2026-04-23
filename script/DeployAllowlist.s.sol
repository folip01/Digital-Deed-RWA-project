//SPDX-License-Identifier: MIT
pragma solidity ^0.8.20; // Matches your contract version

import {Script} from "forge-std/Script.sol";
import {Allowlist} from "../src/Allowlist.sol";

/// @title Deployment Script for Allowlist
/// @notice This script deploys the Allowlist contract to the network
contract DeployAllowlist is Script {
    //Functions//

    /// @notice The main entry point for the deployment script
    /// @return The newly deployed Allowlist contract instance
    function run() external returns (Allowlist) {
        // vm.startBroadcast uses the private key from your environment
        // to sign transactions on-chain
        vm.startBroadcast();

        Allowlist allowlist = new Allowlist();

        vm.stopBroadcast();

        return allowlist;
    }
}
