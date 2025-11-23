// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.28;

import {Test, console} from "forge-std/Test.sol";
import {LuckyMoney} from "./LuckyMoney.sol";

contract LuckyMoneyTest is Test {
    LuckyMoney public luckyMoney;
    address public owner = address(0x1);
    address public user1 = address(0x2);
    address public user2 = address(0x3);

    function setUp() public {
        luckyMoney = new LuckyMoney();
        // Fund the contract address for testing transfers if needed, 
        // though the contract logic seems to track 'balance' state variable separately from actual ETH balance 
        // but it uses .transfer() which requires actual ETH.
        // So we need to deal ETH to the contract or the contract needs a receive function.
        // Looking at LuckyMoney.sol, it doesn't have receive/fallback, but we can force send or just deal to it.
        // Actually, createLuckyMoney sets the 'balance' state variable. 
        // But giveOutMoney does `payable(_to).transfer(money)`. 
        // So the contract MUST have actual ETH balance >= 'money'.
    }

    function test_InitOwner() public {
        luckyMoney.initOwner(owner);
        assertEq(luckyMoney.owner(), owner);
    }

    function test_CreateLuckyMoney() public {
        luckyMoney.initOwner(owner);
        
        // Fund the contract so it can transfer out
        vm.deal(address(luckyMoney), 1000);
        
        vm.prank(owner);
        luckyMoney.createLuckyMoney(10, 1000);
        
        assertEq(luckyMoney.num(), 10);
        assertEq(luckyMoney.balance(), 1000);
        assertEq(luckyMoney.owner(), owner);
    }

    function test_RevertWhen_CreateLuckyMoney_NotOwner() public {
        luckyMoney.initOwner(owner);
        
        vm.prank(user1);
        // Requirement: only contract Owner can call createLuckyMoney
        // This expects the contract to have this restriction.
        // If the contract doesn't have it yet, this test will fail (which is expected for TDD/verification).
        vm.expectRevert(); 
        luckyMoney.createLuckyMoney(10, 1000);
    }

    function test_GiveOutMoney() public {
        luckyMoney.initOwner(owner);
        vm.deal(address(luckyMoney), 1000);
        
        vm.prank(owner);
        luckyMoney.createLuckyMoney(5, 1000);

        uint256 totalReceived = 0;
        uint256 initialBalance = 1000;
        
        // 1. User1 gets money
        vm.prank(user1);
        // We need to set block.prevrandao for deterministic testing or just let it be random
        // The contract uses: uint256(keccak256(abi.encodePacked(block.timestamp, block.prevrandao, num, balance)))
        luckyMoney.giveOutMoney(user1);
        
        assertEq(luckyMoney.num(), 4);
        assertTrue(luckyMoney.balance() < initialBalance);
        totalReceived += (initialBalance - luckyMoney.balance());

        // 2. User2 gets money
        vm.prank(user2);
        luckyMoney.giveOutMoney(user2);
        assertEq(luckyMoney.num(), 3);
        
        // Consume remaining
        address user3 = address(0x4);
        vm.prank(user3);
        luckyMoney.giveOutMoney(user3); // num 2
        
        address user4 = address(0x5);
        vm.prank(user4);
        luckyMoney.giveOutMoney(user4); // num 1
        
        // Last one
        address user5 = address(0x6);
        vm.prank(user5);
        luckyMoney.giveOutMoney(user5); // num 0
        
        assertEq(luckyMoney.num(), 0);
        assertEq(luckyMoney.balance(), 0);
    }

    function test_RevertWhen_GiveOutMoney_NoLuckyMoney() public {
        luckyMoney.initOwner(owner);
        vm.deal(address(luckyMoney), 100);
        
        vm.prank(owner);
        luckyMoney.createLuckyMoney(1, 100);
        
        vm.prank(user1);
        luckyMoney.giveOutMoney(user1);
        
        assertEq(luckyMoney.num(), 0);
        
        vm.prank(user2);
        vm.expectRevert("no LuckyMoney");
        luckyMoney.giveOutMoney(user2);
    }

    function test_RevertWhen_InitOwner_CalledAgain() public {
        luckyMoney.initOwner(owner);
        
        vm.prank(user1);
        // Requirement implies checking boundary conditions like user calling initOwner.
        // Assuming it should be restricted or revert if already initialized.
        // If contract doesn't implement this, test will fail.
        vm.expectRevert();
        luckyMoney.initOwner(user1);
    }
}
