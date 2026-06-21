// SPDX-License-Identifier: LGPL-3.0-only
pragma solidity 0.8.24;

import {Test} from "forge-std/Test.sol";
import {SafeBank} from "../src/SafeBank.sol";

contract SafeBankTest is Test {
    SafeBank public bank;
    address public admin = address(0x1);
    address public user = address(0x2);

    function setUp() public {
        bank = new SafeBank(5 ether, admin);
        vm.deal(user, 10 ether); // le damos 10 ether de prueba al user
    }

    function test_DepositEther() public {
        vm.prank(user);
        bank.depositEther{value: 2 ether}();

        assertEq(bank.userBalance(user), 2 ether);
    }

    function test_RevertWhen_DepositExceedsMaxBalance() public {
        vm.prank(user);
        vm.expectRevert("MaxBalance Reached");
        bank.depositEther{value: 6 ether}();
    }

    function test_WithdrawEther() public {
        vm.startPrank(user);
        bank.depositEther{value: 3 ether}();
        bank.withdrawEther(1 ether);
        vm.stopPrank();

        assertEq(bank.userBalance(user), 2 ether);
    }

    function test_RevertWhen_WithdrawMoreThanBalance() public {
        vm.startPrank(user);
        bank.depositEther{value: 1 ether}();
        vm.expectRevert("Not enough ether");
        bank.withdrawEther(2 ether);
        vm.stopPrank();
    }

    function test_OnlyAdminCanModifyMaxBalance() public {
        vm.prank(admin);
        bank.modifyMaxBalance(10 ether);
        assertEq(bank.maxBalance(), 10 ether);
    }

    function test_RevertWhen_NonAdminModifiesMaxBalance() public {
        vm.prank(user);
        vm.expectRevert("Not allowed");
        bank.modifyMaxBalance(10 ether);
    }
}