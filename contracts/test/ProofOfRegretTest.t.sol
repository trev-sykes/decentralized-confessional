// SPDX-License-Identifier: SEE LICENSE IN LICENSE
pragma solidity ^0.8.27;

import {ProofOfRegret} from "../src/ProofOfRegret.sol";
import {Test, console} from "forge-std/Test.sol";
import "../node_modules/@openzeppelin/contracts/utils/Strings.sol";
/**
 * @notice Please note that all names are for demonstration purposes and holds no relation to the identitiy of the names being used.
 */

contract ProofOfRegretTest is Test {
    using Strings for uint256;

    address anatolyYakovenko = makeAddr("Anatoly Yakovenko");
    string constant DEFAULT_CONFESSION = "Saying I built a superior blockchain to Ethereum.";
    address vitalikButerin = makeAddr("Vitalik Buterin");
    ProofOfRegret proofOfRegret;

    function setUp() public {
        vm.startBroadcast();
        proofOfRegret = new ProofOfRegret();
        vm.stopBroadcast();
        vm.deal(anatolyYakovenko, 1 ether);
        vm.deal(vitalikButerin, 1 ether);
    }

    function testConfess() external {
        _confess(anatolyYakovenko, DEFAULT_CONFESSION);
        assertEq(1, proofOfRegret.confessionCount(), "There should be one confession submitted");
    }

    function testForgive() external {
        _confess(anatolyYakovenko, DEFAULT_CONFESSION);
        vm.prank(vitalikButerin);
        proofOfRegret.forgive{value: 0.0001 ether}(1);
    }

    function testConfessionEndsUnforgiven() external {
        _confess(anatolyYakovenko, DEFAULT_CONFESSION);
        vm.startPrank(vitalikButerin);
        proofOfRegret.forgive{value: 0.0001 ether}(1);
        vm.stopPrank();
        address[] memory forgivers = _addUsers(4);
        for (uint256 i = 0; i < 4; i++) {
            vm.startPrank(forgivers[i]);
            proofOfRegret.forgive{value: proofOfRegret.FORGIVENESS_FEE()}(1);
            vm.stopPrank();
        }
        vm.warp(3 days + 2 minutes);
        vm.roll(3 days + 2 minutes);
        proofOfRegret.resolve(1);
    }

    function testConfessionEndsForgiven() external {
        uint256 contractBalanceBeforeConfession = address(proofOfRegret).balance;
        _confess(anatolyYakovenko, DEFAULT_CONFESSION);
        uint256 contractBalanceAfterConfession = address(proofOfRegret).balance;
        uint256 confessorBalancePreForgiveness = anatolyYakovenko.balance;
        uint256 numberOfUsers = 50;
        address[] memory users = _addUsers(numberOfUsers);
        for (uint256 i = 0; i < numberOfUsers; i++) {
            vm.prank(users[i]);
            proofOfRegret.forgive{value: 0.0001 ether}(1);
        }
        vm.warp(3 days + 1 minutes);
        vm.roll(3 days + 1 minutes);
        proofOfRegret.resolve(1);
        uint256 contractBalanceAfterForgiveness = address(proofOfRegret).balance;
        uint256 confessorBalancePostForgiveness = anatolyYakovenko.balance;
        assertLt(confessorBalancePreForgiveness, confessorBalancePostForgiveness, "Confessors balance should increase.");
        console.log("Contract Balance Before Confession: ", contractBalanceBeforeConfession);
        console.log("Contract Balance After Confession: ", contractBalanceAfterConfession);
        console.log("Contract Balance After Forgiveness: ", contractBalanceAfterForgiveness);
    }

    function testGetAllConfessions() external {
        uint256 numberOfUsers = 50;
        address[] memory users = _addUsers(numberOfUsers);
        for (uint256 i = 0; i < numberOfUsers; i++) {
            string memory firstPart = "I am confessor number ";
            string memory message = string(abi.encodePacked(firstPart, i.toString()));
            vm.prank(users[i]);
            proofOfRegret.confess{value: 0.001 ether}(message);
        }
    }

    function _confess(address user, string memory confession) private {
        vm.startPrank(user);
        proofOfRegret.confess{value: proofOfRegret.CONFESSION_COST()}(confession);
        vm.stopPrank();
    }

    function _addUsers(uint256 numberOfUsers) private returns (address[] memory) {
        address[] memory users = new address[](numberOfUsers);
        string memory name = "user";
        string memory space = " ";
        for (uint256 i = 0; i < numberOfUsers; i++) {
            string memory fullName = string(abi.encodePacked(name, space, i.toString()));
            address user = makeAddr(fullName);
            vm.deal(user, 1 ether);
            users[i] = user;
        }
        return users;
    }
}
