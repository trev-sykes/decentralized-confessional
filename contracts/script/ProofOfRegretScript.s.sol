// SPDX-License-Identifier: SEE LICENSE IN LICENSE
pragma solidity ^0.8.27;

import {Script} from "forge-std/Script.sol";
import {ProofOfRegret} from "../src/ProofOfRegret.sol";

contract ProofOfRegretScript is Script {
    function run() public returns (ProofOfRegret por) {
        vm.startBroadcast();
        por = new ProofOfRegret();
        vm.stopBroadcast();
    }
}
