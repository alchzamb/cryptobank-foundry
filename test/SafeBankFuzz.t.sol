// SPDX-License-Identifier: LGPL-3.0-only
pragma solidity 0.8.24;

import {Test} from "forge-std/Test.sol";
import {SafeBank} from "../src/SafeBank.sol";

contract SafeBankFuzzTest is Test {
    SafeBank public bank;
    address public admin = address(0x1);
    address public user = address(0x2);

    uint256 constant MAX_BALANCE = 100 ether;

    function setUp() public {
        bank = new SafeBank(MAX_BALANCE, admin);
    }

    function testFuzz_DepositWithinLimit(uint256 amount_) public {
        // Acotamos el rango para que tenga sentido con maxBalance
        amount_ = bound(amount_, 1, MAX_BALANCE);

        vm.deal(user, amount_);
        vm.prank(user);
        bank.depositEther{value: amount_}();

        assertEq(bank.userBalance(user), amount_);
        assertEq(address(bank).balance, amount_);
    }

    function testFuzz_RevertWhen_DepositExceedsMaxBalance(uint256 amount_) public {
        // Forzamos que el monto siempre exceda el límite
        amount_ = bound(amount_, MAX_BALANCE + 1, MAX_BALANCE + 1000 ether);

        vm.deal(user, amount_);
        vm.prank(user);
        vm.expectRevert("MaxBalance Reached");
        bank.depositEther{value: amount_}();
    }

    function testFuzz_DepositThenWithdrawPartial(uint256 depositAmount_, uint256 withdrawAmount_) public {
        depositAmount_ = bound(depositAmount_, 1, MAX_BALANCE);
        withdrawAmount_ = bound(withdrawAmount_, 0, depositAmount_);

        vm.deal(user, depositAmount_);
        vm.startPrank(user);
        bank.depositEther{value: depositAmount_}();
        bank.withdrawEther(withdrawAmount_);
        vm.stopPrank();

        // Invariante clave: el saldo registrado siempre debe coincidir
        // con lo depositado menos lo retirado, para cualquier combinación de montos
        assertEq(bank.userBalance(user), depositAmount_ - withdrawAmount_);
        assertEq(address(bank).balance, depositAmount_ - withdrawAmount_);
    }

    function testFuzz_RevertWhen_WithdrawMoreThanDeposited(uint256 depositAmount_, uint256 withdrawAmount_) public {
        depositAmount_ = bound(depositAmount_, 1, MAX_BALANCE - 1);
        // Forzamos que el retiro siempre sea mayor a lo depositado
        withdrawAmount_ = bound(withdrawAmount_, depositAmount_ + 1, MAX_BALANCE);

        vm.deal(user, depositAmount_);
        vm.startPrank(user);
        bank.depositEther{value: depositAmount_}();

        vm.expectRevert("Not enough ether");
        bank.withdrawEther(withdrawAmount_);
        vm.stopPrank();
    }
}